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
mkdir -p "$LIVE_HOME/.local/share/wallpapers"
install -m 0644 \
    "$PROFILE_WORK/airootfs/usr/share/backgrounds/antonioos/zelda.jpg" \
    "$LIVE_HOME/.local/share/wallpapers/zelda.jpg"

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
        interval: 300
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

# Keep the live desktop reliable even when one broken .desktop file or a
# locale-specific nmcli response would otherwise break the whole feature.
# These are AntonioOS patches to the installed copy; the upstream Impasto
# submodule remains untouched.
python3 - \
    "$LIVE_HOME/.config/quickshell/scripts/applications.py" \
    "$LIVE_HOME/.config/quickshell/scripts/network.py" \
    "$LIVE_HOME/.config/quickshell/services/NetworkService.qml" \
    "$LIVE_HOME/.config/hypr/modules/programs.lua" \
    "$LIVE_HOME/.config/quickshell/shell.qml" <<'PY'
from pathlib import Path
import sys

apps, network, service, programs, shell = map(Path, sys.argv[1:])

text = apps.read_text(encoding="utf-8")
text = text.replace(
    'except (configparser.Error, KeyError, UnicodeDecodeError, OSError):',
    'except (configparser.Error, KeyError, UnicodeDecodeError, OSError, ValueError):',
    1,
)
before = '''    if section.get("Type") != "Application":
        return None
    if section.getboolean("NoDisplay", fallback=False):
        return None
    if section.getboolean("Hidden", fallback=False):
        return None'''
after = '''    # Ignore one malformed desktop file instead of losing every app.
    try:
        if section.get("Type") != "Application":
            return None
        if section.getboolean("NoDisplay", fallback=False):
            return None
        if section.getboolean("Hidden", fallback=False):
            return None
    except ValueError:
        return None'''
if before not in text:
    raise SystemExit("Could not patch the Impasto app index safely")
apps.write_text(text.replace(before, after, 1), encoding="utf-8")

text = network.read_text(encoding="utf-8")
text = text.replace("import json\n", "import json\nimport os\n", 1)
text = text.replace("def nmcli(*arguments, timeout=25):", "def nmcli(*arguments, timeout=12):", 1)
before = '''            ["nmcli", *arguments], capture_output=True, text=True, timeout=timeout,
        )'''
after = '''            ["nmcli", *arguments], capture_output=True, text=True, timeout=timeout,
            env={**os.environ, "LC_ALL": "C"},
        )'''
if before not in text:
    raise SystemExit("Could not patch the Impasto network timeout safely")
text = text.replace(before, after, 1)
text = text.replace('nmcli("device", "wifi", "rescan")',
                    'nmcli("device", "wifi", "rescan", timeout=8)', 1)
network.write_text(text, encoding="utf-8")

text = service.read_text(encoding="utf-8")
before = 'command: ["nmcli", "-t", "-f", "WIFI", "radio", "all"]'
after = 'command: ["sh", "-c", "LC_ALL=C nmcli -t -f WIFI radio all"]'
if before not in text:
    raise SystemExit("Could not patch the Impasto Wi-Fi radio query safely")
service.write_text(text.replace(before, after, 1), encoding="utf-8")

text = programs.read_text(encoding="utf-8")
before = 'browser      = [[gtk-launch "$(xdg-settings get default-web-browser)"]],'
after = 'browser      = "firefox",'
if before not in text:
    raise SystemExit("Could not set the AntonioOS browser shortcut safely")
programs.write_text(text.replace(before, after, 1), encoding="utf-8")

# Impasto defaults to WhiteSur-dark, which is not in the ISO package set.
# Quickshell therefore cannot resolve application icons until switched to the
# Papirus theme that AntonioOS actually installs.
text = shell.read_text(encoding="utf-8")
before = "//@ pragma IconTheme WhiteSur-dark"
after = "//@ pragma IconTheme Papirus-Dark"
if before not in text:
    raise SystemExit("Could not select the installed AntonioOS icon theme safely")
shell.write_text(text.replace(before, after, 1), encoding="utf-8")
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
