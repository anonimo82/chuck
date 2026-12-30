#!/usr/bin/env bash
# Run only in a local Linux desktop session with the intended playback device.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "$(git -C "$here" rev-parse --show-toplevel)"
work=$(bash "$here/prepare.sh")
echo "Evidence in $work"
cd "$work"
exec > >(tee run.log) 2>&1
trap 'echo "exit=$?"' EXIT
set -x
patch --batch --fuzz=0 -d ChuGUI_POC_R1 -p1 < "$here/stress.patch"
cmake --build out --target ChuGUI_POC
sha256sum "$here"/{capture.py,stress.ck,stress.patch,report.py} ChuGUI_POC_R1/src/chugin.cpp out/chugins/*.chug
for index in 01 02 03; do
    python3 "$here/capture.py" baseline "$index"
    python3 "$here/capture.py" gui "$index"
    python3 ChuGUI_POC_R1/scripts/analyze_audio.py \
        --baseline "baseline-$index/output.wav" --gui "gui-$index/output.wav" \
        --output "pair$index.json"
done
python3 "$here/report.py" | tee evidence.txt
