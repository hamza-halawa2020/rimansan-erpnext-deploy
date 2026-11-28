
#!/usr/bin/env bash

set -Eeuo pipefail

SITE_NAME="${SITE_NAME:-erp.rimansan.com}"
BENCH_DIR="/home/frappe/frappe-bench"
BACKUP_DIR="${BACKUP_DIR:-/home/frappe/backups}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"

SITE_BACKUP_DIR="${BENCH_DIR}/sites/${SITE_NAME}/private/backups"
DESTINATION_DIR="${BACKUP_DIR}/${SITE_NAME}"

cd "$BENCH_DIR"

if [[ ! -f "sites/${SITE_NAME}/site_config.json" ]]; then
    echo "ERROR: Site does not exist: ${SITE_NAME}"
    exit 1
fi

if ! [[ "$RETENTION_DAYS" =~ ^[0-9]+$ ]] || (( RETENTION_DAYS < 1 )); then
    echo "ERROR: RETENTION_DAYS must be a positive integer."
    exit 1
fi

mkdir -p "$DESTINATION_DIR"

echo "Starting ERPNext backup for ${SITE_NAME}..."

bench --site "$SITE_NAME" backup --with-files

LATEST_DB_BACKUP="$(
    find "$SITE_BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        -name '*-database.sql.gz' \
        -printf '%T@ %p\n' |
        sort -nr |
        head -n 1 |
        cut -d' ' -f2-
)"

if [[ -z "$LATEST_DB_BACKUP" ]]; then
    echo "ERROR: Database backup not found."
    exit 1
fi

BACKUP_FILE_NAME="$(basename "$LATEST_DB_BACKUP")"
BACKUP_PREFIX="${BACKUP_FILE_NAME%-database.sql.gz}"

TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
FINAL_BACKUP_DIR="${DESTINATION_DIR}/${TIMESTAMP}"

mkdir -p "$FINAL_BACKUP_DIR"

shopt -s nullglob
BACKUP_FILES=("${SITE_BACKUP_DIR}/${BACKUP_PREFIX}"*)

if [[ ${#BACKUP_FILES[@]} -eq 0 ]]; then
    echo "ERROR: Backup files not found."
    exit 1
fi

cp -a "${BACKUP_FILES[@]}" "$FINAL_BACKUP_DIR/"

if [[ ! -s "${FINAL_BACKUP_DIR}/${BACKUP_FILE_NAME}" ]]; then
    echo "ERROR: Database backup verification failed."
    exit 1
fi

echo "Backup files copied successfully."

find "$DESTINATION_DIR" \
    -mindepth 1 \
    -maxdepth 1 \
    -type d \
    -mtime "+${RETENTION_DAYS}" \
    -exec rm -rf -- {} +

echo "Backup completed: ${FINAL_BACKUP_DIR}"
