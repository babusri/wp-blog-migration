#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TARGET_DIR="${1:-$HOME/docker/blog.srinivasan.biz}"
DRY_RUN="${DRY_RUN:-0}"

if ! command -v rsync >/dev/null 2>&1; then
  echo "rsync is required but not installed." >&2
  exit 1
fi

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "Target directory does not exist: $TARGET_DIR" >&2
  exit 1
fi

RSYNC_ARGS=(
  -av
  --delete
  --exclude=.git/
  --exclude=.env
  --exclude=.env.local
  --exclude=.env.hetzner
  --exclude='*~'
  --exclude=exports/
  --exclude=state/
)

if [[ "$DRY_RUN" == "1" ]]; then
  RSYNC_ARGS+=(--dry-run)
fi

echo "Syncing tracked deployment files from:"
echo "  $ROOT_DIR/"
echo "to:"
echo "  $TARGET_DIR/"

rsync "${RSYNC_ARGS[@]}" "$ROOT_DIR/" "$TARGET_DIR/"

echo "Sync complete."
if [[ "$DRY_RUN" == "1" ]]; then
  echo "Dry run only. No files were changed."
fi
