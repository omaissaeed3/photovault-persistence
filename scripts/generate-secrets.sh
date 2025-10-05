#!/usr/bin/env bash
set -euo pipefail

mkdir -p secrets

# Generate secure random passwords (base64)
openssl rand -base64 32 > secrets/db_password.txt
openssl rand -base64 32 > secrets/minio_password.txt
openssl rand -base64 32 > secrets/backup_key.txt

# Create usernames
echo "admin" > secrets/db_user.txt
echo "minioadmin" > secrets/minio_user.txt

# Permissions (best effort on non-UNIX systems)
chmod 600 secrets/* || true

echo "Secrets generated successfully!"
