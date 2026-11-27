# Start AntonioOS's Impasto + Hyprland desktop from the live TTY.
export PATH="$HOME/.local/bin:$PATH"
if [[ "$(tty 2>/dev/null)" == "/dev/tty1" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    sudo install -m 644 /usr/share/antonioos/os-release /etc/os-release
    sudo hostnamectl set-hostname antonioos
    exec Hyprland
fi
