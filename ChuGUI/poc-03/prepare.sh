#!/usr/bin/env bash
set -euo pipefail
root=$(git rev-parse --show-toplevel)
cd "$root"
mkdir -p build/ChuGUI
work=$(mktemp -d "$root/build/ChuGUI/poc03-linux-XXXXXXXX")
echo "$work"
exec > "$work/preparation.log" 2>&1
set -x
date -u
git rev-parse HEAD
git status -sb
(cd ChuGUI && sha256sum -c SHA256SUMS.txt)
unzip -p ChuGUI/ChuGUI_PLAN_R1.zip ChuGUI_PLAN_R1/fonti/ChuGUI_POC_R1.zip > "$work/kit.zip"
cd "$work"
echo '5447e11b4634f9867af4c57dd18cde5b876d702aecfa51793020ec4f307bf847  kit.zip' | sha256sum -c -
unzip -q kit.zip
(cd ChuGUI_POC_R1 && sha256sum -c SHA256SUMS.txt)
"$root/src/chuck" --version
sha256sum "$root/src/chuck"
cmake -S ChuGUI_POC_R1 -B out -G Ninja -DCHUCK_ROOT="$root" -DPOC_NATIVE_GLFW=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build out --target poc_queue ChuGUI_POC
ctest --test-dir out -V --timeout 30
