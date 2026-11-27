# Start AntonioOS's Wayland desktop when booted from the live ISO.
if [[ "$(tty 2>/dev/null)" == "/dev/tty1" && -z "${WAYLAND_DISPLAY:-}" ]]; then
    sudo install -m 644 /usr/share/antonioos/os-release /etc/os-release
    sudo hostnamectl set-hostname antonioos
    exec niri-session -l
fi
