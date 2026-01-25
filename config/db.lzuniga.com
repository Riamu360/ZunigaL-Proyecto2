$TTL    604800
@       IN      SOA     krb5.lzuniga.com. admin.lzuniga.com. (
                              4         ; Serial (incrementé a 4)
                         604800         ; Refresh
                          86400         ; Retry
                        2419200         ; Expire
                         604800 )       ; Negative Cache TTL
;
@       IN      NS      krb5.lzuniga.com.
@       IN      A       172.30.66.182
krb5    IN      A       172.30.66.182
