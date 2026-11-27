#!/usr/bin/env bash
set -euo pipefail
ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
rm -rf -- "$ROOT_DIR/out" "$ROOT_DIR/work"
find "$ROOT_DIR" -maxdepth 1 -type d -name '.profile-build.*' -exec rm -rf -- {} +
echo "Removed AntonioOS ISO build files."
