#!/usr/bin/env bash
# CI: package the Linux app on an Ubuntu 22.04 runner (old glibc), then build
# the Platinum ROM here and boot it on SDL's dummy drivers. The ROM never
# leaves the job.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
sudo apt-get install -y -qq --no-install-recommends clang cmake ninja-build python3 pkg-config \
    libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev \
    libxkbcommon-dev libwayland-dev wayland-protocols libdecor-0-dev libgl1-mesa-dev libegl1-mesa-dev \
    libgles2-mesa-dev libdrm-dev libgbm-dev libasound2-dev libpulse-dev libpipewire-0.3-dev \
    libdbus-1-dev libudev-dev libibus-1.0-dev >/dev/null
cd "$(dirname "${BASH_SOURCE[0]}")/.."
tools/package_linux.sh

tools/rom_build.sh platinum
tmp="$(mktemp -d)"
tar -C "$tmp" -xzf build/dist/nativeplat-linux-x64.tar.gz
SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
    NP_AUTOTEST="frames=1500,press=1200:start:10,png=$tmp/shot.png,game=platinum,rom=$PWD/games/platinum/build/rom/pokeplatinum.us.nds" \
    timeout 600 "$tmp/nativeplat-linux-x64/nativeplat"
[ -s "$tmp/shot.png" ] || { echo "ci_linux: autotest wrote no screenshot" >&2; exit 1; }
echo "ci_linux: Platinum booted"
