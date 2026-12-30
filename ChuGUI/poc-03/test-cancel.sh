#!/usr/bin/env bash
# Run from the isolated patched kit directory with a CLI path as argument.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
for scenario in cancel retry; do
    log="$scenario.log"
    test ! -e "$log"
    timeout --kill-after=3 20 env QT_QPA_PLATFORM=xcb "${1:?pass the CLI path}" \
        --chugin-path-packages: --chugin-path-user: --chugin-path-system:"$PWD/out/chugins" \
        --chugin-load:on --srate:48000 --bufsize:256 --in:0 --out:2 \
        "$p/cancel.ck:$scenario" > "$log" 2>&1
    grep POC_QT_QUIT_OK "$log"
    grep POC_HOOK_RELEASED "$log"
    if grep POC_FAIL "$log"; then exit 1; fi
    if [[ $scenario == cancel ]]; then
        grep CANCEL_PENDING "$log"
        grep POC_CANCEL_RELEASED "$log"
    else
        grep RETRY_OK "$log"
        if grep POC_CANCEL_RELEASED "$log"; then exit 1; fi
    fi
done
