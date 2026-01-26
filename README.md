# 🚀 Sistema Integrado de Directorio y Autenticación para la FIS

> **Proyecto académico – Computación Distribuida**
> **Escuela Politécnica Nacional – Facultad de Ingeniería en Sistemas**

---

## 📌 Descripción General

Este proyecto implementa un **sistema integrado de directorio y autenticación** para la Facultad de Ingeniería en Sistemas (FIS), proporcionando una **gestión centralizada de usuarios**, **autenticación unificada** y **Single Sign-On (SSO)** para múltiples servicios institucionales.

El sistema está diseñado para simular un entorno real de infraestructura TI universitaria, integrando servicios críticos de red, seguridad y directorio bajo una arquitectura coherente, segura y escalable.

---

## 🧩 Componentes del Sistema

| Componente           | Función                                      |
| -------------------- | -------------------------------------------- |
| **Kerberos**         | Autenticación fuerte y SSO                   |
| **OpenLDAP**         | Directorio centralizado de usuarios y grupos |
| **BIND9 DNS**        | Resolución de nombres interna                |
| **Chrony (NTP)**     | Sincronización horaria precisa               |
| **SSSD**             | Integración Kerberos–LDAP                    |
| **SSH con Kerberos** | Acceso sin contraseñas                       |

---

## 🎯 Objetivos del Proyecto

1. Centralizar la gestión de usuarios mediante LDAP
2. Implementar autenticación segura basada en Kerberos
3. Integrar servicios de soporte (DNS y NTP)
4. Habilitar Single Sign-On (SSO)
5. Definir una estructura organizacional realista para la FIS

---

## 🏗️ Arquitectura del Sistema

```
┌─────────────────────┐        ┌─────────────────────────────────────────┐
│     Clientes        │        │          Servidor Central                │
│ (Linux / Windows)  ├────────►│  krb5.lzuniga.com (172.30.66.182)         │
│                     │        │                                         │
│ • kinit             │        │ • Kerberos KDC        (88)               │
│ • SSH               │        │ • OpenLDAP            (389)              │
│ • LDAP queries      │        │ • BIND9 DNS           (53)               │
│ • NTP client        │        │ • Chrony NTP          (123)              │
└─────────────────────┘        │ • SSSD (integración)                      │
                               └─────────────────────────────────────────┘
```

---

## 📁 Estructura LDAP – FIS

```
dc=fis,dc=lzuniga,dc=com
├── ou=Direccion
├── ou=Docentes
├── ou=Estudiantes
│   ├── ou=Computacion
│   └── ou=Software
├── ou=Administrativos
├── ou=TI
├── ou=Grupos
├── ou=Servidores
└── ou=Laboratorios
```

---

## ⚙️ Requisitos del Sistema

* **SO:** Ubuntu Server 20.04 / 22.04 o Debian 10 / 11
* **RAM:** 2 GB mínimo (4 GB recomendado)
* **Disco:** 20 GB mínimo
* **Red:** IP estática o DHCP con reserva
* **Acceso:** Usuario con privilegios `sudo`

---

## 🚀 Instalación Automática (Recomendada)

### 1️⃣ Clonar el repositorio

```bash
git clone https://github.com/tuusuario/ZunigaL-Proyecto2.git
cd ZunigaL-Proyecto2
chmod +x ZunigaL-Proyecto2.sh
```

### 2️⃣ Ejecutar el instalador

```bash
sudo ./ZunigaL-Proyecto2.sh
```

### 3️⃣ Proceso automático

El script realizará:

* Detección automática de IP
* Configuración de Kerberos, LDAP, DNS, NTP y SSSD
* Creación de la estructura LDAP FIS
* Carga de usuarios de prueba
* Validación de servicios

---

## 🔧 Instalación Manual (Opcional)

### Kerberos

```bash
sudo apt install krb5-kdc krb5-admin-server krb5-user
sudo dpkg-reconfigure krb5-kdc
```

### OpenLDAP

```bash
sudo apt install slapd ldap-utils
sudo dpkg-reconfigure slapd
```

### DNS (BIND9)

```bash
sudo apt install bind9 bind9-utils
```

### NTP (Chrony)

```bash
sudo apt install chrony
```

### SSSD

```bash
sudo apt install sssd sssd-ldap sssd-krb5 libnss-sss libpam-sss
```

---

## 👤 Usuarios de Prueba

| Usuario | Rol                    | Correo                                                      | Contraseña | UID  | GID  |
| ------- | ---------------------- | ----------------------------------------------------------- | ---------- | ---- | ---- |
| lzuniga | Estudiante Computación | [liam.zuniga@epn.edu.ec](mailto:liam.zuniga@epn.edu.ec)     | admin      | 3002 | 1004 |
| emafla  | Docente                | [enrique.mafla@epn.edu.ec](mailto:enrique.mafla@epn.edu.ec) | admin      | 2002 | 1002 |

---

## 🧪 Pruebas de Funcionamiento

### Kerberos

```bash
kinit lzuniga@LZUNIGA.COM
klist
kdestroy
```

### LDAP / SSSD

```bash
getent passwd lzuniga
id lzuniga
groups lzuniga
```

### Login

```bash
sudo su - lzuniga
```

### Servicios

```bash
sudo systemctl status slapd sssd krb5-kdc bind9 chrony
```

### DNS

```bash
nslookup krb5.lzuniga.com
dig krb5.lzuniga.com
```

### NTP

```bash
chronyc tracking
chronyc sources -v
```

---

## 🐛 Solución de Problemas

### Kerberos

```bash
sudo systemctl restart krb5-kdc krb5-admin-server
sudo tail -f /var/log/krb5.log
```

### LDAP

```bash
ldapwhoami -x -D cn=admin,dc=lzuniga,dc=com -w admin
sudo systemctl restart slapd
```

### SSSD

```bash
sssctl domain-status lzuniga.com
sudo systemctl restart sssd
```

### DNS

```bash
sudo systemctl restart bind9
nslookup krb5.lzuniga.com 127.0.0.1
```

---

## 🔐 Recomendaciones de Seguridad

* Cambiar contraseñas por defecto
* Habilitar firewall (`ufw`)
* Configurar TLS para LDAP

---

## 📂 Estructura del Repositorio

```
ZunigaL-Proyecto2/
├── ZunigaL-Proyecto2.sh
├── README.md
├── config/
├── ldap/
├── test/
└── docs/
```

---

## 📝 Información del Proyecto

* **Autor:** Liam Zuñiga
* **Materia:** Computación Distribuida
* **Universidad:** Escuela Politécnica Nacional
* **Facultad:** Ingeniería en Sistemas
* **Fecha:** Enero 2024
* **Realm Kerberos:** LZUNIGA.COM
* **Dominio DNS:** lzuniga.com
* **Versión:** 1.0

---

## 📄 Licencia

Proyecto con fines **educativos y académicos**. Se permite su uso como referencia citando al autor.



## Contraseña usuario emafla
## emafla
