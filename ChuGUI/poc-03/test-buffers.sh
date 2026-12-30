#!/usr/bin/env bash
# Run after make linux-alsa in an isolated source tree. No Qt or devices.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
cd "${1:?pass a fresh build directory containing src/core}"
flags=(-D__LINUX_ALSA__ -D__CK_SNDFILE_NATIVE__ -fno-strict-aliasing
       -Isrc/core -Isrc/core/lo -g -O1 -fsanitize=address -fno-omit-frame-pointer)
objects=()
for obj in src/core/*.o src/core/lo/*.o; do
    case "$obj" in
        src/core/chuck_vm.o|src/core/chuck_dl.o|src/core/util_buffers.o)
            objects+=("${obj%.o}.cpp") ;;
        *) objects+=("$obj") ;;
    esac
done
g++ "${flags[@]}" -no-pie "$p/buffer-lifetime.cpp" "${objects[@]}" \
    -lasound -ldl -lsndfile -lpthread -o buffer-lifetime
ASAN_OPTIONS=detect_leaks=1 ./buffer-lifetime
