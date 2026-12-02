#!/bin/bash

set -Eeuo pipefail

export PATH=/usr/local/bin:/usr/bin:/bin
umask 077

# Project directory
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load database settings from .env
ENV_FILE="$PROJECT_DIR/.env"

if [[ ! -f "$ENV_FILE" ]]; then
    echo "ERROR: .env file not found." >&2
    exit 1
fi

DB_NAME="$(sed -n 's/^POSTGRES_DB=//p' "$ENV_FILE" | head -n1 | tr -d '\r')"
DB_USER="$(sed -n 's/^POSTGRES_USER=//p' "$ENV_FILE" | head -n1 | tr -d '\r')"

if [[ -z "$DB_NAME" || -z "$DB_USER" ]]; then
    echo "ERROR: Database settings missing from .env." >&2
    exit 1
fi

# Restore settings
CONTAINER_NAME="clientorahq-db"
TEST_DB="${DB_NAME}_restore_test"

LOG_DIR="$PROJECT_DIR/backups/logs"
LOG_FILE="$LOG_DIR/restore.log"

BACKUP_FILE="${1:-}"

mkdir -p "$LOG_DIR"

if [[ -z "$BACKUP_FILE" || ! -f "$BACKUP_FILE" ]]; then
    echo "Usage: ./restore.sh backups/backup-file.sql.gz"
    exit 1
fi

# Validate archive before touching the test database
if ! gzip -t "$BACKUP_FILE"; then
    echo "ERROR: Backup archive is invalid." >&2
    exit 1
fi

if [[ "$TEST_DB" == "$DB_NAME" ]]; then
    echo "ERROR: Refusing to restore into the original database." >&2
    exit 1
fi

echo "[$(date)] Starting restore test..." >> "$LOG_FILE"

# Check database container
docker exec "$CONTAINER_NAME" pg_isready -U "$DB_USER" -d "$DB_NAME"

# Recreate only the dedicated test database
docker exec "$CONTAINER_NAME" dropdb \
    -U "$DB_USER" --if-exists "$TEST_DB"

docker exec "$CONTAINER_NAME" createdb \
    -U "$DB_USER" "$TEST_DB"

# Restore backup into the test database only
if gunzip -c "$BACKUP_FILE" | docker exec -i "$CONTAINER_NAME" \
    psql -v ON_ERROR_STOP=1 -U "$DB_USER" -d "$TEST_DB"; then

    echo "[$(date)] SUCCESS: Restore completed in $TEST_DB" >> "$LOG_FILE"
    echo "Restore successful!"

else
    echo "[$(date)] ERROR: Restore failed." >> "$LOG_FILE"
    exit 1
fi
