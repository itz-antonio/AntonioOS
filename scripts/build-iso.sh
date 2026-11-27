#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
RELENG_PROFILE="/usr/share/archiso/configs/releng"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
OUTPUT_DIR="${OUTPUT_DIR:-$ROOT_DIR/out}"

"$ROOT_DIR/scripts/validate-profile.sh"

if [[ ! -x "$(command -v mkarchiso 2>/dev/null || true)" || ! -d "$RELENG_PROFILE" ]]; then
    echo "AntonioOS ISO builds need Arch Linux with the 'archiso' package installed." >&2
    echo "From another Linux system, use the GitHub Actions workflow to build it." >&2
    exit 1
fi
if [[ "$(id -u)" -eq 0 && "${ANTONIOOS_ALLOW_ROOT_BUILD:-0}" != "1" ]]; then
    echo "Run mkarchiso as a regular user, not with sudo." >&2
    echo "ANTONIOOS_ALLOW_ROOT_BUILD is reserved for the isolated GitHub build container." >&2
    exit 1
fi

PROFILE_WORK="$(mktemp -d "$ROOT_DIR/.profile-build.XXXXXX")"
trap 'rm -rf -- "$PROFILE_WORK"' EXIT
mkdir -p "$WORK_DIR" "$OUTPUT_DIR"
cp -a "$RELENG_PROFILE/." "$PROFILE_WORK/"
cp -a "$ROOT_DIR/archiso/profile/." "$PROFILE_WORK/"

# Replace Arch branding in the inherited boot menus while keeping the Arch base.
menu_list="$(mktemp)"
find "$PROFILE_WORK/efiboot" "$PROFILE_WORK/syslinux" -type f \( -name '*.conf' -o -name '*.cfg' \) -print0 > "$menu_list"
while IFS= read -r -d '' file; do
    sed -i 's/Arch Linux/AntonioOS/g; s/archlinux/antonioos/g' "$file"
done < "$menu_list"
rm -f -- "$menu_list"

echo "Building AntonioOS from the Arch Linux releng profile..."
mkarchiso -v -w "$WORK_DIR" -o "$OUTPUT_DIR" "$PROFILE_WORK"
echo "ISO ready in: $OUTPUT_DIR"
