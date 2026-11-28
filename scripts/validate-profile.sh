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
    "$PROFILE/airootfs/etc/systemd/system/antonio-live-account.service"
    "$PROFILE/airootfs/etc/systemd/zram-generator.conf"
    "$PROFILE/airootfs/etc/modules-load.d/antonioos.conf"
    "$PROFILE/airootfs/etc/hostname"
    "$PROFILE/airootfs/home/antonio/.bash_profile"
    "$PROFILE/airootfs/home/antonio/.config/mimeapps.list"
    "$PROFILE/airootfs/home/antonio/.local/share/impasto/profiles/00-antonioos.json"
    "$PROFILE/airootfs/usr/local/bin/antonioctl"
    "$PROFILE/airootfs/usr/share/backgrounds/antonioos/antonio-nebula.png"
    "$PROFILE/airootfs/usr/share/backgrounds/antonioos/zelda.jpg"
    "$PROFILE/airootfs/usr/share/antonioos/os-release"
    "$ROOT_DIR/vendor/impasto/LICENSE"
    "$ROOT_DIR/vendor/impasto/home/.local/bin/impasto"
    "$ROOT_DIR/vendor/impasto/home/.config/quickshell/shell.qml"
    "$ROOT_DIR/vendor/impasto/home/.config/hypr/hyprland.lua"
)
for file in "${required_files[@]}"; do
    [[ -s "$file" ]] || { echo "Missing or empty profile file: $file" >&2; exit 1; }
done

for package in linux archinstall hyprland quickshell awww firefox coolercontrol liquidctl lm_sensors qt6-wayland; do
    if ! grep -Fxq "$package" "$PACKAGES"; then
        echo "Required package is missing from packages.x86_64: $package" >&2
        exit 1
    fi
done

python3 -m json.tool "$PROFILE/airootfs/home/antonio/.local/share/impasto/profiles/00-antonioos.json" >/dev/null
python3 - "$PROFILE/airootfs/home/antonio/.local/share/impasto/profiles/00-antonioos.json" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as config_file:
    config = json.load(config_file)
settings = config["settings"]
assert config["name"] == "AntonioOS"
assert config["wallpaper"].endswith("/zelda.jpg")
assert settings["barStyle"] == "island" and settings["islandAttached"] is True
assert settings["motionScale"] == 70 and settings["animationPreset"] == "snappy"
assert settings["dockEdge"] == "bottom" and settings["dockAutohide"] is True
assert "stats" in settings["barRight"]
assert "org.coolercontrol.CoolerControl.desktop" in settings["dockPinned"]
PY
WANTS="$PROFILE/airootfs/etc/systemd/system/multi-user.target.wants"
for service in antonio-live-account bluetooth NetworkManager coolercontrold power-profiles-daemon; do
    [[ -L "$WANTS/$service.service" ]] || {
        echo "$service is not enabled in the live profile" >&2
        exit 1
    }
done

duplicates="$(grep -Ev '^[[:space:]]*(#|$)' "$PACKAGES" | sort | uniq -d || true)"
if [[ -n "$duplicates" ]]; then
    printf 'Duplicate package entries:\n%s\n' "$duplicates" >&2
    exit 1
fi

script_list="$(mktemp)"
trap 'rm -f -- "$script_list"' EXIT
find "$ROOT_DIR/scripts" "$PROFILE" -type f \( -name '*.sh' -o -name 'antonioctl' -o -name 'antonio-live-account-setup' -o -name '.bash_profile' \) -print0 > "$script_list"
while IFS= read -r -d '' file; do
    bash -n "$file"
done < "$script_list"
bash -n "$ROOT_DIR/vendor/impasto/setup"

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
