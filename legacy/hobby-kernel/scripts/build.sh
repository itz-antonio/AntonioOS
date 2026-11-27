#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
make clean
make iso
make check
printf '\nAntonioOS is ready: %s/build/AntonioOS.iso\n' "$PWD"
printf 'Boot it with: make run\n'
