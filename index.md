---
title: Manual de administración y seguridad · com10-g03
---

# Manual de administración y seguridad del servidor com10-g03

**COM10 · Administración de Sistemas Operativos · 2026-III · Proyecto integrador · Entrega 3 · Grupo 03**  
Docente: Kevin Erney De Alba Pomárico

Scripts: [`scripts/`](https://github.com/melwinguzman33-sys/com10-g03/tree/main/scripts) · Evidencias: [`evidencias/`](https://github.com/melwinguzman33-sys/com10-g03/tree/main/evidencias)

## Portada

| Campo | Grupo 03 |
|---|---|
| Grupo | 03 |
| Integrantes | Guzmán Guzmán, Melwin David · melwinguzman33-sys<br>López, Jesús · usuario de GitHub pendiente (ver sección 9) |
| Caso | Base: servidor de archivos de la sala P2-2 (13 puestos Windows, 30 estudiantes, 1 docente) |
| Servidor | com10-g03 · Ubuntu Server 24.04.5 LTS (kernel 6.8.0-149) · VirtualBox 7.2, 1 vCPU y 4 GB de RAM |
| Repositorio | https://github.com/melwinguzman33-sys/com10-g03 |
| Manual publicado | https://melwinguzman33-sys.github.io/com10-g03/ |

## 0 · Continuidad (C1)

**E1**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:14:59 PM -05 2026
melwin@com10-g03:~$ hostnamectl; uptime; df -hT
 Static hostname: com10-g03
       Icon name: computer-vm
         Chassis: vm 🖴
      Machine ID: 76fd05ba618d4b53b7a5a06ed13e845c
         Boot ID: cb544638f4dc4a3ca45b91c50a65ff2e
  Virtualization: oracle
Operating System: Ubuntu 24.04.5 LTS
          Kernel: Linux 6.8.0-149-generic
    Architecture: x86-64
 Hardware Vendor: innotek GmbH
  Hardware Model: VirtualBox
Firmware Version: VirtualBox
   Firmware Date: Fri 2006-12-01
    Firmware Age: 20y 4d
 14:15:00 up 6 min,  1 user,  load average: 1.21, 1.40, 0.79
Filesystem                           Type      Size  Used Avail Use% Mounted on
tmpfs                                tmpfs     390M  4.1M  386M   2% /run
efivarfs                             efivarfs  256K   60K  192K  24% /sys/firmware/efi/efivars
/dev/mapper/vg_sistema-lv_root       ext4       24G  3.6G   19G  16% /
tmpfs                                tmpfs     2.0G     0  2.0G   0% /dev/shm
tmpfs                                tmpfs     5.0M     0  5.0M   0% /run/lock
/dev/mapper/vg_datos-lv_datos        ext4       47G  1.6G   44G   4% /srv/datos
/dev/mapper/vg_respaldo-lv__respaldo ext4      113G  206M  107G   1% /mnt/respaldo
/dev/sda2                            ext4      2.0G  139M  1.7G   8% /boot
/dev/sda1                            vfat     1022M  4.1M 1018M   1% /boot/efi
tmpfs                                tmpfs     390M   16K  390M   1% /run/user/1000
melwin@com10-g03:~$
```

| Observación de la Entrega 2 | Corrección o justificación | Sección |
|---|---|---|
| No se recibieron observaciones escritas del docente sobre la Entrega 2. | El grupo revisó el servidor por su cuenta antes de asegurarlo; las filas siguientes son lo que se encontró y corrigió. | 0 |
| supervision.sh solo se ejecutaba a mano (la Entrega 2 no pedía programarlo). | Se crearon supervision.service y supervision.timer (diario, 07:00, Persistent=true). E6 muestra el timer activo. | 4 |
| respaldo.sh empaquetaba sin --acls: al restaurar se perderían las ACL que exige la Entrega 3. | respaldo.sh usa tar --acls --xattrs -p y comprueba que /mnt/respaldo esté montado; restauración verificada con diff y getfacl (E7, V9). | 6 |
| material tenía modo 2755 (lectura para otros) y root conservaba una contraseña utilizable. | material pasa a 2770 con ACL de lectura para grp_estudiantes; la clave de root se bloquea con passwd -l root (estado L en E4). | 2 y 3 |

Particionado de la Entrega 1 (sin cambios): disco de sistema UEFI/GPT con sda1 EFI 1 GiB, sda2 /boot 2 GiB y vg_sistema (lv_root 24 GiB ext4 y lv_swap 3 GiB); vg_datos/lv_datos 48 GiB en /srv/datos con usrquota y vg_respaldo/lv__respaldo 115 GiB en /mnt/respaldo, cada uno en su propio disco virtual. Supervisión de la Entrega 2: supervision.sh revisa diez indicadores con umbrales de atención y crítico (carga 0,70 y 1,00 × nproc; memoria disponible 1024 y 512 MB; Use% 70 y 80 %; errores del journal 4 y 10; servicios ssh, smbd y respaldo.timer) y los agrega a /var/log/supervision.log; desde esta entrega corre a diario..

### Particionado (Entrega 1)

| Disco | Partición / LV | Tamaño | Sistema de archivos | Montaje |
|---|---|---|---|---|
| com10-g03_sistema.vdi | sda1 (EFI) | 1 GiB | vfat | /boot/efi |
| com10-g03_sistema.vdi | sda2 | 2 GiB | ext4 | /boot |
| com10-g03_sistema.vdi | vg_sistema/lv_root | 24 GiB | ext4 | / |
| com10-g03_sistema.vdi | vg_sistema/lv_swap | 3 GiB | swap | — |
| com10-g03_datos.vdi | vg_datos/lv_datos | 48 GiB | ext4 (usrquota) | /srv/datos |
| com10-g03_respaldo.vdi | vg_respaldo/lv__respaldo | 115 GiB | ext4 | /mnt/respaldo |

### Umbrales de supervisión (Entrega 2)

| Indicador | Atención | Crítico |
|---|---|---|
| Carga de 5 min frente a nproc (1) | 0,70 × nproc | 1,00 × nproc |
| Memoria disponible | ≤ 1024 MB | ≤ 512 MB |
| Intercambio usado | ≥ 256 MB | ≥ 1536 MB |
| Use% de cada sistema de archivos | ≥ 70 % | ≥ 80 % |
| %CPU del proceso que más consume | ≥ 50 % | ≥ 90 % |
| Errores del journal desde el arranque | ≥ 4 | ≥ 10 |
| Servicios ssh, smbd, respaldo.timer | — | inactivo |

## 1 · Plan de seguridad (C2)

| Ámbito | Riesgo | Principio | Control | Verificación y resultado |
|---|---|---|---|---|
| Cuentas y grupos | Permisos dados persona a persona que se acumulan; una cuenta de servicio con shell interactivo. | Mínimo privilegio; separación de funciones | Grupos por función: grp_docentes, grp_estudiantes, g01–g15 y grp_respaldo; svc_respaldo con /usr/sbin/nologin; ninguna ACL a nombre de persona (consulta 4 de auditoria.sh). | id est01 → grupos grp_datos, grp_estudiantes y g01 (E2); auditoría consulta 4 → Total: 0 (E5). |
| Directorios del diseño | Un estudiante lee o modifica el trabajo de otro grupo; los archivos nuevos quedan 644 por la umask. | Mínimo privilegio; permisos heredados | g01–g15 en 2770 root:gNN con ACL g:grp_docentes:r-x y ACL por defecto g:gNN:rwx; material 2770 con g:grp_estudiantes:r-x. | V1: est03 touch en g01 → Permission denied. V2: archivo de est01 con umask 0022 → -rw-rw----+ g01. |
| Directorio común | Un usuario borra o reemplaza los archivos que dejó otro. | Integridad; mínimo privilegio | /srv/datos/comun en 1777 (bit pegajoso), solo alcanzable por grp_datos porque /srv/datos es 770. | V4: est02 rm -f del aviso.txt de est01 → Operation not permitted (drwxrwxrwt). |
| Privilegios (sudo) | Una cuenta de persona escala a root y cambia permisos o borra datos. | Mínimo privilegio; separación de funciones | sudo solo para el grupo sudo (melwin); /etc/sudoers.d sin reglas propias; clave de root bloqueada (passwd -l root). | V5: sudo -l -U est01 → User est01 is not allowed to run sudo on com10-g03. |
| Acceso remoto (SSH) | Fuerza bruta contra root o contra cuentas que no deben entrar por SSH. | Reducción de la superficie de ataque | sshd_config.d/10-com10-g03.conf: PermitRootLogin no, MaxAuthTries 3, PermitEmptyPasswords no, LoginGraceTime 30, AllowGroups sudo grp_docentes grp_estudiantes. | V6: sudo sshd -T \| grep -i permitrootlogin → permitrootlogin no. |
| Contraseñas | La clave inicial común que se asignó al crear las cuentas sigue vigente para siempre si alguien la conoce. | Defensa en profundidad; vigencia limitada | chage -M 90 -m 1 -W 7 a las 33 cuentas de persona; PASS_MAX_DAYS 90, PASS_MIN_DAYS 1 y PASS_WARN_AGE 7 en /etc/login.defs para las nuevas. | V7: sudo chage -l est01 → Maximum number of days between password change : 90. |
| Auditoría y registro | Un cambio inseguro (o+w, SUID nuevo, sudo de más, ACL personal) pasa inadvertido. | Trazabilidad y responsabilidad | /usr/local/sbin/auditoria.sh con cuatro consultas y bitácora /var/log/auditoria.log; auditoria.timer los lunes 06:00; supervision.timer diario. | V8: archivo con o+w → consulta 1 = 1; tras chmod o-w → las cuatro en 0 (E5). |
| Respaldo | Se pierde /srv/datos o se restaura sin permisos ni ACL. | Disponibilidad y recuperación | respaldo.sh con tar --acls hacia /mnt/respaldo/copias (volumen vg_respaldo, disco propio); domingo 02:00 como svc_respaldo; 4 copias. | V9: diff -r /srv/datos /tmp/restaurar/srv/datos sin salida; getfacl muestra group:grp_docentes:r-x. |
| Clientes Windows (GPO) | Puestos de la sala sin bloqueo de pantalla, contraseñas débiles y estudiantes que cambian la configuración. | Configuración centralizada; mínimo privilegio | Cuatro GPO de la sección 5: contraseñas (dominio, exigida), bloqueo de pantalla y unidad Z: (UO Sala-P2-2) y restricciones solo para estudiantes (filtrado). | V10: gpresult /r /scope user → en la sala, dominio y GPO aplicadas; en el equipo propio, «Estación de trabajo independiente» y n/a. |

## 2 · Cuentas, grupos y permisos heredados (C3)

| Directorio | Propietario:grupo | Modo | ACL de acceso | ACL por defecto | Quién escribe |
|---|---|---|---|---|---|
| /srv/datos | root:grp_datos | 0770 | — | — | root (raíz del volumen; solo travesía) |
| /srv/datos/material | docente01:grp_docentes | 2770 | g:grp_estudiantes:r-x | g:grp_docentes:rwx, g:grp_estudiantes:r-x, o::--- | grp_docentes |
| /srv/datos/grupos | root:grp_datos | 0750 | — | — | root (contenedor de g01–g15) |
| /srv/datos/grupos/g01 … g15 | root:gNN | 2770 | g:grp_docentes:r-x | g:gNN:rwx, g:grp_docentes:r-x, o::--- | gNN (los integrantes de ese grupo) |
| /srv/datos/entregas | docente01:grp_estudiantes | 3770 | g:grp_docentes:rwx | g:grp_docentes:rwx, o::--- | grp_estudiantes y grp_docentes; cada quien borra solo lo suyo |
| /srv/datos/comun | root:grp_datos | 1777 | — | — | todo grp_datos; bit pegajoso |

**E2**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:15:44 PM -05 2026
melwin@com10-g03:~$ getent group sudo grp_docentes grp_estudiantes grp_datos grp_respaldo g01 g02; id melwin docente01 est01 est03 svc_respaldo
sudo:x:27:melwin
grp_docentes:x:2004:docente01
grp_estudiantes:x:2003:cgomez,est01,est02,est03,est04,est05,est06,est07,est08,est09,est10,est11,est12,est13,est14,est15,est16,est17,est18,est19,est20,est21,est22,est23,est24,est25,est26,est27,est28,est29,est30
grp_datos:x:2001:melwin,cgomez,docente01,est01,est02,est03,est04,est05,est06,est07,est08,est09,est10,est11,est12,est13,est14,est15,est16,est17,est18,est19,est20,est21,est22,est23,est24,est25,est26,est27,est28,est29,est30
grp_respaldo:x:2002:melwin,svc_respaldo
g01:x:2101:cgomez,est01,est02
g02:x:2102:est03,est04
uid=1000(melwin) gid=1000(melwin) groups=1000(melwin),4(adm),24(cdrom),27(sudo),30(dip),46(plugdev),101(lxd),988(vboxsf),2001(grp_datos),2002(grp_respaldo)
uid=1002(docente01) gid=1002(docente01) groups=1002(docente01),2001(grp_datos),2004(grp_docentes)
uid=1003(est01) gid=1003(est01) groups=1003(est01),2001(grp_datos),2003(grp_estudiantes),2101(g01)
uid=1005(est03) gid=1005(est03) groups=1005(est03),2001(grp_datos),2003(grp_estudiantes),2102(g02)
uid=996(svc_respaldo) gid=985(svc_respaldo) groups=985(svc_respaldo),2002(grp_respaldo)
melwin@com10-g03:~$
```

**E3 (con V1 a V4)**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:15:47 PM -05 2026
melwin@com10-g03:~$ ls -ld /srv/datos/* /srv/datos/grupos/g01 /srv/datos/grupos/g02; sudo getfacl -p /srv/datos/material /srv/datos/grupos/g01 /srv/datos/entregas /srv/datos/comun
-rw-------   1 root      root             9216 Dec  2 20:53 /srv/datos/aquota.user
drwxrwxrwt   2 root      grp_datos        4096 Dec  5 14:15 /srv/datos/comun
drwxrws--T+  2 docente01 grp_estudiantes  4096 Nov 16 13:35 /srv/datos/entregas
drwxr-x---  17 root      grp_datos        4096 Nov 16 13:35 /srv/datos/grupos
drwxrws---+  2 root      g01              4096 Dec  5 14:15 /srv/datos/grupos/g01
drwxrws---+  2 root      g02              4096 Nov 16 13:35 /srv/datos/grupos/g02
drwx------   2 root      root            16384 Nov 16 13:14 /srv/datos/lost+found
drwxrws---+  2 docente01 grp_docentes     4096 Nov 16 13:35 /srv/datos/material
[sudo] password for melwin: 
# file: /srv/datos/material
# owner: docente01
# group: grp_docentes
# flags: -s-
user::rwx
group::rwx
group:grp_estudiantes:r-x
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:grp_estudiantes:r-x
default:group:grp_docentes:rwx
default:mask::rwx
default:other::---

# file: /srv/datos/grupos/g01
# owner: root
# group: g01
# flags: -s-
user::rwx
group::rwx
group:grp_docentes:r-x
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:grp_docentes:r-x
default:group:g01:rwx
default:mask::rwx
default:other::---

# file: /srv/datos/entregas
# owner: docente01
# group: grp_estudiantes
# flags: -st
user::rwx
group::rwx
group:grp_docentes:rwx
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:grp_docentes:rwx
default:mask::rwx
default:other::---

# file: /srv/datos/comun
# owner: root
# group: grp_datos
# flags: --t
user::rwx
group::rwx
other::rwx

melwin@com10-g03:~$ # V1 · est03 (grupo g02) intenta escribir en el área de g01
melwin@com10-g03:~$ sudo -u est03 touch /srv/datos/grupos/g01/prueba.txt
touch: cannot touch '/srv/datos/grupos/g01/prueba.txt': Permission denied
melwin@com10-g03:~$ # V2 · est01 (grupo g01) escribe con umask 0022
melwin@com10-g03:~$ sudo -u est01 bash -c 'umask 0022; echo dato > /srv/datos/grupos/g01/informe.txt'; sudo ls -l /srv/datos/grupos/g01/informe.txt; sudo getfacl -p /srv/datos/grupos/g01/informe.txt
-rw-rw----+ 1 est01 g01 5 Dec  5 14:15 /srv/datos/grupos/g01/informe.txt
# file: /srv/datos/grupos/g01/informe.txt
# owner: est01
# group: g01
user::rw-
group::rwx			#effective:rw-
group:grp_docentes:r-x		#effective:r--
group:g01:rwx			#effective:rw-
mask::rw-
other::---

melwin@com10-g03:~$ # V3 · docente01 (solo lectura en g01) lee y luego intenta agregar una línea
melwin@com10-g03:~$ sudo -u docente01 cat /srv/datos/grupos/g01/informe.txt; sudo -u docente01 bash -c 'echo otra >> /srv/datos/grupos/g01/informe.txt'
dato
bash: line 1: /srv/datos/grupos/g01/informe.txt: Permission denied
melwin@com10-g03:~$ # V4 · est01 crea aviso.txt en el directorio común; est02 intenta borrarlo
melwin@com10-g03:~$ sudo -u est01 touch /srv/datos/comun/aviso.txt; ls -ld /srv/datos/comun; ls -l /srv/datos/comun/aviso.txt; sudo -u est02 rm -f /srv/datos/comun/aviso.txt
drwxrwxrwt 2 root grp_datos 4096 Dec  5 14:15 /srv/datos/comun
-rw-rw-r-- 1 est01 est01 0 Dec  5 14:15 /srv/datos/comun/aviso.txt
rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted
melwin@com10-g03:~$
```

| Ver. | Previsto | Observado | Cumple |
|---|---|---|---|
| V1 | sudo -u est03 touch /srv/datos/grupos/g01/prueba.txt → est03 es de g02: Permission denied | touch: cannot touch '/srv/datos/grupos/g01/prueba.txt': Permission denied | Sí |
| V2 | est01 (g01) con umask 0022 → -rw-rw----+ y grupo g01; sin ACL saldría 644 | -rw-rw----+ 1 est01 g01 5 Dec  5 14:15 /srv/datos/grupos/g01/informe.txt (mask::rw-) | Sí |
| V3 | docente01 (solo lectura) lee «dato»; el >> responde Permission denied | dato<br>bash: line 1: /srv/datos/grupos/g01/informe.txt: Permission denied | Sí |
| V4 | est01 crea aviso.txt en comun; est02 rm -f → Operation not permitted (drwxrwxrwt) | drwxrwxrwt 2 root grp_datos … /srv/datos/comun<br>rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted | Sí |

## 3 · Privilegios, acceso remoto y contraseñas (C4)

Administra solo el grupo sudo, que tiene un único miembro (melwin); no hay reglas en /etc/sudoers.d y la clave de root queda bloqueada, así que la administración pasa siempre por sudo y queda registrada en el journal. En SSH se agregó /etc/ssh/sshd_config.d/10-com10-g03.conf (no se tocó sshd_config) y se validó con sshd -t antes de recargar. La vigencia de contraseñas pasa de 99999 días a 90, con 1 día mínimo y 7 de aviso.

| Control | Orden aplicada | Valor antes | Valor después |
|---|---|---|---|
| Grupo de administración | getent group sudo; sudo passwd -l root | sudo: melwin · root con clave utilizable (P) | sudo: melwin · root bloqueada (L) |
| PermitRootLogin | tee /etc/ssh/sshd_config.d/10-com10-g03.conf; sudo sshd -t; sudo systemctl reload ssh | without-password (valor por defecto) | no (+ MaxAuthTries 3, AllowGroups) |
| Vigencia de contraseñas | sudo chage -M 90 -m 1 -W 7 <cuenta> (33 cuentas); PASS_MAX_DAYS 90 en /etc/login.defs | 99999 días · Password expires: never | 90 días · Password expires: Feb 14, 2027 |

**E4 (V5 a V7)**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:15:55 PM -05 2026
melwin@com10-g03:~$ getent group sudo; sudo -l -U melwin; sudo -l -U est01; sudo sshd -T | grep -Ei 'permitrootlogin|passwordauthentication'; sudo chage -l est01
sudo:x:27:melwin
[sudo] password for melwin: 
Matching Defaults entries for melwin on com10-g03:
    env_reset, mail_badpass, secure_path=/usr/local/sbin\:/usr/local/bin\:/usr/sbin\:/usr/bin\:/sbin\:/bin\:/snap/bin, use_pty

User melwin may run the following commands on com10-g03:
    (ALL : ALL) ALL
User est01 is not allowed to run sudo on com10-g03.
permitrootlogin no
passwordauthentication yes
Last password change					: Nov 16, 2026
Password expires					: Feb 14, 2027
Password inactive					: never
Account expires						: never
Minimum number of days between password change		: 1
Maximum number of days between password change		: 90
Number of days of warning before password expires	: 7
melwin@com10-g03:~$ # Contexto: clave de root bloqueada y política para cuentas nuevas
melwin@com10-g03:~$ sudo passwd -S root; grep -E '^PASS_(MAX|MIN|WARN)' /etc/login.defs; cat /etc/ssh/sshd_config.d/10-com10-g03.conf
root L 2026-11-16 0 99999 7 -1
PASS_MAX_DAYS	90
PASS_MIN_DAYS	1
PASS_WARN_AGE	7
# com10-g03 · Entrega 3 · acceso remoto
PermitRootLogin no
PermitEmptyPasswords no
MaxAuthTries 3
LoginGraceTime 30
AllowGroups sudo grp_docentes grp_estudiantes
melwin@com10-g03:~$
```

## 4 · Auditoría y supervisión (C5)

Script [`scripts/auditoria.sh`](scripts/auditoria.sh):

```bash
#!/bin/bash
# /usr/local/sbin/auditoria.sh · grupo 03 · servidor com10-g03
# Auditoría de seguridad (COM10 · S10 · Entrega 3). Cuatro consultas, cada una con
# título, lista de hallazgos y total; todo se agrega con >> a /var/log/auditoria.log.
# Uso: sudo bash /usr/local/sbin/auditoria.sh      (0 en las cuatro = sin hallazgos)

LOG=/var/log/auditoria.log
DATOS=/srv/datos
ADMINS="melwin"                          # únicas cuentas autorizadas para sudo (plan, sección 3)
SUID_BASE=/etc/auditoria/suid_base.txt   # SUID/SGID del sistema base, revisados el 05/12/2026
TMP=$(mktemp)
trap 'rm -f "$TMP"' EXIT

if [ "$(id -u)" -ne 0 ]; then echo "Ejecute con sudo" >&2; exit 1; fi

# informe <título>: lee la lista de hallazgos de $TMP, la agrega a la bitácora con su total
informe() {
  echo "--- $1 ---"
  cat "$TMP"
  echo "Total: $(grep -c . "$TMP")"
}

echo "===== $(date '+%F %T %Z') · $(hostname) =====" >> "$LOG"

# 1 · find -perm: archivos o directorios escribibles por otros (o+w) en los datos.
#     Se excluyen los directorios con bit pegajoso (comun, modo 1777), que lo requieren.
find "$DATOS" -xdev -perm -0002 ! -type l ! \( -type d -perm -1000 \) > "$TMP"
c1=$(grep -c . "$TMP"); informe "1. Escritura para otros (o+w) en $DATOS" >> "$LOG"

# 2 · find -perm: ejecutables SUID/SGID que no están en la línea base del sistema.
find / -xdev -type f \( -perm -4000 -o -perm -2000 \) 2>/dev/null | sort | comm -23 - "$SUID_BASE" > "$TMP"
c2=$(grep -c . "$TMP"); informe "2. SUID/SGID fuera de la línea base" >> "$LOG"

# 3 · sudo -l: cuentas de persona (UID >= 1000) que pueden usar sudo sin estar en ADMINS.
: > "$TMP"
for u in $(getent passwd | awk -F: '$3>=1000 && $3<60000 {print $1}'); do
  case " $ADMINS " in *" $u "*) continue ;; esac
  if sudo -l -U "$u" 2>/dev/null | grep -q "may run the following"; then echo "$u" >> "$TMP"; fi
done
c3=$(grep -c . "$TMP"); informe "3. Cuentas con sudo fuera del grupo de administración" >> "$LOG"

# 4 · getfacl / passwd -S: entradas ACL a nombre de una persona en los datos (los permisos
#     se dan por grupo), cuentas sin contraseña (NP) y cuentas con UID 0 distintas de root.
{
  getfacl -R -p "$DATOS" 2>/dev/null | awk '/^# file:/{f=$3} /^(default:)?user:[^:]+:/{print f": "$0}'
  passwd -S -a 2>/dev/null | awk '$2=="NP"{print "sin clave: "$1}'
  awk -F: '$3==0 && $1!="root"{print "UID 0: "$1}' /etc/passwd
} > "$TMP"
c4=$(grep -c . "$TMP"); informe "4. ACL a nombre de usuario, cuentas sin clave o con UID 0" >> "$LOG"

echo "Resumen: o+w=$c1 suid=$c2 sudo=$c3 acl/cuentas=$c4" | tee -a "$LOG"
```

| Hallazgo creado a propósito | Consulta que lo detecta | Corrección aplicada | Resultado final |
|---|---|---|---|
| /srv/datos/grupos/g01/notas.txt de est01 con chmod o+w (-rw-rw--w-+) | 1. Escritura para otros (o+w): find /srv/datos -perm -0002 | sudo chmod o-w /srv/datos/grupos/g01/notas.txt | Resumen: o+w=0 suid=0 sudo=0 acl/cuentas=0 (las cuatro en 0) |

**E5 (V8)**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:17:17 PM -05 2026
melwin@com10-g03:~$ # Hallazgo creado a propósito: archivo con escritura para otros (o+w) en el área de g01
melwin@com10-g03:~$ sudo -u est01 bash -c 'echo nota > /srv/datos/grupos/g01/notas.txt; chmod o+w /srv/datos/grupos/g01/notas.txt'; sudo ls -l /srv/datos/grupos/g01/notas.txt
[sudo] password for melwin: 
-rw-rw--w-+ 1 est01 g01 5 Dec  5 14:17 /srv/datos/grupos/g01/notas.txt
melwin@com10-g03:~$ # Auditoría ANTES de corregir
melwin@com10-g03:~$ sudo bash /usr/local/sbin/auditoria.sh
Resumen: o+w=1 suid=0 sudo=0 acl/cuentas=0
melwin@com10-g03:~$ # Corrección: se quita o+w
melwin@com10-g03:~$ sudo chmod o-w /srv/datos/grupos/g01/notas.txt; sudo ls -l /srv/datos/grupos/g01/notas.txt
-rw-rw----+ 1 est01 g01 5 Dec  5 14:17 /srv/datos/grupos/g01/notas.txt
melwin@com10-g03:~$ # Auditoría DESPUÉS de corregir
melwin@com10-g03:~$ sudo bash /usr/local/sbin/auditoria.sh; sudo tail -n 30 /var/log/auditoria.log
Resumen: o+w=0 suid=0 sudo=0 acl/cuentas=0
===== 2026-12-05 14:17:20 -05 · com10-g03 =====
--- 1. Escritura para otros (o+w) en /srv/datos ---
/srv/datos/grupos/g01/notas.txt
Total: 1
--- 2. SUID/SGID fuera de la línea base ---
Total: 0
--- 3. Cuentas con sudo fuera del grupo de administración ---
Total: 0
--- 4. ACL a nombre de usuario, cuentas sin clave o con UID 0 ---
Total: 0
Resumen: o+w=1 suid=0 sudo=0 acl/cuentas=0
===== 2026-12-05 14:17:24 -05 · com10-g03 =====
--- 1. Escritura para otros (o+w) en /srv/datos ---
Total: 0
--- 2. SUID/SGID fuera de la línea base ---
Total: 0
--- 3. Cuentas con sudo fuera del grupo de administración ---
Total: 0
--- 4. ACL a nombre de usuario, cuentas sin clave o con UID 0 ---
Total: 0
Resumen: o+w=0 suid=0 sudo=0 acl/cuentas=0
melwin@com10-g03:~$
```

**E6**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:18:23 PM -05 2026
melwin@com10-g03:~$ sudo bash /usr/local/sbin/supervision.sh; journalctl -p err -b --no-pager | tail -n 10
Supervisión registrada en /var/log/supervision.log (2026-12-05 14:18:26)
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* vmwgfx seems to be running on an unsupported hypervisor.
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* This configuration is likely broken.
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* Please switch to a supported graphics device to avoid problems.
melwin@com10-g03:~$ # Última entrada de la bitácora de supervisión
melwin@com10-g03:~$ sudo tail -n 22 /var/log/supervision.log
LISTEN 0      50              [::]:445          [::]:*    users:(("smbd",pid=1088,fd=28))
LISTEN 0      128             [::]:22           [::]:*    users:(("sshd",pid=1046,fd=4)) 

--- 8. Errores del registro desde el último arranque ---
Líneas de error (prioridad err o superior): 3 → OK
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* vmwgfx seems to be running on an unsupported hypervisor.
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* This configuration is likely broken.
Dec 05 14:09:19 com10-g03 kernel: vmwgfx 0000:00:02.0: [drm] *ERROR* Please switch to a supported graphics device to avoid problems.

--- 9. Último respaldo programado ---
datos_2026-12-05_1413.tar.gz · 52M · hace 0 día(s) · copias retenidas: 4
Estado: OK
NEXT                        LEFT LAST                        PASSED UNIT           ACTIVATES
Sun 2026-12-06 02:00:00 -05  11h Wed 2026-12-02 20:10:22 -05      - respaldo.timer respaldo.service

--- 10. Cuotas de /srv/datos más cercanas al límite ---
Cuenta      usado   blando   duro
docente01  1501M   1900M  2048M
est03      30724K  450M   500M
est01      20492K  450M   500M
est02      4K      450M   500M
===== fin de la ejecución 14:18:26 =====
melwin@com10-g03:~$ # Rutinas programadas
melwin@com10-g03:~$ systemctl list-timers --no-pager supervision.timer auditoria.timer respaldo.timer
NEXT                             LEFT LAST                        PASSED UNIT              ACTIVATES
Sun 2026-12-06 02:00:00 -05       11h Wed 2026-12-02 20:10:22 -05      - respaldo.timer    respaldo.service
Sun 2026-12-06 07:00:00 -05       16h -                                - supervision.timer supervision.service
Mon 2026-12-07 06:00:00 -05 1 day 15h -                                - auditoria.timer   auditoria.service

3 timers listed.
Pass --all to see loaded but inactive timers, too.
melwin@com10-g03:~$
```

## 5 · Directivas de grupo para los clientes (C6)

| GPO | Nodo | Ruta y configuración | Valor | Vínculo (UO) | Filtrado |
|---|---|---|---|---|---|
| GPO-Sala-Contraseñas | Equipo | Configuración del equipo > Directivas > Configuración de Windows > Configuración de seguridad > Directivas de cuenta > Directiva de contraseñas: Longitud mínima · Vigencia máxima · Historial · Requisitos de complejidad | 10 caracteres · 90 días · 5 contraseñas · Habilitada | Dominio (vínculo exigido) | Ninguno: la directiva de contraseñas de las cuentas del dominio solo rige vinculada al dominio |
| GPO-Sala-Bloqueo | Usuario | Configuración de usuario > Directivas > Plantillas administrativas > Panel de control > Personalización: Habilitar protector de pantalla · Proteger el protector con contraseña · Tiempo de espera | Habilitada · Habilitada · 600 s | UO Sala-P2-2 | Ninguno: rige para estudiantes y docentes |
| GPO-Sala-Estudiantes | Usuario | Configuración de usuario > Directivas > Plantillas administrativas > Panel de control > Prohibir el acceso a Configuración de PC y a Panel de control · Sistema > Impedir el acceso al símbolo del sistema | Habilitada · Habilitada (sin deshabilitar scripts) | UO Sala-P2-2 | Filtrado de seguridad: Denegar «Aplicar directiva de grupo» a GG_Docentes |
| GPO-Sala-UnidadCurso | Usuario | Configuración de usuario > Preferencias > Configuración de Windows > Asignaciones de unidades: Z: → \\com10-g03\curso | Acción Actualizar · Volver a conectar | UO Sala-P2-2 | Usuarios autenticados reemplazado por GG_Estudiantes y GG_Docentes (los del recurso [curso]) |

**Precedencia.** Orden LSDOU: local, sitio, dominio y UO; a igual configuración gana la última en aplicarse, es decir, la UO más cercana a la cuenta. Un estudiante de la UO Sala-P2-2 recibe las cuatro GPO: Panel de control y símbolo del sistema prohibidos, bloqueo a los 600 s, unidad Z: y contraseñas de 10 caracteres y 90 días. Un docente de la misma UO recibe el bloqueo, Z: y las contraseñas, pero no GPO-Sala-Estudiantes, porque el filtrado de seguridad le niega «Aplicar directiva de grupo». GPO-Sala-Contraseñas va vinculada al dominio y marcada como exigida: ninguna UO inferior puede reemplazar esos valores, ni siquiera con «Bloquear herencia».

**E8 (V10) · equipo Windows propio**

```text
C:\Users\USUARIO>whoami & hostname & echo %date% %time%
scarly\melwin
SCARLY
sáb 05/12/2026 14:22:21,38

C:\Users\USUARIO>gpresult /r /scope user

Herramienta de resultados para la Directiva de grupos del
sistema operativo Microsoft (R) Windows (R) v2.0
© Microsoft Corporation. Todos los derechos reservados.

Creado el ‎5/‎12/‎2026 a las 2:22:23 p. m.



RSOP datos para SCARLY\MELWIN en SCARLY : modo de inicio de sesión
-------------------------------------------------------------------

Configuración del sistema operativo: Estación de trabajo independiente
Versión del sistema operativo:       10.0.26300
Nombre de sitio:                   n/a
Perfil móvil:             n/a
Perfil local:                        C:\Users\USUARIO
¿Conectado a un vínculo de baja velocidad?: No


CONFIGURACIÓN DE USUARIO
-------------------------
    
    Última vez que se aplicó la Directiva de grupo: 5/12/2026 a las 7:47:07 a. m.
    Directivas de grupo aplicadas desden/a
    Umbral del vínculo de baja velocidad de las Directivas de grupo:500 kbps
    Nombre de dominio:                   DESKTOP-UI2UI4L
    Tipo de dominio:                     WindowsNT 4
    
    Objetos de directiva de grupo aplicados
    ----------------------------------------
        n/a

    Los objetos GPO siguientes no se aplicaron porque fueron filtrados
    -------------------------------------------------------------------
        Directiva de grupo local
            Filtrar:  No aplicado (vacío)

    El usuario es parte de los siguientes Grupos de seguridad
    ---------------------------------------------------------
        Ninguno
        Everyone
        Cuenta local y miembro del grupo de administradores
        Administradores
        Usuarios
        NT AUTHORITY\INTERACTIVE
        CONSOLE LOGON
        NT AUTHORITY\Authenticated Users
        This Organization
        Cuenta local
        LOCAL
        NTLM Authentication
        High Mandatory Level

C:\Users\USUARIO>whoami /groups

INFORMACIÓN DE GRUPO
--------------------

Nombre de grupo                                                  Tipo           SID          Atributos                                                               
================================================================ ============== ============ ========================================================================
Everyone                                                         Grupo conocido S-1-1-0      Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\Cuenta local y miembro del grupo de administradores Grupo conocido S-1-5-114    Grupo usado solo para denegar                                           
BUILTIN\Administradores                                          Alias          S-1-5-32-544 Grupo usado solo para denegar                                           
BUILTIN\Usuarios                                                 Alias          S-1-5-32-545 Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\INTERACTIVE                                         Grupo conocido S-1-5-4      Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
CONSOLE LOGON                                                    Grupo conocido S-1-2-1      Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\Authenticated Users                                 Grupo conocido S-1-5-11     Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\This Organization                                   Grupo conocido S-1-5-15     Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\Cuenta local                                        Grupo conocido S-1-5-113    Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
LOCAL                                                            Grupo conocido S-1-2-0      Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
NT AUTHORITY\NTLM Authentication                                 Grupo conocido S-1-5-64-10  Grupo obligatorio, Habilitado de manera predeterminada, Grupo habilitado
Mandatory Label\Medium Mandatory Level                           Etiqueta       S-1-16-8192

C:\Users\USUARIO>net accounts
Tiempo antes del cierre forzado:                  Nunca
Duración mín. de contraseña (días):               0
Duración máx. de contraseña (días):               42
Longitud mínima de contraseña:                    0
Duración del historial de contraseñas:            Ninguna
Umbral de bloqueo:                                10
Duración de bloqueo (minutos):                    10
Ventana de obs. de bloqueo (minutos):             10
Rol del servidor:                                 ESTACION DE TRABAJO
Se ha completado el comando correctamente.
```

**Interpretación.** El equipo propio (SCARLY, Windows 11, cuenta local scarly\melwin) es una estación de trabajo independiente: «Nombre de dominio: DESKTOP-UI2UI4L» con tipo WindowsNT 4 es el nombre local de equipo y grupo de trabajo, no un dominio de Active Directory, y por eso «Objetos de directiva de grupo aplicados: n/a»; la Directiva de grupo local aparece filtrada como «No aplicado (vacío)» porque no tiene valores configurados. whoami /groups muestra un administrador local con token filtrado por UAC (Administradores «solo para denegar», nivel Medium). net accounts da los valores por defecto de Windows: vigencia máxima 42 días, longitud mínima 0 y bloqueo tras 10 intentos; en la sala, GPO-Sala-Contraseñas los llevaría a 10 caracteres y 90 días.

## 6 · Respaldo y restauración (C7)

| Qué se copia | Destino | Frecuencia | Retención | Responsable |
|---|---|---|---|---|
| /srv/datos completo (material, entregas, grupos, comun y cuotas) con permisos, setgid, bit pegajoso y ACL | /mnt/respaldo/copias (vg_respaldo/lv__respaldo, disco com10-g03_respaldo.vdi) | Semanal: domingo 02:00 (respaldo.timer, Persistent=true) | 4 copias (caso base) | svc_respaldo (automático); melwin revisa la verificación 9 de supervision.sh |
| Prueba de restauración en /tmp/restaurar con diff y getfacl | /tmp/restaurar (temporal) | Mensual y después de cada cambio de permisos | Se borra al terminar la prueba | melwin |

Script [`scripts/respaldo.sh`](scripts/respaldo.sh):

```bash
#!/bin/bash
# /usr/local/sbin/respaldo.sh · grupo 03 · servidor com10-g03
# Copia completa de /srv/datos al volumen de respaldo de la Entrega 1 (vg_respaldo/lv__respaldo
# montado en /mnt/respaldo). Conserva permisos, setgid, bit pegajoso y ACL (--acls).
# Lo ejecuta respaldo.timer (domingo 02:00) como svc_respaldo; también: sudo bash respaldo.sh
# Retención de la ficha del caso: 4 copias.
set -euo pipefail

ORIGEN=/srv/datos
DESTINO=/mnt/respaldo/copias
RETENCION=4
archivo="$DESTINO/datos_$(date +%F_%H%M).tar.gz"

mountpoint -q /mnt/respaldo || { echo "ERROR: /mnt/respaldo no está montado" >&2; exit 1; }
mkdir -p "$DESTINO"

# Rutas guardadas como srv/datos/... para restaurar con -C /tmp/restaurar
tar --acls --xattrs -czpf "$archivo" -C / "${ORIGEN#/}"

# Retención: se borran las copias más antiguas por encima de RETENCION
ls -1t "$DESTINO"/datos_*.tar.gz | tail -n +$((RETENCION + 1)) | xargs -r rm -f

echo "respaldo creado: $archivo ($(du -h "$archivo" | cut -f1)); copias retenidas: $(ls -1 "$DESTINO"/datos_*.tar.gz | wc -l)"
```

**E7 (V9)**

```text
melwin@com10-g03:~$ whoami; hostname; TZ=America/Bogota date
melwin
com10-g03
Sat Dec  5 02:18:45 PM -05 2026
melwin@com10-g03:~$ sudo bash /usr/local/sbin/respaldo.sh; ls -lh /mnt/respaldo/copias
respaldo creado: /mnt/respaldo/copias/datos_2026-12-05_1418.tar.gz (52M); copias retenidas: 4
total 206M
-rw-r--r-- 1 svc_respaldo grp_respaldo 52M Nov 23 19:29 datos_2026-11-23_1928.tar.gz
-rw-r--r-- 1 svc_respaldo grp_respaldo 52M Dec  2 20:12 datos_2026-12-02_2010.tar.gz
-rw-r--r-- 1 svc_respaldo grp_respaldo 52M Dec  5 14:14 datos_2026-12-05_1413.tar.gz
-rw-r--r-- 1 root         root         52M Dec  5 14:19 datos_2026-12-05_1418.tar.gz
melwin@com10-g03:~$ C=$(ls -1t /mnt/respaldo/copias/datos_*.tar.gz | head -1); echo "copia a restaurar: $C"
copia a restaurar: /mnt/respaldo/copias/datos_2026-12-05_1418.tar.gz
melwin@com10-g03:~$ sudo rm -rf /tmp/restaurar; sudo mkdir -p /tmp/restaurar; sudo tar --acls -xzpf "$C" -C /tmp/restaurar; sudo diff -r /srv/datos /tmp/restaurar/srv/datos && echo "diff: sin diferencias"; sudo getfacl -p /tmp/restaurar/srv/datos/grupos/g01
diff: sin diferencias
# file: /tmp/restaurar/srv/datos/grupos/g01
# owner: root
# group: g01
# flags: -s-
user::rwx
group::rwx
group:grp_docentes:r-x
mask::rwx
other::---
default:user::rwx
default:group::rwx
default:group:grp_docentes:r-x
default:group:g01:rwx
default:mask::rwx
default:other::---

melwin@com10-g03:~$ # V9 · contraste: la misma copia restaurada SIN --acls
melwin@com10-g03:~$ sudo rm -rf /tmp/restaurar_sin; sudo mkdir -p /tmp/restaurar_sin; sudo tar -xzpf "$C" -C /tmp/restaurar_sin; sudo getfacl -p /tmp/restaurar_sin/srv/datos/grupos/g01; sudo ls -ld /tmp/restaurar/srv/datos/grupos/g01 /tmp/restaurar_sin/srv/datos/grupos/g01
# file: /tmp/restaurar_sin/srv/datos/grupos/g01
# owner: root
# group: g01
# flags: -s-
user::rwx
group::rwx
other::---

drwxrws---  2 root g01 4096 Dec  5 14:17 /tmp/restaurar_sin/srv/datos/grupos/g01
drwxrws---+ 2 root g01 4096 Dec  5 14:17 /tmp/restaurar/srv/datos/grupos/g01
melwin@com10-g03:~$
```

## 7 · Evidencia en línea y aporte (C8)

- Repositorio: <https://github.com/melwinguzman33-sys/com10-g03>
- Manual: <https://melwinguzman33-sys.github.io/com10-g03/>

| Integrante | Usuario GitHub | Secciones a cargo |
|---|---|---|
| Guzmán Guzmán, Melwin David | melwinguzman33-sys | 0, 2, 4, 6, 7 y 8 (servidor, permisos, auditoría, respaldo, repositorio) |
| López, Jesús | pendiente | 1, 3 y 5 (plan de seguridad, privilegios y SSH, directivas de grupo) |

## 8 · Verificaciones de aceptación

| Ver. | Resultado esperado | Resultado obtenido | Cumple |
|---|---|---|---|
| V1 | touch: cannot touch '…/prueba.txt': Permission denied | touch: cannot touch '/srv/datos/grupos/g01/prueba.txt': Permission denied | Sí |
| V2 | -rw-rw----+ con el grupo del área. Con umask 0022 el previsto sin ACL sería 644: si sale 644, la ACL por defecto no rige | -rw-rw----+ 1 est01 g01 5 Dec  5 14:15 /srv/datos/grupos/g01/informe.txt (mask::rw-) | Sí |
| V3 | Muestra «dato»; la escritura responde Permission denied | dato<br>bash: line 1: /srv/datos/grupos/g01/informe.txt: Permission denied | Sí |
| V4 | rm: cannot remove '…/aviso.txt': Operation not permitted (modo drwxrwxrwt) | drwxrwxrwt 2 root grp_datos … /srv/datos/comun<br>rm: cannot remove '/srv/datos/comun/aviso.txt': Operation not permitted | Sí |
| V5 | User <cuenta> is not allowed to run sudo on com10-gNN. | User est01 is not allowed to run sudo on com10-g03. | Sí |
| V6 | permitrootlogin no (el valor por defecto de Ubuntu 24.04 es without-password) | permitrootlogin no | Sí |
| V7 | Maximum number of days between password change : el valor del plan (por ejemplo, 90) | Maximum number of days between password change		: 90 (expira el 14/02/2027) | Sí |
| V8 | Antes: 1 o más en la consulta del hallazgo. Después: las cuatro consultas en 0 | Antes: Resumen: o+w=1 suid=0 sudo=0 acl/cuentas=0<br>Después: Resumen: o+w=0 suid=0 sudo=0 acl/cuentas=0 | Sí |
| V9 | diff sin salida y getfacl con las entradas de grupo. Restaurada sin --acls, getfacl no muestra ninguna | diff: sin diferencias · con --acls: group:grp_docentes:r-x y default:group:g01:rwx · sin --acls: solo user/group/other y sin «+» en ls | Sí |
| V10 | Sala: nombre de dominio, controlador y GPO aplicadas. Equipo propio: «<equipo local>» y n/a. Ambos se aceptan si se interpretan | Estación de trabajo independiente; dominio DESKTOP-UI2UI4L (WindowsNT 4); GPO aplicadas: n/a; Directiva de grupo local filtrada: No aplicado (vacío) | Sí |

## 9 · Limitaciones y fuentes

Jesús López aún no ha confirmado su usuario de GitHub, así que el repositorio no tiene commits suyos: debe quedar como colaborador y subir su sección con su propia cuenta. Las GPO no se crearon porque en la sala no se permite y el equipo propio no pertenece a un dominio; la sección 5 es diseño y E8 se leyó en una estación independiente. La VM sigue con 1 vCPU por el conflicto de VirtualBox con Hyper-V y las copias quedan en el mismo equipo físico. Siguiente paso: copia externa semanal y un dominio de prueba en la VM WServer.

- Canonical · Ubuntu Server documentation: <https://documentation.ubuntu.com/server/>
- Ubuntu Manpages (noble) · setfacl(1): <https://manpages.ubuntu.com/manpages/noble/man1/setfacl.1.html>
- Ubuntu Manpages (noble) · sshd_config(5): <https://manpages.ubuntu.com/manpages/noble/man5/sshd_config.5.html>
- Ubuntu Manpages (noble) · chage(1): <https://manpages.ubuntu.com/manpages/noble/man1/chage.1.html>
- Ubuntu Manpages (noble) · tar(1): <https://manpages.ubuntu.com/manpages/noble/man1/tar.1.html>
- Microsoft Learn · gpresult: <https://learn.microsoft.com/es-es/windows-server/administration/windows-commands/gpresult>
- Microsoft Learn · Group Policy Hierarchy (LSDOU): <https://learn.microsoft.com/en-us/previous-versions/windows/desktop/policy/group-policy-hierarchy>
- GitHub Docs · Configurar una fuente de publicación para GitHub Pages: <https://docs.github.com/es/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site>
