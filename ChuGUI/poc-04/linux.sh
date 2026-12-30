#!/usr/bin/env bash
# Linux CLI diagnostic only. Use a fresh directory for each run.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
root=$(git -C "$here" rev-parse --show-toplevel)
cd "$root"
mkdir -p build/ChuGUI
work=$(mktemp -d "$root/build/ChuGUI/poc04-linux-XXXXXXXX")
echo "Evidence: $work"
exec > >(tee "$work/run.log") 2>&1
trap 'echo "exit=$?"' EXIT
set -x
date -u
uname -sm
git rev-parse HEAD
git status --short --branch
(cd ChuGUI && sha256sum -c SHA256SUMS.txt)
unzip -p ChuGUI/ChuGUI_PLAN_R1.zip ChuGUI_PLAN_R1/fonti/ChuGUI_POC_R1.zip > "$work/kit.zip"
cd "$work"
echo '5447e11b4634f9867af4c57dd18cde5b876d702aecfa51793020ec4f307bf847  kit.zip' | sha256sum -c -
unzip -q kit.zip
kit="$work/ChuGUI_POC_R1"
(cd "$kit" && sha256sum -c SHA256SUMS.txt)
patch --batch --fuzz=0 -d "$kit" -p1 < "$here/autonomy.patch"
sha256sum "$here/autonomy.patch" "$here/autonomy.ck" "$kit/src/chugin.cpp"
vm="$root/src/chuck"
"$vm" --version
g++ --version
cmake --version
ninja --version
pkg-config --modversion Qt6Core Qt6Gui Qt6Widgets
cmake -S "$kit" -B out -G Ninja -DCHUCK_ROOT="$root" -DPOC_NATIVE_GLFW=OFF -DCMAKE_BUILD_TYPE=Release
cmake --build out --target ChuGUI_POC
mod="$work/out/chugins/ChuGUI_POC.chug"
sha256sum "$vm" "$mod" "$root/src/core/chuck_dl.h"
readelf -d "$mod" | grep NEEDED
ldd "$mod" > libraries.log
if grep 'not found' libraries.log; then exit 1; fi
grep libQt6 libraries.log
opts=("--chugin-path-system:$work/out/chugins" --chugin-path-packages: --chugin-path-user: --chugin-load:on)
timeout 20 "$vm" "${opts[@]}" --chugin-probe >probe.log 2>&1
grep -F 'ChuGUI_POC.chug [OK] (API version: 10.2)' probe.log
test "$(grep -Fc '[chugin]' probe.log)" = 1
timeout 30 "$vm" "${opts[@]}" --silent "$kit/tests/abi.ck" >abi.log 2>&1
cat abi.log
grep -q 'POC_API_VERSION 655362' abi.log
grep -q POC_ABI_SMOKE_OK abi.log
QT_DEBUG_PLUGINS=1 QT_QPA_PLATFORM=xcb timeout 20 "$vm" "${opts[@]}" --in:0 --out:2 --srate:48000 "$here/autonomy.ck" >autonomy.log 2>&1
grep -E 'POC_|libqxcb.so.*loaded library' autonomy.log
grep -q 'libqxcb.so.* loaded library' autonomy.log
grep -q POC_AUTONOMY_OK autonomy.log
grep -q POC_QT_QUIT_OK autonomy.log
if grep -E 'POC_FAIL|POC_QUIT_WRONG_THREAD' abi.log autonomy.log; then exit 1; fi
