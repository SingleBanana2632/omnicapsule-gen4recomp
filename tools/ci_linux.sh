#!/usr/bin/env bash
# Run inside an ubuntu:22.04 container (old glibc) with the repo mounted:
# install the build packages, package the Linux app, and boot Platinum on
# SDL's dummy drivers when this run built its ROM.
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq --no-install-recommends ca-certificates curl clang cmake ninja-build \
    python3 pkg-config make libdigest-sha-perl xz-utils \
    libx11-dev libxext-dev libxrandr-dev libxcursor-dev libxfixes-dev libxi-dev libxss-dev libxtst-dev \
    libxkbcommon-dev libwayland-dev wayland-protocols libdecor-0-dev libgl1-mesa-dev libegl1-mesa-dev \
    libgles2-mesa-dev libdrm-dev libgbm-dev libasound2-dev libpulse-dev libpipewire-0.3-dev \
    libdbus-1-dev libudev-dev libibus-1.0-dev >/dev/null
cd "$(dirname "${BASH_SOURCE[0]}")/.."
tools/package_linux.sh

ROM="$PWD/games/platinum/build/rom/pokeplatinum.us.nds"
if [ -f "$ROM" ]; then
    tmp="$(mktemp -d)"
    tar -C "$tmp" -xzf build/dist/nativeplat-linux-x64.tar.gz
    SDL_VIDEO_DRIVER=dummy SDL_AUDIO_DRIVER=dummy \
        NP_AUTOTEST="frames=1500,press=1200:start:10,png=$tmp/shot.png,game=platinum,rom=$ROM" \
        timeout 600 "$tmp/nativeplat-linux-x64/nativeplat"
    [ -s "$tmp/shot.png" ] || { echo "ci_linux: autotest wrote no screenshot" >&2; exit 1; }
    echo "ci_linux: Platinum booted"
else
    echo "ci_linux: no Platinum ROM in this run (cached cores); boot test skipped"
fi
