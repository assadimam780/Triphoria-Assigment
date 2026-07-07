#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${BACKUP_DIR:-$PROJECT_DIR/backups}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_FILE="$BACKUP_DIR/hoteldb_${TIMESTAMP}.sql"

POSTGRES_USER="${POSTGRES_USER:-hoteladmin}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-hotelpass}"
POSTGRES_DB="${POSTGRES_DB:-hoteldb}"
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"

mkdir -p "$BACKUP_DIR"

echo "Creating backup: $BACKUP_FILE"

export PGPASSWORD="$POSTGRES_PASSWORD"

pg_dump \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="$POSTGRES_DB" \
  --format=plain \
  --no-owner \
  --no-privileges \
  --file="$BACKUP_FILE"

unset PGPASSWORD

echo "Backup completed successfully."
echo "Backup file: $BACKUP_FILE"
