#!/bin/bash
# Lance la sauvegarde Immich vers le NAS seulement si la derniere reussie date de plus de MAX_DAYS jours.
# Prevu pour tourner souvent (cron toutes les 30 min) : sans effet tant que ce n'est pas l'heure ;
# le script de sauvegarde ne fait rien si le NAS ou les photos sont injoignables (machines eteintes).
MARK=/var/lib/backup-immich-zima.last-ok
MAX_DAYS="${MAX_DAYS:-28}"

if [ -f "$MARK" ]; then
    last=$(date -d "$(cat "$MARK")" +%s 2>/dev/null) || last=0
    age=$(( ( $(date +%s) - last ) / 86400 ))
    [ "$age" -lt "$MAX_DAYS" ] && exit 0
fi
exec /root/scripts/backup-immich-zima.sh
