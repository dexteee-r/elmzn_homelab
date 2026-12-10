#!/bin/bash
# Sauvegarde Immich vers le NAS (disque dedie) via NFS - depot Restic independant.
# Ne fait rien (sortie 0) si le NAS ou les photos ne sont pas joignables.
set -uo pipefail

MNT=/mnt/zima-backups
NAS_IP="${NAS_IP:-<IP_ZIMAOS>}"   # adresse du NAS : a renseigner
export RESTIC_REPOSITORY="$MNT/immich/restic-immich"
export RESTIC_PASSWORD_FILE=/root/.restic-zima-pass

LIMIT_KIB="${LIMIT_KIB:-20000}"   # limite d'envoi vers le NAS (Kio/s) pour menager le NAS
PHOTOS_PATH=/mnt/photos
CONFIGS_PATH=/srv/intranet
LOG_FILE=/var/log/backup-immich-zima.log

ts()  { date "+%Y-%m-%d %H:%M:%S"; }
log() { echo "[$(ts)] $1" | tee -a "$LOG_FILE"; }

exec 9>/var/lock/backup-immich-zima.lock
flock -n 9 || { log "Deja en cours, abandon"; exit 0; }

log "=== Demarrage sauvegarde Immich vers NAS ==="

if ! ping -c1 -W3 "$NAS_IP" >/dev/null 2>&1; then
    log "NAS injoignable, rien a faire"; exit 0
fi
if ! mountpoint -q "$PHOTOS_PATH" || [ -z "$(ls -A "$PHOTOS_PATH" 2>/dev/null)" ]; then
    log "Photos non montees, rien a faire"; exit 0
fi

MOUNTED_BY_US=0
if ! mountpoint -q "$MNT"; then
    if timeout 60 mount "$MNT"; then MOUNTED_BY_US=1; else log "Montage NAS impossible, rien a faire"; exit 0; fi
fi
cleanup() { [ "$MOUNTED_BY_US" = 1 ] && umount "$MNT" 2>/dev/null; return 0; }
trap cleanup EXIT

if ! restic cat config >/dev/null 2>&1; then
    log "Depot non initialise, initialisation"
    restic init || { log "ERREUR: init impossible"; exit 1; }
fi

restic unlock >>"$LOG_FILE" 2>&1 || true   # retire seulement les verrous perimes

ERRORS=0

log "Dump PostgreSQL immich"
docker exec immich_postgres pg_dump -U postgres immich \
  | restic backup --limit-upload "$LIMIT_KIB" --stdin --stdin-filename immich-postgres.sql --tag database --tag postgres \
  >>"$LOG_FILE" 2>&1 || { log "ERREUR: dump PostgreSQL"; ERRORS=$((ERRORS+1)); }

log "Configuration ($CONFIGS_PATH)"
restic backup --limit-upload "$LIMIT_KIB" "$CONFIGS_PATH" --tag configs --exclude="*.log" --exclude="*/data/*" --exclude="*/cache/*" \
  >>"$LOG_FILE" 2>&1 || { log "ERREUR: configuration"; ERRORS=$((ERRORS+1)); }

log "Medias ($PHOTOS_PATH)"
restic backup --limit-upload "$LIMIT_KIB" "$PHOTOS_PATH" --tag photos --tag immich --exclude="*.tmp" --exclude="*/thumbs/*" \
  >>"$LOG_FILE" 2>&1 || { log "ERREUR: medias"; ERRORS=$((ERRORS+1)); }

log "Nettoyage des anciens snapshots"
restic forget --keep-daily 7 --keep-weekly 4 --keep-monthly 3 --prune \
  >>"$LOG_FILE" 2>&1 || { log "ERREUR: nettoyage"; ERRORS=$((ERRORS+1)); }

if [ "$ERRORS" -eq 0 ]; then
    date +%F > /var/lib/backup-immich-zima.last-ok   # date de la derniere sauvegarde reussie
    log "=== OK: sauvegarde terminee ==="
else
    log "=== TERMINE avec $ERRORS erreur(s) ==="
    exit 1
fi
