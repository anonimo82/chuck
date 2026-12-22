#!/usr/bin/env bash
# Build the ALSA VM and native modules, then run the repository smoke suites.
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
build="$root/build/multimedia-linux"
jobs=${JOBS:-2}
midi=${MIDIFILE_SOURCE_DIR:-"$HOME/chuck-deps/midifile"}
prefix=${CHUCK_DEPS_PREFIX:-"$HOME/.local/chuck-deps"}
export PKG_CONFIG_PATH="$prefix/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$prefix/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"

if [[ ! -f "$midi/include/MidiFile.h" ]]; then
    echo "Set MIDIFILE_SOURCE_DIR to a midifile checkout." >&2
    exit 1
fi
export FONTCONFIG_FILE="$here/linux-fonts.conf"
if [[ $(fc-match -f '%{family}' Sans) != 'Liberation Sans' ]]; then
    echo "Install Liberation Sans for the text layout tests." >&2
    exit 1
fi
mkdir -p "$build"
echo "Revision $(git -C "$root" rev-parse HEAD)"
echo "midifile $(git -C "$midi" rev-parse HEAD)"
cmake -S "$here" -B "$build/modules" -DMIDIFILE_SOURCE_DIR="$(realpath "$midi")"
make -C "$root/src" -j"$jobs" linux-alsa
cmake --build "$build/modules" --parallel "$jobs"
cmake --install "$build/modules" --prefix "$build/install"

if [[ -n ${CHUGL_SOURCE_DIR:-} ]]; then
    cmake -S "$CHUGL_SOURCE_DIR/src" -B "$build/chugl" \
        -DGLFW_BUILD_WAYLAND=OFF -DCMAKE_BUILD_TYPE=Release
    cmake --build "$build/chugl" --parallel "$jobs"
    export CHUGL_CHUGIN_DIR="$build/chugl"
fi
if [[ -n ${CHUGL_CHUGIN_DIR:-} ]]; then
    CHUGL_CHUGIN_DIR=$(realpath "$CHUGL_CHUGIN_DIR")
    export CHUGL_CHUGIN_DIR
    if [[ ! -f "$CHUGL_CHUGIN_DIR/ChuGL.chug" ]]; then
        echo "Missing ChuGL.chug in $CHUGL_CHUGIN_DIR" >&2
        exit 1
    fi
    echo "ChuGL probes enabled from $CHUGL_CHUGIN_DIR"
else
    echo "Optional ChuGL probes disabled"
fi

export CHUCK_EXE="$root/src/chuck"
export CHUGIN_DIR="$build/install/chugins"
export CHUCK_IMPORT_PATH_SYSTEM="$CHUGIN_DIR"
"$CHUCK_EXE" --version
"$CHUCK_EXE" --silent --chugin-probe
(cd "$here" && python3 -m unittest test_smoke_summary test_smoke_manifests)
python3 "$here/run_smoke_tests.py" --state "$build/state.json" "$@"
