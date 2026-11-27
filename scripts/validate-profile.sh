#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
PROFILE="$ROOT_DIR/archiso/profile"
PACKAGES="$PROFILE/packages.x86_64"

required_files=(
    "$PROFILE/profiledef.sh"
    "$PROFILE/airootfs/etc/sysusers.d/antonio.conf"
    "$PROFILE/airootfs/etc/sudoers.d/antonio"
    "$PROFILE/airootfs/etc/systemd/system/getty@tty1.service.d/autologin.conf"
    "$PROFILE/airootfs/home/antonio/.bash_profile"
    "$PROFILE/airootfs/home/antonio/.config/niri/config.kdl"
    "$PROFILE/airootfs/usr/local/bin/antonioctl"
    "$PROFILE/airootfs/usr/share/backgrounds/antonioos/antonio-nebula.png"
    "$PROFILE/airootfs/usr/share/antonioos/os-release"
)
for file in "${required_files[@]}"; do
    [[ -s "$file" ]] || { echo "Missing or empty profile file: $file" >&2; exit 1; }
done

for package in linux archinstall niri dux-shell matugen firefox; do
    if ! grep -Fxq "$package" "$PACKAGES"; then
        echo "Required package is missing from packages.x86_64: $package" >&2
        exit 1
    fi
done

duplicates="$(grep -Ev '^[[:space:]]*(#|$)' "$PACKAGES" | sort | uniq -d || true)"
if [[ -n "$duplicates" ]]; then
    printf 'Duplicate package entries:\n%s\n' "$duplicates" >&2
    exit 1
fi

script_list="$(mktemp)"
trap 'rm -f -- "$script_list"' EXIT
find "$ROOT_DIR/scripts" "$PROFILE" -type f \( -name '*.sh' -o -name 'antonioctl' -o -name '.bash_profile' \) -print0 > "$script_list"
while IFS= read -r -d '' file; do
    bash -n "$file"
done < "$script_list"

source "$PROFILE/profiledef.sh"
[[ "$iso_name" == "antonioos" && "$install_dir" == "antonio" ]] || {
    echo "Unexpected ISO branding in profiledef.sh" >&2
    exit 1
}
[[ -L "$PROFILE/airootfs/etc/systemd/system/multi-user.target.wants/bluetooth.service" ]] || {
    echo "Bluetooth service is not enabled in the live profile" >&2
    exit 1
}

echo "AntonioOS profile checks passed (${#required_files[@]} required files, $(grep -Ev '^[[:space:]]*(#|$)' "$PACKAGES" | wc -l) package entries)."
