#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f .env ]]; then
  echo "Missing .env. Copy .env.example to .env and adjust passwords first." >&2
  exit 1
fi

set -a
source .env
set +a

mkdir -p state/wordpress state/db exports

docker compose up -d db wordpress

echo "Waiting for WordPress files to be initialized..."
for _ in {1..30}; do
  if [[ -f state/wordpress/wp-config.php ]]; then
    break
  fi
  sleep 2
done

if [[ ! -f state/wordpress/wp-config.php ]]; then
  echo "WordPress container did not initialize wp-config.php in time." >&2
  exit 1
fi

echo "Local stack is ready at ${WP_HOME:-http://localhost:8080}"
