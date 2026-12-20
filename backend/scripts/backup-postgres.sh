#!/usr/bin/env bash
# ============================================================
# Daily PostgreSQL Backup Script (Linux / VPS cron)
# Example crontab (daily at 02:00):
#   0 2 * * * /opt/apotek/backend/scripts/backup-postgres.sh >> /var/log/apotek-backup.log 2>&1
# ============================================================
set -euo pipefail

BACKUP_DIR="${BACKUP_DIR:-/var/backups/apotek}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
DATABASE_URL="${DATABASE_URL:?DATABASE_URL must be set}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
TARGET_FILE="${BACKUP_DIR}/apotek_${TIMESTAMP}.sql.gz"

mkdir -p "${BACKUP_DIR}"
pg_dump "${DATABASE_URL}" | gzip > "${TARGET_FILE}"
echo "[$(date -Iseconds)] Backup created: ${TARGET_FILE}"

find "${BACKUP_DIR}" -name "apotek_*.sql.gz" -type f -mtime +"${RETENTION_DAYS}" -delete
echo "[$(date -Iseconds)] Pruned backups older than ${RETENTION_DAYS} days"
