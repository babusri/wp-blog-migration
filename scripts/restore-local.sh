#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

compose_cmd() {
  WORDPRESS_TABLE_PREFIX="$TABLE_PREFIX" docker compose "$@"
}

clean_bind_mount() {
  local image="$1"
  local target_dir="$2"
  local keep_gitignore="${3:-0}"
  local cleanup_cmd="find /target -mindepth 1 -maxdepth 1 -exec rm -rf {} +"

  if [[ "$keep_gitignore" == "1" ]]; then
    cleanup_cmd="find /target -mindepth 1 -maxdepth 1 ! -name .gitignore -exec rm -rf {} +"
  fi

  docker run --rm -v "$target_dir:/target" --entrypoint sh "$image" -c "$cleanup_cmd"
}

extract_archive_with_docker() {
  local image="$1"
  local archive_path="$2"
  local target_dir="$3"

  docker run --rm \
    -v "$archive_path:/import/archive.tar.gz:ro" \
    -v "$target_dir:/target" \
    --entrypoint sh \
    "$image" \
    -c "tar -xzf /import/archive.tar.gz -C /target"
}

replace_wp_table_prefix() {
  local image="$1"
  local target_dir="$2"
  local prefix="$3"

  docker run --rm \
    -v "$target_dir:/target" \
    --entrypoint sh \
    "$image" \
    -c "sed -i \"s/^\\\$table_prefix = '.*';/\\\$table_prefix = '${prefix}';/\" /target/wp-config.php"
}

if [[ ! -f .env ]]; then
  echo "Missing .env. Copy .env.example to .env and adjust values first." >&2
  exit 1
fi

set -a
source .env
set +a

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 exports/<timestamp> [old-url] [new-url]" >&2
  exit 1
fi

EXPORT_DIR="${1%/}"
OLD_URL="${2:-https://blog.srinivasan.biz}"
NEW_URL="${3:-http://localhost:8080}"
TABLE_PREFIX="wp_"

if [[ ! -d "$EXPORT_DIR" ]]; then
  echo "Export directory '$EXPORT_DIR' does not exist." >&2
  exit 1
fi

if [[ ! -f "$EXPORT_DIR/wp-content.tar.gz" || ! -f "$EXPORT_DIR/db.sql" ]]; then
  echo "Export directory must contain wp-content.tar.gz and db.sql." >&2
  exit 1
fi

if [[ -f "$EXPORT_DIR/metadata.env" ]]; then
  METADATA_TABLE_PREFIX="$(sed -n 's/^TABLE_PREFIX=//p' "$EXPORT_DIR/metadata.env" | head -n 1)"
  if [[ -n "${METADATA_TABLE_PREFIX:-}" ]]; then
    TABLE_PREFIX="$METADATA_TABLE_PREFIX"
  fi
fi

mkdir -p state/wordpress state/db

compose_cmd up -d db wordpress

echo "Waiting for WordPress bootstrap..."
for _ in {1..60}; do
  if compose_cmd exec -T wordpress test -f /var/www/html/wp-config.php; then
    break
  fi
  sleep 2
done

compose_cmd down

clean_bind_mount "wordpress:php8.2-apache" "$ROOT_DIR/state/wordpress" 1
clean_bind_mount "mariadb:11.4" "$ROOT_DIR/state/db"

compose_cmd up -d db wordpress

echo "Waiting for containers to become ready..."
for _ in {1..60}; do
  if compose_cmd exec -T wordpress test -f /var/www/html/wp-config.php; then
    break
  fi
  sleep 2
done

extract_archive_with_docker "wordpress:php8.2-apache" "$ROOT_DIR/$EXPORT_DIR/wp-content.tar.gz" "$ROOT_DIR/state/wordpress"
docker compose exec -T db mariadb -u"${DB_USER}" -p"${DB_PASSWORD}" "${DB_NAME}" < "$EXPORT_DIR/db.sql"

WPCLI_FLAGS=(--allow-root --skip-plugins --skip-themes)

compose_cmd --profile tools run --rm wpcli core update-db "${WPCLI_FLAGS[@]}" >/dev/null
compose_cmd --profile tools run --rm wpcli search-replace "$OLD_URL" "$NEW_URL" --all-tables --precise --skip-columns=guid "${WPCLI_FLAGS[@]}" >/dev/null
compose_cmd --profile tools run --rm wpcli option update home "$NEW_URL" "${WPCLI_FLAGS[@]}" >/dev/null
compose_cmd --profile tools run --rm wpcli option update siteurl "$NEW_URL" "${WPCLI_FLAGS[@]}" >/dev/null
compose_cmd --profile tools run --rm wpcli rewrite flush --hard "${WPCLI_FLAGS[@]}" >/dev/null || true

echo "Local restore complete."
echo "Open $NEW_URL"
