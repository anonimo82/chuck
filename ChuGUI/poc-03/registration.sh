#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?pass the core build directory}")
out=$(mktemp -d "$w/register-XXXXXXXX")
echo "$out"
cd "$out"
echo '1::second => now; <<< "BASE_OK" >>>;' > base.ck
for n in 0 1 4; do
    mkdir "$n"
    g++ -std=c++17 -O2 -shared -fPIC -D__CHUCK_CHUGIN__ -DCLASS_COUNT="$n" \
        -I"$w/src/core" "$p/registration.cpp" -o "$n/RegistrationControl.chug"
    code=0
    timeout -k 3 30 env LD_PRELOAD=liblsan.so.0 \
        LSAN_OPTIONS=exitcode=23:fast_unwind_on_malloc=0:malloc_context_size=3 \
        "$w/src/chuck" --silent --chugin-path-packages: --chugin-path-user: \
        --chugin-path-system:"$out/$n" --chugin-load:on base.ck > "$n.log" 2>&1 || code=$?
    echo "$n exit=$code"
    [[ $code == 0 || $code == 23 ]]
    grep "REGISTERED $n" "$n.log"
    grep BASE_OK "$n.log"
    if grep 'Too many leaks' "$n.log"; then exit 2; fi
done
