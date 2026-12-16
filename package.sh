#!/usr/bin/env bash
set -euo pipefail

# Packages the entire Arangam project into arangam.zip, excluding build artifacts and secrets.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"
PROJECT_NAME="$(basename "$SCRIPT_DIR")"
OUT_ZIP="${1:-$SCRIPT_DIR/arangam.zip}"

rm -f "$OUT_ZIP"

cd "$PARENT_DIR"
zip -r "$OUT_ZIP" "$PROJECT_NAME" \
  -x "${PROJECT_NAME}/arangam.zip" \
  -x "${PROJECT_NAME}/**/.env" \
  -x "${PROJECT_NAME}/**/node_modules/*" \
  -x "${PROJECT_NAME}/app/build/*" \
  -x "${PROJECT_NAME}/app/.dart_tool/*" \
  -x "${PROJECT_NAME}/**/.DS_Store"

echo "Packaged Arangam into: $OUT_ZIP"
