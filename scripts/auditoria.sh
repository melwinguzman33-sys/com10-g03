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
