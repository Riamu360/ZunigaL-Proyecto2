#!/bin/bash
# ZunigaL-Proyecto2.sh
# Script de instalación auto-configurable

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# ========== DETECCIÓN DE IP ==========
echo -e "${YELLOW}=== DETECCIÓN DE CONFIGURACIÓN ===${NC}"

# Detectar IP automáticamente
DETECTED_IP=$(hostname -I | awk '{print $1}')
if [ -z "$DETECTED_IP" ]; then
    DETECTED_IP=$(ip addr show | grep -oP '(?<=inet\s)\d+(\.\d+){3}' | grep -v 127.0.0.1 | head -1)
fi

echo -e "IP detectada: ${GREEN}$DETECTED_IP${NC}"
read -p "¿Usar esta IP para el servidor? (s/n): " confirm

if [[ $confirm != "s" && $confirm != "S" ]]; then
    read -p "Ingresa la IP del servidor: " SERVER_IP
else
    SERVER_IP="$DETECTED_IP"
fi

# Configuración
DOMAIN="lzuniga.com"
REALM="LZUNIGA.COM"
SERVER_NAME="krb5.$DOMAIN"
LDAP_ADMIN_PASS="admin"
KRB_ADMIN_PASS="admin"

echo -e "\n${GREEN}Configuración:${NC}"
echo "• IP: $SERVER_IP"
echo "• Dominio: $DOMAIN"
echo "• Realm: $REALM"
echo "• Hostname: $SERVER_NAME"
read -p "¿Continuar? (s/n): " proceed
[[ $proceed != "s" && $proceed != "S" ]] && exit 0

# ========== FUNCIONES ==========
progress() { echo -e "${YELLOW}[*] $1${NC}"; }
success() { echo -e "${GREEN}[✓] $1${NC}"; }
error() { echo -e "${RED}[✗] $1${NC}"; exit 1; }

# Verificar root
[ "$EUID" -ne 0 ] && error "Ejecutar como root: sudo ./ZunigaL-Proyecto2.sh"

# ========== CONFIGURAR HOSTNAME ==========
progress "Configurando hostname..."
hostnamectl set-hostname $SERVER_NAME
echo "$SERVER_IP $SERVER_NAME" >> /etc/hosts
success "Hostname configurado"

# ========== ACTUALIZAR SISTEMA ==========
progress "Actualizando sistema..."
apt update && apt upgrade -y
success "Sistema actualizado"

# ========== KERBEROS ==========
progress "Instalando Kerberos..."
DEBIAN_FRONTEND=noninteractive apt install -y krb5-kdc krb5-admin-server krb5-user

# Configurar krb5.conf
cat > /etc/krb5.conf << EOF
[libdefaults]
    default_realm = $REALM
    dns_lookup_realm = false
    dns_lookup_kdc = false

[realms]
    $REALM = {
        kdc = $SERVER_NAME
        admin_server = $SERVER_NAME
    }

[domain_realm]
    .$DOMAIN = $REALM
    $DOMAIN = $REALM
EOF

# Crear realm
echo -e "$KRB_ADMIN_PASS\n$KRB_ADMIN_PASS" | krb5_newrealm
success "Kerberos instalado"

# ========== OPENLDAP ==========
progress "Instalando OpenLDAP..."
DEBIAN_FRONTEND=noninteractive apt install -y slapd ldap-utils

# Configurar con expect o manual
cat > /tmp/ldap-config.exp << EOF
#!/usr/bin/expect
set timeout 10
spawn dpkg-reconfigure slapd
expect "Omitir"
send "\r"
expect "nombre de dominio"
send "$DOMAIN\r"
expect "nombre de organización"
send "FIS\r"
expect "Contraseña"
send "$LDAP_ADMIN_PASS\r"
expect "Confirmar"
send "$LDAP_ADMIN_PASS\r"
expect "HDB"
send "\r"
expect "purgar"
send "\r"
expect "mover"
send "\r"
expect eof
EOF

chmod +x /tmp/ldap-config.exp
/tmp/ldap-config.exp
success "OpenLDAP instalado"

# ========== DNS (BIND9) ==========
progress "Instalando DNS..."
apt install -y bind9 bind9-utils

# Configurar zona
cat > /etc/bind/named.conf.local << EOF
zone "$DOMAIN" {
    type master;
    file "/etc/bind/db.$DOMAIN";
    allow-query { any; };
};
EOF

# Crear zona dinámica
cat > /etc/bind/db.$DOMAIN << EOF
\$TTL 604800
@       IN      SOA     $SERVER_NAME. admin.$DOMAIN. (
                        1       ; Serial
                        604800  ; Refresh
                        86400   ; Retry
                        2419200 ; Expire
                        604800) ; Negative TTL

@       IN      NS      $SERVER_NAME.
@       IN      A       $SERVER_IP
$SERVER_NAME    IN      A       $SERVER_IP
EOF

systemctl restart bind9
success "DNS configurado"

# ========== NTP (chrony) ==========
progress "Instalando NTP..."
apt install -y chrony

cat > /etc/chrony/chrony.conf << EOF
pool pool.ntp.org iburst
allow $SERVER_IP/24
local stratum 10
rtcsync
driftfile /var/lib/chrony/chrony.drift
EOF

systemctl restart chrony
success "NTP configurado"

# ========== ESTRUCTURA LDAP FIS ==========
progress "Creando estructura FIS..."

cat > /tmp/fis.ldif << EOF
dn: dc=fis,dc=$DOMAIN
objectClass: dcObject
objectClass: organization
o: Facultad de Ingenieria en Sistemas
dc: fis

dn: ou=Direccion,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Direccion

dn: ou=Docentes,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Docentes

dn: ou=Estudiantes,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Estudiantes

