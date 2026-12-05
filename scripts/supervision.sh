#!/bin/bash
# /usr/local/sbin/supervision.sh · grupo 03 · servidor com10-g03
# Rutina de supervisión del plan de la Entrega 2 (COM10 · RA2).
# Recoge los indicadores de la sección 3 y los agrega con >> a /var/log/supervision.log.
# Uso: sudo bash /usr/local/sbin/supervision.sh

LOG=/var/log/supervision.log
NPROC=$(nproc)

# Umbrales de la sección 3
CARGA_ATENCION=0.70      # carga de 5 min frente a nproc (× nproc)
CARGA_CRITICA=1.00
MEM_ATENCION_MB=1024     # memoria available
MEM_CRITICA_MB=512
SWAP_ATENCION_MB=256     # intercambio usado
SWAP_CRITICA_MB=1536
USO_ATENCION=70          # Use% de cada sistema de archivos
USO_CRITICO=80
CPU_PROC_ATENCION=50     # %CPU del proceso que más consume
CPU_PROC_CRITICO=90
ERRORES_ATENCION=4       # líneas err desde el arranque (línea base: 3 avisos conocidos de vmwgfx)
ERRORES_CRITICO=10
SERVICIOS="ssh smbd respaldo.timer"

nivel() {  # nivel <valor> <atención> <crítico> [inverso]  -> OK | ATENCIÓN | CRÍTICO
  if [ "$4" = "inverso" ]; then
    awk -v v="$1" -v a="$2" -v c="$3" 'BEGIN{ if (v<=c) print "CRÍTICO"; else if (v<=a) print "ATENCIÓN"; else print "OK" }'
  else
    awk -v v="$1" -v a="$2" -v c="$3" 'BEGIN{ if (v>=c) print "CRÍTICO"; else if (v>=a) print "ATENCIÓN"; else print "OK" }'
  fi
}

titulo() { echo; echo "--- $1 ---"; }

{
echo
echo "===== $(date '+%F %T %Z') · $(hostname) · supervision.sh ====="

titulo "1. Identificación y tiempo en marcha"
hostnamectl --static
uptime -p
echo "Último arranque: $(uptime -s)"

titulo "2. Carga promedio frente a núcleos (nproc = $NPROC)"
read -r c1 c5 c15 _ < /proc/loadavg
rel=$(awk -v c="$c5" -v n="$NPROC" 'BEGIN{ printf "%.2f", c/n }')
echo "Carga 1 · 5 · 15 min: $c1 · $c5 · $c15   carga5/nproc = $rel"
echo "Estado: $(nivel "$rel" $CARGA_ATENCION $CARGA_CRITICA)  (atención ≥ $CARGA_ATENCION × nproc, crítico ≥ $CARGA_CRITICA × nproc)"

titulo "3. Memoria disponible e intercambio"
free -h
avail=$(free -m | awk '/^Mem:/{print $7}')
swapu=$(free -m | awk '/^Swap:/{print $3}')
echo "Memoria available: $avail MiB → $(nivel "$avail" $MEM_ATENCION_MB $MEM_CRITICA_MB inverso)  (atención < $MEM_ATENCION_MB MiB, crítico < $MEM_CRITICA_MB MiB)"
echo "Intercambio usado: $swapu MiB → $(nivel "$swapu" $SWAP_ATENCION_MB $SWAP_CRITICA_MB)  (atención > $SWAP_ATENCION_MB MiB, crítico > $SWAP_CRITICA_MB MiB)"

titulo "4. Ocupación de cada sistema de archivos del particionado"
df -hT / /boot /boot/efi /srv/datos /mnt/respaldo
df --output=pcent,target / /boot /boot/efi /srv/datos /mnt/respaldo | tail -n +2 | while read -r p t; do
  p=${p%\%}
  echo "Use% de $t: $p % → $(nivel "$p" $USO_ATENCION $USO_CRITICO)"
done

titulo "5. Procesos que más consumen CPU (dueño y prioridad)"
ps -eo pid,user,ni,%cpu,%mem,rss,etime,comm --sort=-%cpu | head -n 6
# %CPU instantáneo: segunda muestra de top con intervalo de 1 s (ps da el promedio de toda la vida del proceso)
read -r top_pid top_usr top_ni top_cpu top_cmd < <(top -b -n 2 -d 1 -o %CPU | awk '/^top -/{n++} n==2 && $1 ~ /^[0-9]+$/ {print $1, $2, $4, $9, $12; exit}')
echo "Proceso de mayor %CPU (muestra de 1 s): PID $top_pid · $top_cmd · $top_usr · NI $top_ni · $top_cpu % → $(nivel "$top_cpu" $CPU_PROC_ATENCION $CPU_PROC_CRITICO)"

titulo "6. Servicios del caso"
for s in $SERVICIOS; do
  printf '%-16s activo: %-8s habilitado: %s\n' "$s" "$(systemctl is-active "$s")" "$(systemctl is-enabled "$s")"
done
fallidas=$(systemctl --failed --no-legend --plain | wc -l)
echo "Unidades fallidas: $fallidas"
inactivos=0; for s in $SERVICIOS; do systemctl -q is-active "$s" || inactivos=$((inactivos + 1)); done
if [ "$inactivos" -gt 0 ] || [ "$fallidas" -gt 0 ]; then echo "Estado: CRÍTICO"; else echo "Estado: OK"; fi

titulo "7. Puertos en escucha de los servicios (22 SSH, 445 SMB)"
ss -tlnp '( sport = :22 or sport = :445 )'

titulo "8. Errores del registro desde el último arranque"
errores=$(journalctl -p err -b --no-pager -q | wc -l)
echo "Líneas de error (prioridad err o superior): $errores → $(nivel "$errores" $ERRORES_ATENCION $ERRORES_CRITICO)"
journalctl -p err -b --no-pager -q | tail -n 5

titulo "9. Último respaldo programado"
ultimo=$(ls -1t /mnt/respaldo/copias/datos_*.tar.gz 2>/dev/null | head -n 1)
if [ -n "$ultimo" ]; then
  dias=$(( ( $(date +%s) - $(stat -c %Y "$ultimo") ) / 86400 ))
  echo "$(basename "$ultimo") · $(du -h "$ultimo" | cut -f1) · hace $dias día(s) · copias retenidas: $(ls -1 /mnt/respaldo/copias/datos_*.tar.gz | wc -l)"
  if [ "$dias" -gt 8 ]; then echo "Estado: CRÍTICO (más de 8 días sin respaldo)"; elif [ "$dias" -gt 7 ]; then echo "Estado: ATENCIÓN"; else echo "Estado: OK"; fi
else
  echo "Sin copias en /mnt/respaldo/copias → CRÍTICO"
fi
systemctl list-timers respaldo.timer --no-pager | head -n 2

titulo "10. Cuotas de /srv/datos más cercanas al límite"
echo "Cuenta      usado   blando   duro"
repquota -s /srv/datos | awk '$2 ~ /^[-+][-+]$/ && $4 != "0K" {print $1, $3, $4, $5}' | sort -k2 -h -r | head -n 5 | column -t

echo "===== fin de la ejecución $(date '+%T') ====="
} >> "$LOG" 2>&1

echo "Supervisión registrada en $LOG ($(date '+%F %T'))"
