#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

TARGET_ENV="${1:-.env.hetzner}"

if [[ -f "$TARGET_ENV" ]]; then
  echo "$TARGET_ENV already exists. Leaving it unchanged."
  exit 0
fi

cp .env.hetzner.example "$TARGET_ENV"
echo "Created $TARGET_ENV from .env.hetzner.example"
echo "Update passwords before using it on Hetzner."

