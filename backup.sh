#!/bin/bash

set -Eeuo pipefail

export PATH=/usr/local/bin:/usr/bin:/bin
umask 077

# Project directory
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Load database settings from .env without exposing secrets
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

# Backup settings
CONTAINER_NAME="clientorahq-db"
BACKUP_DIR="$PROJECT_DIR/backups"
LOG_DIR="$BACKUP_DIR/logs"
LOG_FILE="$LOG_DIR/backup.log"

mkdir -p "$BACKUP_DIR" "$LOG_DIR"

TIMESTAMP="$(date +"%Y-%m-%d_%H-%M-%S")"
BACKUP_FILE="$BACKUP_DIR/${DB_NAME}_${TIMESTAMP}.sql.gz"

echo "[$(date)] Starting database backup..." >> "$LOG_FILE"

# Check PostgreSQL
if ! docker exec "$CONTAINER_NAME" pg_isready -U "$DB_USER" -d "$DB_NAME" >/dev/null 2>&1; then
    echo "[$(date)] ERROR: Database is not available." >> "$LOG_FILE"
    exit 1
fi

# Create compressed backup
if docker exec "$CONTAINER_NAME" pg_dump -U "$DB_USER" -d "$DB_NAME" | gzip -c > "$BACKUP_FILE"; then
    if gzip -t "$BACKUP_FILE"; then
        echo "[$(date)] SUCCESS: Backup created: $BACKUP_FILE" >> "$LOG_FILE"
    else
        rm -f "$BACKUP_FILE"
        echo "[$(date)] ERROR: Backup validation failed." >> "$LOG_FILE"
        exit 1
    fi
else
    rm -f "$BACKUP_FILE"
    echo "[$(date)] ERROR: Backup failed." >> "$LOG_FILE"
    exit 1
fi

echo "[$(date)] Backup completed successfully." >> "$LOG_FILE"

# Upload validated backup to Google Drive
REMOTE_BACKUP_DIR="gdrive:ClientoraHQ-Backups"

echo "[$(date)] Starting Google Drive upload..." >> "$LOG_FILE"

if rclone copyto "$BACKUP_FILE" "$REMOTE_BACKUP_DIR/$(basename "$BACKUP_FILE")"; then
    echo "[$(date)] SUCCESS: Backup uploaded to Google Drive." >> "$LOG_FILE"
else
    echo "[$(date)] ERROR: Google Drive upload failed. Local backup retained." >> "$LOG_FILE"
    exit 1
fi

# Delete backups older than 7 days
echo "[$(date)] Checking old backups..." >> "$LOG_FILE"

find "$BACKUP_DIR" -maxdepth 1 \
    -type f -name "${DB_NAME}_*.sql.gz" \
    -mmin +10080 -print -delete >> "$LOG_FILE" 2>&1

echo "[$(date)] Backup retention completed." >> "$LOG_FILE"
