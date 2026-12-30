#!/usr/bin/env bash
# Use the ownership-patched Linux POC-03 build only. Store each run separately.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?pass the core build directory}")
variant=${2:-owner}
plugins_dir="$w/$variant/out/chugins"
out=$(mktemp -d "$w/measure-XXXXXXXX")
echo "$out"
cd "$out"
exec > summary.log 2>&1
git -C "$p" rev-parse HEAD
sha256sum "$w/src/chuck" "$plugins_dir/ChuGUI_POC.chug" "$p/cycles.ck"
sed -e 's/300 => int expected;/Std.atoi(me.arg(0)) => int count; count*3 => int expected;/' \
    -e 's/me.args()==0/me.args()==1/' -e 's/302 => expected;/2 +=> expected;/' \
    -e 's/i<=100/i<=count/' "$p/cycles.ck" > series.ck
echo '1::second => now; <<< "BASE_OK" >>>;' > base.ck
for name in bare loaded 0 1 100 300 heap; do
    opts=(QT_QPA_PLATFORM=xcb)
    plugins=on
    expected=23
    script=base.ck
    case "$name" in
        bare) plugins=off ;;
        loaded) ;;
        heap) script=series.ck:600; expected=0 ;;
        *) script=series.ck:$name ;;
    esac
    if [[ $name != heap ]]; then
        opts+=(LD_PRELOAD=liblsan.so.0 LSAN_OPTIONS=exitcode=23:fast_unwind_on_malloc=0:malloc_context_size=3)
    fi
    code=0
    timeout -k 3 150 env "${opts[@]}" "$w/src/chuck" --chugin-path-packages: --chugin-path-user: \
        --chugin-path-system:"$plugins_dir" --chugin-load:$plugins \
        --srate:48000 --bufsize:256 --in:0 --out:2 "$script" > "$name.log" 2>&1 || code=$?
    echo "$name exit=$code"
    if grep -q "Too many leaks" "$name.log"; then exit 2; fi
    grep -E 'BASE_OK|POC_|CYCLES_OK|EVENT_OK|TOTAL_RELEASED|SUMMARY:' "$name.log" || true
    if [[ $code != 0 && $code != "$expected" ]] || grep -q POC_FAIL "$name.log"; then exit 1; fi
    if [[ $script == base.ck ]]; then
        grep -q BASE_OK "$name.log"
    else
        n=${script#*:}
        grep -q "CYCLES_OK $n $((3*n+2)) " "$name.log"
        grep -q "TOTAL_RELEASED $n $n failed=0" "$name.log"
        grep -q EVENT_OK "$name.log"
        grep -q POC_QT_QUIT_OK "$name.log"
    fi
    if [[ $name != bare ]]; then grep -q POC_HOOK_RELEASED "$name.log"; fi
done
echo MEASUREMENTS_COMPLETE
