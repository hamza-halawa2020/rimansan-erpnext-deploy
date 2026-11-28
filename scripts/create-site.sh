
#!/usr/bin/env bash

set -Eeuo pipefail

SITE_NAME="${SITE_NAME:-erp.rimansan.com}"
BENCH_DIR="/home/frappe/frappe-bench"
SITE_DIR="${BENCH_DIR}/sites/${SITE_NAME}"

DB_ROOT_PASSWORD=""
ADMIN_PASSWORD=""

cleanup() {
    unset DB_ROOT_PASSWORD ADMIN_PASSWORD
}

trap cleanup EXIT

echo "===================================="
echo "       ERPNext Site Creation"
echo "===================================="
echo "Site: ${SITE_NAME}"
echo

cd "$BENCH_DIR"

# Prevent accidental recreation
if [[ -f "${SITE_DIR}/site_config.json" ]]; then
    echo "Site already exists. Nothing to do."
    exit 0
fi

# Verify ERPNext installation
if [[ ! -d "${BENCH_DIR}/apps/erpnext" ]]; then
    echo "ERROR: ERPNext app is not available."
    exit 1
fi

# Require interactive terminal
if [[ ! -t 0 ]]; then
    echo "ERROR: Run this script with an interactive terminal."
    exit 1
fi

read -rsp "Enter MariaDB root password: " DB_ROOT_PASSWORD
echo

read -rsp "Enter ERPNext Administrator password: " ADMIN_PASSWORD
echo

if [[ -z "$DB_ROOT_PASSWORD" || -z "$ADMIN_PASSWORD" ]]; then
    echo "ERROR: Passwords cannot be empty."
    exit 1
fi

echo
echo "Creating ERPNext site..."

bench new-site "$SITE_NAME" \
    --db-host db \
    --db-port 3306 \
    --db-root-username root \
    --db-root-password "$DB_ROOT_PASSWORD" \
    --admin-password "$ADMIN_PASSWORD" \
    --mariadb-user-host-login-scope='%' \
    --install-app erpnext

echo
echo "===================================="
echo "Site created successfully!"
echo "Site: ${SITE_NAME}"
echo "===================================="
