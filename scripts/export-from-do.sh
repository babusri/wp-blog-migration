#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

extract_wp_value() {
  local key="$1"
  local file="$2"
  sed -n "s/^define([[:space:]]*'${key}'[[:space:]]*,[[:space:]]*'\\([^']*\\)'.*/\\1/p" "$file" | head -n 1
}

extract_wp_prefix() {
  local file="$1"
  sed -n "s/^\\\$table_prefix[[:space:]]*=[[:space:]]*'\\([^']*\\)'.*/\\1/p" "$file" | head -n 1
}

REMOTE_HOST="${REMOTE_HOST:-do-aditara-root}"
REMOTE_WP_PATH="${REMOTE_WP_PATH:-/var/www}"
STAMP="$(date +%Y%m%d-%H%M%S)"
EXPORT_DIR="$ROOT_DIR/exports/$STAMP"

mkdir -p "$EXPORT_DIR"

echo "Creating export in $EXPORT_DIR from $REMOTE_HOST:$REMOTE_WP_PATH"

ssh "$REMOTE_HOST" "test -f '$REMOTE_WP_PATH/wp-config.php'"

scp "$REMOTE_HOST:$REMOTE_WP_PATH/wp-config.php" "$EXPORT_DIR/wp-config.php"

REMOTE_WP_CONTENT_PATH="$(ssh "$REMOTE_HOST" "readlink -f '$REMOTE_WP_PATH/wp-content'")"
TABLE_PREFIX="$(extract_wp_prefix "$EXPORT_DIR/wp-config.php")"
WP_VERSION="$(ssh "$REMOTE_HOST" "sed -n \"s/^\\\$wp_version = '\\([^']*\\)';/\\1/p\" '$REMOTE_WP_PATH/wp-includes/version.php' | head -n 1")"

DB_NAME="$(extract_wp_value "DB_NAME" "$EXPORT_DIR/wp-config.php")"
DB_USER="$(extract_wp_value "DB_USER" "$EXPORT_DIR/wp-config.php")"
DB_PASSWORD="$(extract_wp_value "DB_PASSWORD" "$EXPORT_DIR/wp-config.php")"
DB_HOST_RAW="$(extract_wp_value "DB_HOST" "$EXPORT_DIR/wp-config.php")"
DB_HOST="${DB_HOST_RAW%%:*}"
DB_PORT="${DB_HOST_RAW#*:}"

if [[ "$DB_HOST_RAW" == "$DB_HOST" ]]; then
  DB_PORT=3306
fi

echo "Detected database '$DB_NAME' on $DB_HOST:$DB_PORT"
echo "Detected wp-content at $REMOTE_WP_CONTENT_PATH"
echo "Detected table prefix '$TABLE_PREFIX' and WordPress $WP_VERSION"

ssh "$REMOTE_HOST" "tar -C '$REMOTE_WP_CONTENT_PATH/..' -czf - '$(basename "$REMOTE_WP_CONTENT_PATH")'" > "$EXPORT_DIR/wp-content.tar.gz"
ssh "$REMOTE_HOST" "mysqldump --single-transaction --default-character-set=utf8mb4 -h '$DB_HOST' -P '$DB_PORT' -u '$DB_USER' -p'$DB_PASSWORD' '$DB_NAME'" > "$EXPORT_DIR/db.sql"

cat > "$EXPORT_DIR/metadata.env" <<EOF
REMOTE_HOST=$REMOTE_HOST
REMOTE_WP_PATH=$REMOTE_WP_PATH
REMOTE_WP_CONTENT_PATH=$REMOTE_WP_CONTENT_PATH
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_HOST=$DB_HOST
DB_PORT=$DB_PORT
TABLE_PREFIX=$TABLE_PREFIX
WP_VERSION=$WP_VERSION
EXPORTED_AT=$STAMP
EOF

echo "Export complete:"
echo "  wp-content archive: $EXPORT_DIR/wp-content.tar.gz"
echo "  database dump:      $EXPORT_DIR/db.sql"
echo "  metadata:           $EXPORT_DIR/metadata.env"
