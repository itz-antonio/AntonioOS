# AntonioOS

AntonioOS is an Arch Linux live desktop with [Hyprland](https://hyprland.org/) and the actual [Impasto](https://github.com/andreumassanet/impasto) Quickshell. Its first-run profile uses the AntonioOS wallpaper, Impasto's expandable island at the top, and an auto-hiding dock at the bottom.

## What is in this project

- **Arch Linux base**, assembled as a live ISO with Archiso.
- **Hyprland + Impasto** for the dynamic island, launcher, notifications, desktop widgets and settings.
- **A bottom auto-hiding Impasto dock** with app launchers and running-app indicators.
- **CoolerControl** for fan and temperature monitoring and compatible hardware control.
- **Wallpaper-driven colors** and the Zelda image supplied for this build.
- **Firefox, Files, a terminal, media and document apps**, network and Bluetooth tools, and Arch's `archinstall` utility.
- A live `antonio` account that starts the desktop automatically.
- The earlier Assembly/C hobby kernel preserved in [`legacy/hobby-kernel`](legacy/hobby-kernel/).

This is currently a **live desktop ISO project**, not a polished disk installer. Use it in QEMU first. The included `archinstall` utility installs standard Arch Linux; the AntonioOS desktop installer/profile still needs its own install flow.

## Build the ISO

Archiso is designed to build images on Arch Linux. On an Arch machine, install the build tools and build as a regular user:

```sh
sudo pacman -Syu archiso qemu-desktop
git submodule update --init --recursive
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

- `Super + Space` — open the Impasto launcher
- `Super + H` — show Impasto's keyboard shortcuts
- Click or hover on the top island — open its controls and panels
- `Super + Enter` — open Kitty terminal
- `Super + E` — open Files
- `Super + B` — open Firefox
- `Super + Q` — close the focused window
- Move the pointer to the bottom edge — show the app dock
- Click the System chip on the island — see CPU, memory, storage, network and temperatures

Change the wallpaper and matching colors from Impasto's settings, or use:

```sh
antonioctl wallpaper /path/to/image.png
```

CoolerControl starts its system daemon at boot and is pinned to the Impasto dock. You can also open it with `antonioctl fans`. Fan control depends on hardware support exposed by your Linux kernel. Check CoolerControl's Hardware Support page, then create and verify a fan profile for your machine; AntonioOS does not apply an untested fan curve automatically.

The live `antonio` account uses `antonio` as its screen-lock password. Change it with `passwd` for the current session. The live password resets when the computer reboots; Archinstall asks you to create credentials for an installed system.

## Build pieces

- `archiso/profile/` — Archiso profile, package set, live user, desktop config, and branding
- `vendor/impasto/` — pinned upstream Impasto source, included under its GPL-3.0 license
- `scripts/build-iso.sh` — copy Arch's official releng profile and build AntonioOS
- `scripts/run-vm.sh` — boot the ISO with QEMU
- `.github/workflows/build-iso.yml` — build the image on GitHub Actions
- `legacy/hobby-kernel/` — the original Multiboot Assembly/C kernel

![AntonioOS wallpaper supplied by the user](archiso/profile/airootfs/usr/share/backgrounds/antonioos/zelda.jpg)

## Notes

Arch is a rolling-release distribution, so the image pulls current packages when it is built. AntonioOS is an independent project and is not an official Arch Linux release. Impasto is included as a pinned submodule and remains under its upstream GPL-3.0 license; AntonioOS's own files use the license in `LICENSE`.
