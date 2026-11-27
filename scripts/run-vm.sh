#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ISO_PATH="${1:-}"
if [[ -z "$ISO_PATH" ]]; then
    shopt -s nullglob
    images=("$ROOT_DIR"/out/*.iso)
    shopt -u nullglob
    if [[ ${#images[@]} -eq 0 ]]; then
        echo "No AntonioOS ISO found. Run 'make build' first." >&2
        exit 1
    fi
    ISO_PATH="${images[0]}"
fi
if [[ ! -f "$ISO_PATH" ]]; then
    echo "ISO not found: $ISO_PATH" >&2
    exit 1
fi
exec qemu-system-x86_64 \
    -m "${ANTONIOOS_RAM:-4096}" \
    -smp "${ANTONIOOS_CPUS:-4}" \
    -vga virtio \
    -netdev user,id=net0 \
    -device virtio-net-pci,netdev=net0 \
    -cdrom "$ISO_PATH" \
    -boot menu=on
