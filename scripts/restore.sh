#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${BACKUP_DIR:-$PROJECT_DIR/backups}"

POSTGRES_USER="${POSTGRES_USER:-hoteladmin}"
POSTGRES_PASSWORD="${POSTGRES_PASSWORD:-hotelpass}"
POSTGRES_DB="${POSTGRES_DB:-hoteldb}"
POSTGRES_HOST="${POSTGRES_HOST:-localhost}"
POSTGRES_PORT="${POSTGRES_PORT:-5432}"
RESTORE_DB="${RESTORE_DB:-hoteldb_restored}"

BACKUP_FILE="${1:-}"

if [[ -z "$BACKUP_FILE" ]]; then
  BACKUP_FILE="$(ls -1t "$BACKUP_DIR"/hoteldb_*.sql 2>/dev/null | head -n 1 || true)"
fi

if [[ -z "$BACKUP_FILE" || ! -f "$BACKUP_FILE" ]]; then
  echo "Usage: $0 [backup_file.sql]"
  echo "No backup file found in $BACKUP_DIR"
  exit 1
fi

echo "Restoring from backup: $BACKUP_FILE"
echo "Target database: $RESTORE_DB"

export PGPASSWORD="$POSTGRES_PASSWORD"

psql \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="postgres" \
  --command="DROP DATABASE IF EXISTS \"$RESTORE_DB\";"

psql \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="postgres" \
  --command="CREATE DATABASE \"$RESTORE_DB\";"

psql \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="$RESTORE_DB" \
  --file="$BACKUP_FILE"

echo "Restore completed successfully into database: $RESTORE_DB"

echo "Verification counts:"
psql \
  --host="$POSTGRES_HOST" \
  --port="$POSTGRES_PORT" \
  --username="$POSTGRES_USER" \
  --dbname="$RESTORE_DB" \
  --command="SELECT 'hotel_bookings' AS table_name, COUNT(*) AS row_count FROM hotel_bookings
             UNION ALL
             SELECT 'booking_events', COUNT(*) FROM booking_events;"

unset PGPASSWORD
