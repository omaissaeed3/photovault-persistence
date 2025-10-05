# PhotoVault Persistence Architecture

This repo implements a production‑style persistence layer for a containerized photo app:

- **MinIO (S3‑compatible)** with versioning + lifecycle policy
- **PostgreSQL 16** with Docker volumes and init script
- **Automated encrypted backups** (hourly) with **RTO/RPO** measurement
- **Secrets management** via Docker secrets (no plaintext creds in git)

> ⚠️ Never commit anything in `secrets/`. The `.gitignore` already excludes it.

---

## Prerequisites (Free Tools)

- Docker Desktop
- Git
- VS Code (optional)
- GPG (host) if you want to inspect encrypted backups locally

---

## Quick Start

```bash
git clone <your-fork-url> photovault-persistence
cd photovault-persistence

# Generate secrets (creates strong passwords & sets permissions)
bash scripts/generate-secrets.sh

# Launch the stack
docker compose up -d

# Verify health
docker compose ps
```

- MinIO console: http://localhost:9001 (login is from secrets).
- S3 API: http://localhost:9000
- PostgreSQL: localhost:5432 (db: `photovault`)

---

## Services & Volumes

- `minio`: object storage with versioning on bucket `photos`
- `minio-mc`: one‑shot init job that creates buckets, enables versioning, and imports lifecycle
- `postgres`: Postgres 16 with checksums enabled and `pg_stat_statements`
- `backup`: hourly backup job that tars volumes and **encrypts** with GPG AES‑256

Named volumes:
- `minio_data`
- `postgres_data`

Backups appear in `./backups` as `backup-YYYYMMDD-HHMMSS.tar.gz.gpg`

---

## Backup & Restore

Manual backup trigger:
```bash
docker compose run --rm backup sh -c "apk add --no-cache gnupg >/dev/null && sh /backup.sh once"
```

Run automated loop (default when the service is up):
```bash
docker compose up -d backup
```

Disaster recovery test with RTO/RPO measurement:
```bash
bash scripts/test-recovery.sh
```

> **RPO** is determined by backup frequency (default hourly).  
> **RTO** is measured as the elapsed time from outage to healthy services.

---

## Security Notes

- Credentials are mounted from **Docker secrets** created from files in `secrets/`
- Backups are **AES‑256** encrypted via GPG symmetric mode. The passphrase is a secret.
- Ensure `secrets/*` is **never** committed (see `.gitignore`).
- On Linux/WSL, the scripts set `chmod 600` for secret files.

---

## Video Checklist (5–7 min)

1. **Stack Deployment** – `docker compose up -d`, show health checks
2. **Data Persistence** – upload a file to MinIO, insert rows in Postgres, restart stack, verify data remains
3. **Backup & Recovery** – run manual backup; show `.gpg`; run `test-recovery.sh`, show RTO output
4. **Security Measures** – show secrets mounted, backups encrypted, MinIO versioning + lifecycle
5. **Lessons Learned** – volumes vs object storage, encryption rationale, measuring RTO/RPO

---

## Resources

- Docker Volumes: https://docs.docker.com/storage/volumes/
- MinIO in Containers: https://min.io/docs/minio/container/
- Postgres Image: https://hub.docker.com/_/postgres
- Compose Reference: https://docs.docker.com/compose/
