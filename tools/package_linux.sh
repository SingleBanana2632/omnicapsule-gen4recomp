#!/usr/bin/env bash
# Native Linux x86-64 build of the app, packaged as build/dist/nativeplat-linux-x64.tar.gz:
#
#   nativeplat-linux-x64/
#     nativeplat  README.txt  LICENSE.txt  THIRD-PARTY.txt
#
# zig compiles the app (clang on Ubuntu 22.04 takes hours on the generated
# cores); clang builds SDL3. Needs clang, cmake, ninja, SDL3's build dependencies, and the wasm cores
# (docs/BUILDING.md). SDL3 is built from its pinned release and linked
# statically. Build on the oldest distribution you want to support (glibc).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD="$ROOT/build/linux-app"
DIST="$ROOT/build/dist"
NAME=nativeplat-linux-x64
CACHE="$ROOT/.cache/sdl3-linux"
SDL3_VER=3.4.18
SDL3_SHA=9c75cf16330322c217dedd2e0609f1124f1b54b8633e763467b4684d0f4334a3

"$ROOT/tools/fetch_toolchains.sh" windows # also fetches zig
ZIG_CC="$ROOT/tools/cmake/zig/x86_64-linux-gnu-cc"

if [ ! -f "$CACHE/prefix/lib/cmake/SDL3/SDL3Config.cmake" ]; then
    mkdir -p "$CACHE"
    curl -fL --retry 3 -o "$CACHE/sdl3.tar.gz" \
        "https://github.com/libsdl-org/SDL/releases/download/release-$SDL3_VER/SDL3-$SDL3_VER.tar.gz"
    echo "$SDL3_SHA  $CACHE/sdl3.tar.gz" | sha256sum -c -
    tar -xf "$CACHE/sdl3.tar.gz" -C "$CACHE"
    cmake -S "$CACHE/SDL3-$SDL3_VER" -B "$CACHE/build" -G Ninja -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_C_COMPILER=clang -DCMAKE_INSTALL_PREFIX="$CACHE/prefix" -DCMAKE_INSTALL_LIBDIR=lib \
        -DSDL_SHARED=OFF -DSDL_STATIC=ON -DSDL_TEST_LIBRARY=OFF
    cmake --build "$CACHE/build"
    cmake --install "$CACHE/build"
fi

guest_args=()
for wasm in platinum:platinum/build/pc-wasm/pokeplatinum diamond:diamond/build/pc-wasm/pokediamond \
    pearl:diamond/build/pc-wasm/pokepearl heartgold:heartgold/build/pc-wasm/pokeheartgold \
    soulsilver:heartgold/build/pc-wasm/pokesoulsilver; do
    game="${wasm%%:*}" file="$ROOT/games/${wasm#*:}.wasm"
    [ -f "$file" ] || { echo "package_linux: no wasm core for $game at $file" >&2; exit 1; }
    guest_args+=("-DNP_GUEST_WASM_$game=$file" "-DNP_GUEST_POSTPROCESS_$game=$ROOT/tools/wasm2c_postprocess.py")
done

cmake -S "$ROOT/shell" -B "$BUILD" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_C_COMPILER="$ZIG_CC" \
    -DCMAKE_ASM_COMPILER="$ZIG_CC" -DCMAKE_C_FLAGS="-g0 -D_GNU_SOURCE" -DCMAKE_PREFIX_PATH="$CACHE/prefix" \
    -DNP_CORE=real -DBUILD_TESTING=OFF "${guest_args[@]}"
cmake --build "$BUILD" --target nativeplat -- -k 0

STAGE="$DIST/$NAME"
rm -rf "$STAGE" "$DIST/$NAME.tar.gz"
mkdir -p "$STAGE"
cp "$BUILD/nativeplat" "$STAGE/"
strip --strip-debug "$STAGE/nativeplat"
cp "$ROOT/tools/dist/README.txt" "$ROOT/tools/dist/THIRD-PARTY.txt" "$STAGE/"
printf '\nLinux: data lives in ~/.local/share/nativeplat; portable.txt next to nativeplat works too.\n' >>"$STAGE/README.txt"
printf '\n--- SDL3 (zlib license) ---\n\n' >>"$STAGE/THIRD-PARTY.txt"
cat "$CACHE/SDL3-$SDL3_VER/LICENSE.txt" >>"$STAGE/THIRD-PARTY.txt"
cp "$ROOT/games/platinum/LICENSE" "$STAGE/LICENSE.txt"
tar -C "$DIST" -czf "$DIST/$NAME.tar.gz" "$NAME"
rm -rf "$STAGE"
ls -l "$DIST/$NAME.tar.gz"
