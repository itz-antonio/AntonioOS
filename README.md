# AntonioOS

AntonioOS is an Arch Linux live-desktop project with a custom niri + Dux Shell session, wallpaper-based Material colors, and its own visual identity. It takes inspiration from modern Arch desktops such as [Nebula Linux](https://nebula-linux-os.github.io/Nebula-Linux/), while keeping AntonioOS's own name, artwork, and configuration.

## What is in this project

- **Arch Linux base**, assembled as a live ISO with Archiso.
- **niri + Dux Shell** for a scrollable Wayland desktop with a modern Material-style panel, launcher, and controls.
- **matugen** and an original Aurora Violet wallpaper for wallpaper-driven desktop colors.
- **Firefox, Files, a terminal, media and document apps**, network and Bluetooth tools, and Arch's `archinstall` utility.
- A live `antonio` account that starts the desktop automatically.
- The earlier Assembly/C hobby kernel preserved in [`legacy/hobby-kernel`](legacy/hobby-kernel/).

This is currently a **live desktop ISO project**, not a polished disk installer. Use it in QEMU first. The included `archinstall` utility installs standard Arch Linux; the AntonioOS desktop installer/profile still needs its own install flow.

## Build the ISO

Archiso is designed to build images on Arch Linux. On an Arch machine, install the build tools and build as a regular user:

```sh
sudo pacman -Syu archiso qemu-desktop
make build
```

Run the local profile checks at any time with `make check`.

The ISO will be written to `out/`. To launch it in QEMU:

```sh
make run
```

The desktop needs around 4 GB RAM. You can adjust that with `ANTONIOOS_RAM=6144 make run`.

If you use another Linux distribution, push this repository to GitHub and run the **Build AntonioOS ISO** workflow from the Actions tab. It builds inside an Arch Linux container and uploads the ISO as a workflow artifact.

## Desktop controls

- `Super + Space` — open the desktop search
- `Super + Enter` — open Foot terminal
- `Super + E` — open Files
- `Super + B` — open Firefox
- `Super + H/J/K/L` — move focus
- `Super + 1–4` — switch workspace
- `Super + Q` — close the focused window

Change the wallpaper and matching colors from the Dux Shell settings, or use:

```sh
antonioctl wallpaper /path/to/image.png
```

## Build pieces

- `archiso/profile/` — Archiso profile, package set, live user, desktop config, and branding
- `scripts/build-iso.sh` — copy Arch's official releng profile and build AntonioOS
- `scripts/run-vm.sh` — boot the ISO with QEMU
- `.github/workflows/build-iso.yml` — build the image on GitHub Actions
- `legacy/hobby-kernel/` — the original Multiboot Assembly/C kernel

![AntonioOS Aurora Violet wallpaper](archiso/profile/airootfs/usr/share/backgrounds/antonioos/antonio-nebula.png)

## Notes

Arch is a rolling-release distribution, so the image pulls current packages when it is built. AntonioOS is an independent project and is not an official Arch Linux release. It uses third-party desktop projects such as niri and Dux Shell under their own licenses.
