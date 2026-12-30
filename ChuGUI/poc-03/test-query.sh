#!/usr/bin/env bash
# Build the isolated lifetime probes from an ALSA build with assertions enabled.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
cd "${1:?pass the build directory containing src/core}"
flags=(-D__LINUX_ALSA__ -D__CK_SNDFILE_NATIVE__ -fno-strict-aliasing
       -Isrc/core -Isrc/core/lo -g -O1 -fsanitize=address -fno-omit-frame-pointer)
objects=()
for obj in src/core/*.o src/core/lo/*.o; do
    case "$obj" in
        src/core/chuck_vm.o|src/core/chuck_dl.o|src/core/util_buffers.o)
            target="checked-${obj##*/}"
            g++ "${flags[@]}" -c "${obj%.o}.cpp" -o "$target"
            objects+=("$target") ;;
        *) objects+=("$obj") ;;
    esac
done
for test in query-lifetime buffer-lifetime; do
    g++ "${flags[@]}" -no-pie "$p/$test.cpp" "${objects[@]}" \
        -lasound -ldl -lsndfile -lpthread -o "$test"
    ASAN_OPTIONS=detect_leaks=1 "./$test"
done
