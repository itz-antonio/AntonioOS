#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
RELENG_PROFILE="/usr/share/archiso/configs/releng"
WORK_DIR="${WORK_DIR:-$ROOT_DIR/work}"
OUTPUT_DIR="${OUTPUT_DIR:-$ROOT_DIR/out}"
IMPASTO_SOURCE="$ROOT_DIR/vendor/impasto"

if [[ ! -f "$IMPASTO_SOURCE/LICENSE" || ! -f "$IMPASTO_SOURCE/home/.config/quickshell/shell.qml" ]]; then
    echo "Impasto is a Git submodule and its source is not checked out." >&2
    echo "Run: git submodule update --init vendor/impasto" >&2
    exit 1
fi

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

# Install Impasto's own Hyprland + Quickshell shell, user assets and bundled
# example profiles into the live account. The AntonioOS profile sorts first,
# so it is the first-run profile while retaining the user's existing wallpaper.
LIVE_HOME="$PROFILE_WORK/airootfs/home/antonio"
mkdir -p "$LIVE_HOME/.config" "$LIVE_HOME/.local/bin" "$LIVE_HOME/.local/share"
cp -a "$IMPASTO_SOURCE/home/.config/hypr" "$LIVE_HOME/.config/"
cp -a "$IMPASTO_SOURCE/home/.config/quickshell" "$LIVE_HOME/.config/"
cp -a "$IMPASTO_SOURCE/home/.local/bin/." "$LIVE_HOME/.local/bin/"
cp -a "$IMPASTO_SOURCE/home/.local/share/." "$LIVE_HOME/.local/share/"

# Let the island and desktop settle before indexing installed apps. The dock
# fills in its icons shortly afterward, and LauncherPanel refreshes immediately
# when opened if the user asks for apps first.
python3 - "$LIVE_HOME/.config/quickshell/services/LauncherService.qml" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
before = '''readonly property Process applicationsProcess: Process {
        command: [Quickshell.shellPath("scripts/applications.py")]
        running: true'''
after = '''readonly property Timer appIndexWarmup: Timer {
        interval: 1200
        running: true
        repeat: false
        onTriggered: root.applicationsProcess.running = true
    }

    readonly property Process applicationsProcess: Process {
        command: [Quickshell.shellPath("scripts/applications.py")]
        running: false'''
if before not in text:
    raise SystemExit("Could not defer the Impasto app index safely")
path.write_text(text.replace(before, after, 1), encoding="utf-8")
PY

install -Dm644 "$IMPASTO_SOURCE/LICENSE" "$PROFILE_WORK/airootfs/usr/share/licenses/impasto/LICENSE"
install -Dm644 "$IMPASTO_SOURCE/README.md" "$PROFILE_WORK/airootfs/usr/share/doc/impasto/README.md"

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