dn: ou=Computacion,ou=Estudiantes,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Computacion

dn: ou=Software,ou=Estudiantes,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Software

dn: ou=Grupos,dc=fis,dc=$DOMAIN
objectClass: organizationalUnit
ou: Grupos

dn: cn=estudiantes,ou=Grupos,dc=fis,dc=$DOMAIN
objectClass: posixGroup
cn: estudiantes
gidNumber: 1003

dn: cn=docentes,ou=Grupos,dc=fis,dc=$DOMAIN
objectClass: posixGroup
cn: docentes
gidNumber: 1002
EOF

ldapadd -x -D cn=admin,dc=$DOMAIN -w $LDAP_ADMIN_PASS -f /tmp/fis.ldif
success "Estructura FIS creada"

# ========== CREAR USUARIOS ==========
progress "Creando usuarios..."

# Liam
cat > /tmp/liam.ldif << EOF
dn: uid=lzuniga,ou=Computacion,ou=Estudiantes,dc=fis,dc=$DOMAIN
objectClass: inetOrgPerson
objectClass: posixAccount
objectClass: shadowAccount
uid: lzuniga
cn: Liam
sn: Zuñiga
givenName: Liam
title: Estudiante de Ingenieria en Ciencias de la Computacion
mail: liam.zuniga@epn.edu.ec
employeeType: Estudiante
employeeNumber: 2023001
initials: CC2023001
userPassword: {CRYPT}x
loginShell: /bin/bash
uidNumber: 3002
gidNumber: 1003
homeDirectory: /home/lzuniga
EOF

# Enrique Mafla
cat > /tmp/mafla.ldif << EOF
dn: uid=emafla,ou=Docentes,dc=fis,dc=$DOMAIN
objectClass: inetOrgPerson
objectClass: posixAccount
objectClass: shadowAccount
uid: emafla
cn: Enrique
sn: Mafla
givenName: Enrique
title: Profesor de Sistemas Operativos
mail: enrique.mafla@epn.edu.ec
employeeType: Profesor
employeeNumber: 100
userPassword: {CRYPT}x
loginShell: /bin/bash
uidNumber: 2002
gidNumber: 1002
homeDirectory: /home/emafla
EOF

ldapadd -x -D cn=admin,dc=$DOMAIN -w $LDAP_ADMIN_PASS -f /tmp/liam.ldif
ldapadd -x -D cn=admin,dc=$DOMAIN -w $LDAP_ADMIN_PASS -f /tmp/mafla.ldif

# Kerberos
kadmin.local -q "addprinc -pw $KRB_ADMIN_PASS lzuniga@$REALM"
kadmin.local -q "addprinc -pw $KRB_ADMIN_PASS emafla@$REALM"
success "Usuarios creados"

# ========== SSSD ==========
progress "Instalando SSSD..."
apt install -y sssd sssd-ldap sssd-krb5 libnss-sss libpam-sss libpam-mkhomedir

cat > /etc/sssd/sssd.conf << EOF
[sssd]
services = nss, pam
config_file_version = 2
domains = $DOMAIN

[nss]
filter_users = root,named,avahi,haldaemon,dbus,radiusd,news,nscd

[domain/$DOMAIN]
id_provider = ldap
auth_provider = krb5
krb5_realm = $REALM
krb5_server = $SERVER_NAME
ldap_uri = ldap://$SERVER_IP
ldap_search_base = dc=fis,dc=$DOMAIN
ldap_id_use_start_tls = false
ldap_tls_reqcert = never
cache_credentials = true
enumerate = false
ldap_user_object_class = inetOrgPerson
ldap_user_name = uid
ldap_default_bind_dn = cn=admin,dc=$DOMAIN
ldap_default_authtok = $LDAP_ADMIN_PASS
EOF

chmod 600 /etc/sssd/sssd.conf

# Configurar NSS y PAM
sed -i 's/^passwd:.*$/passwd:         compat sss/' /etc/nsswitch.conf
sed -i 's/^group:.*$/group:          compat sss/' /etc/nsswitch.conf
sed -i 's/^shadow:.*$/shadow:         compat sss/' /etc/nsswitch.conf

echo "session required pam_mkhomedir.so skel=/etc/skel/ umask=0022" >> /etc/pam.d/common-session

systemctl restart sssd
success "SSSD configurado"

# ========== VERIFICACIÓN ==========
progress "Verificando instalación..."

echo -e "\n${GREEN}=== SERVICIOS ===${NC}"
systemctl is-active slapd sssd krb5-kdc bind9 chrony | while read service; do echo "✓ $service"; done

echo -e "\n${GREEN}=== PRUEBAS ===${NC}"
echo -n "Kerberos: " && kinit lzuniga@$REALM <<< "$KRB_ADMIN_PASS" && echo "✓" && kdestroy
echo -n "LDAP: " && ldapwhoami -x -D cn=admin,dc=$DOMAIN -w $LDAP_ADMIN_PASS && echo "✓"
echo -n "SSSD: " && getent passwd lzuniga && echo "✓"

cat << EOF

${GREEN}═══════════════════════════════════════════════════${NC}
${GREEN}            INSTALACIÓN COMPLETADA                ${NC}
${GREEN}═══════════════════════════════════════════════════${NC}

📋 RESUMEN:
   • Servidor: $SERVER_NAME ($SERVER_IP)
   • Realm: $REALM
   • Dominio: $DOMAIN
   • Usuarios: lzuniga, emafla
   • Contraseña: admin

🧪 PRUEBAS:
   1. kinit lzuniga@$REALM
   2. klist
   3. getent passwd lzuniga
   4. sudo su - lzuniga

⚠️  RECUERDA:
   • Cambiar contraseñas por defecto
   • Configurar firewall si es necesario
   • La IP usada fue: $SERVER_IP
EOF
