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
