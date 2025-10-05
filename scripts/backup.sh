#!/bin/sh
set -e

BACKUP_DIR=/backups
KEY_FILE="${BACKUP_ENCRYPTION_KEY_FILE:-/run/secrets/backup_key}"

run_backup() {
  TS=$(date +%Y%m%d-%H%M%S)
  ARCHIVE="${BACKUP_DIR}/backup-${TS}.tar.gz"
  echo "[backup] Starting backup at ${TS}"
  # Create compressed archive of mounted data
  tar czf "${ARCHIVE}" /data/

  # Encrypt with GPG AES256 (symmetric)
  gpg --batch --yes \
      --passphrase-file "${KEY_FILE}" \
      --cipher-algo AES256 \
      --symmetric "${ARCHIVE}"

  # Remove unencrypted tar
  rm -f "${ARCHIVE}"

  # Retention: keep last 7 days
  find "${BACKUP_DIR}" -name "*.gpg" -mtime +7 -delete || true
  echo "[backup] Completed backup: ${ARCHIVE}.gpg"
}

MODE="${1:-loop}"
if [ "${MODE}" = "once" ]; then
  run_backup
  exit 0
fi

# default loop: hourly
while true; do
  run_backup
  sleep 3600
done
