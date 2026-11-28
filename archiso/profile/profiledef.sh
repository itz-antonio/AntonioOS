#!/usr/bin/env bash
# shellcheck disable=SC2034
declare -A file_permissions
iso_name="antonioos"
iso_label="ANTONIOOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="AntonioOS Project"
iso_application="AntonioOS Arch Live Desktop"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="antonio"
pacman_conf="pacman.conf"
bootmodes=('bios.syslinux' 'uefi.systemd-boot')
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-b' '1M')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/sudoers.d/antonio"]="0:0:440"
  ["/home/antonio/"]="1000:1000:0750"
  ["/home/antonio/.config/hypr/"]="1000:1000:0750"
  ["/home/antonio/.config/quickshell/"]="1000:1000:0750"
  ["/home/antonio/.local/bin/"]="1000:1000:0750"
  ["/home/antonio/.local/share/"]="1000:1000:0750"
  ["/home/antonio/.local/share/impasto/"]="1000:1000:0750"
  ["/home/antonio/.local/share/impasto/profiles/"]="1000:1000:0750"
  ["/home/antonio/.local/share/wallpapers/"]="1000:1000:0750"
  ["/usr/local/bin/antonioctl"]="0:0:755"
  ["/usr/local/bin/antonio-live-account-setup"]="0:0:755"
  ["/root"]="0:0:750"
  ["/root/.automated_script.sh"]="0:0:755"
)
