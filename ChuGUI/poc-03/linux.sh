#!/usr/bin/env bash
# Standalone CLI in a local Linux desktop session only.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
cd "$(git -C "$p" rev-parse --show-toplevel)"
work=$(bash "$p/prepare.sh")
echo "Evidence in $work"
cd "$work"
exec > >(tee run.log) 2>&1
trap 'echo "runner exit=$?"' EXIT
set -x
patch --batch --fuzz=0 -d ChuGUI_POC_R1 -p1 < "$p/lifecycle.patch"
cmake --build out --target ChuGUI_POC
g++ "$p/close.cpp" -lX11 -o close
sha256sum out/chugins/*.chug "$p"/*.ck "$p"/host.py "$p"/lifecycle.patch
unset TEST_LEAKS TEST_ADAPTER POC03_SIGNAL_TEST
for c in kit cycles close interrupt; do
    TEST_ADAPTER=1 python3 "$p/host.py" "$c" "$c"
done
# Independent controls. Preserve failures, including sanitizer exit 23.
status=0
for c in control cycles; do
    TEST_LEAKS=1 python3 "$p/host.py" "$c" "match-$c" || status=1
done
exit "$status"
