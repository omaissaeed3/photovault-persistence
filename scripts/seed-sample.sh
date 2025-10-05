#!/usr/bin/env bash
set -euo pipefail
DB_USER=$(cat secrets/db_user.txt)
docker exec -i photovault-db psql -U "${DB_USER}" -d photovault -c "INSERT INTO users (email) VALUES ('alice@photovault.local') ON CONFLICT DO NOTHING; SELECT * FROM users;"
