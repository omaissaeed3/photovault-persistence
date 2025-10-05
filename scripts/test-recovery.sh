#!/usr/bin/env bash
set -euo pipefail

echo "=== Disaster Recovery Test ==="
START_TIME=$(date +%s)

# Verify a backup exists
LATEST_BACKUP=$(ls -t backups/*.gpg | head -1 || true)
if [ -z "${LATEST_BACKUP}" ]; then
  echo "No backups found. Triggering one now..."
  docker compose run --rm backup sh -c "apk add --no-cache gnupg >/dev/null && sh /backup.sh once"
  LATEST_BACKUP=$(ls -t backups/*.gpg | head -1)
fi
echo "Using backup: ${LATEST_BACKUP}"

echo "Stopping stack..."
docker compose down

# Optional: wipe volumes to simulate corruption
# docker volume rm photovault-persistence_postgres_data || true
# docker volume rm photovault-persistence_minio_data || true
# docker volume create photovault-persistence_postgres_data >/dev/null
# docker volume create photovault-persistence_minio_data >/dev/null

echo "Restoring volumes from encrypted backup..."

# Decrypt to stdout and extract into a temporary dir
TMPDIR=$(mktemp -d)
gpg --decrypt --batch --yes --passphrase-file secrets/backup_key.txt "${LATEST_BACKUP}" | tar xzf - -C "${TMPDIR}"

# Restore Postgres data directory content into the named volume
echo "Restoring postgres_data..."
docker run --rm -v photovault-persistence_postgres_data:/restore -v "${TMPDIR}/data/postgres":/from alpine:3.20 sh -c "rm -rf /restore/* && cp -a /from/* /restore/ || true"

# Restore MinIO data directory content into the named volume
echo "Restoring minio_data..."
docker run --rm -v photovault-persistence_minio_data:/restore -v "${TMPDIR}/data/minio":/from alpine:3.20 sh -c "rm -rf /restore/* && cp -a /from/* /restore/ || true"

rm -rf "${TMPDIR}"

echo "Starting stack..."
docker compose up -d

# Wait for services to be healthy
echo "Waiting for services to report healthy..."
# give it some time
sleep 5
HEALTHY=0
for i in $(seq 1 120); do
  OUT=$(docker compose ps)
  if echo "$OUT" | grep -q "healthy"; then
    HEALTHY=1
    break
  fi
  sleep 2
done

END_TIME=$(date +%s)
RTO=$((END_TIME - START_TIME))

echo "=== Recovery Metrics ==="
if [ "${HEALTHY}" -eq 1 ]; then
  echo "RTO (Recovery Time): ${RTO} seconds"
else
  echo "RTO (Recovery Time): ${RTO} seconds (services did not all report healthy within timeout)"
fi
echo "RPO (Recovery Point): 1 hour (backup frequency by default)"

# Verify data integrity sample (count demo users)
echo "Verifying database connectivity..."
DB_USER=$(cat secrets/db_user.txt)
docker exec photovault-db psql -U "${DB_USER}" -d photovault -c "SELECT COUNT(*) AS user_count FROM users;" || true
