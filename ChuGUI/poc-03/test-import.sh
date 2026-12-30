#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "${1:?pass the build directory containing src/core}")
out=$(mktemp -d "$w/import-XXXXXXXX")
echo "$out"
cd "$out"
cat > invoke.ck <<'CK'
LifetimeProbe instance;
if(instance.read()==1 && LifetimeProbe.echoValue(37)==37) <<< "CALL_OK" >>>;
CK
echo '1::samp => now;' > empty.ck
for mode in valid duplicate; do
    mkdir "$mode"
    flags=()
    script=invoke.ck
    if [[ $mode == duplicate ]]; then
        flags+=(-DREJECT_DUPLICATE)
        script=empty.ck
    fi
    g++ -std=c++17 -shared -fPIC -D__CHUCK_CHUGIN__ "${flags[@]}" -I"$w/src/core" \
        "$p/query-lifetime.cpp" -o "$mode/RegistrationLifetime.chug"
    timeout 10 "$w/src/chuck" --silent --chugin-path-packages: --chugin-path-user: \
        --chugin-path-system:"$out/$mode" --chugin-load:on "$script" > "$mode.log" 2>&1
done
for marker in CTOR_OK CALL_OK DTOR_OK; do grep "$marker" valid.log; done
grep DUPLICATE_REJECTED duplicate.log
