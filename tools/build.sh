#!/bin/bash
# WristTalk Checker builds:
#   tools/build.sh dev [device]  - simulator build, bin/checker.prg (default: the fēnix 8 Solar 51 mm)
#   tools/build.sh run [device]  - dev build, then start it in the simulator
#   tools/build.sh test [device] - unit tests (Run No Evil) in the simulator
#   tools/build.sh strict        - every watch of products.txt, strict type check (-l 3), warnings shown
#   tools/build.sh release       - the store package bin/wristtalk-checker.iq (not sent anywhere)
set -euo pipefail
cd "$(dirname "$0")/.."
SDK="${CIQ_SDK:-$(cat "$HOME/Library/Application Support/Garmin/ConnectIQ/current-sdk.cfg" 2>/dev/null | sed 's:/*$::')}"
KEY="${CIQ_KEY:-$HOME/.connectiq/developer_key.der}"
DEVICE="${2:-${CIQ_DEVICE:-fenix8solar51mm}}"
mkdir -p bin

simulator() {
    pgrep -f "MacOS/simulator" >/dev/null || { open "$SDK/bin/ConnectIQ.app"; sleep 6; }
}

case "${1:-}" in
    dev)
        "$SDK/bin/monkeyc" -f monkey.jungle -d "$DEVICE" -o bin/checker.prg -y "$KEY" -l 3 -w ;;
    run)
        "$SDK/bin/monkeyc" -f monkey.jungle -d "$DEVICE" -o bin/checker.prg -y "$KEY" -l 3 -w
        simulator
        "$SDK/bin/monkeydo" bin/checker.prg "$DEVICE" ;;
    test)
        "$SDK/bin/monkeyc" -f test.jungle -d "$DEVICE" -o bin/checker-test.prg -y "$KEY" --unit-test -l 2
        simulator
        "$SDK/bin/monkeydo" bin/checker-test.prg "$DEVICE" -t ;;
    strict)
        for product in $(grep -vE '^[[:space:]]*(#|$)' products.txt); do
            echo "== $product"
            "$SDK/bin/monkeyc" -f monkey.jungle -d "$product" -o "bin/strict-$product.prg" -y "$KEY" -l 3 -w
        done
        rm -f bin/strict-*.prg bin/strict-*.prg.debug.xml ;;
    release)
        "$SDK/bin/monkeyc" -f monkey.jungle -e -r -o bin/wristtalk-checker.iq -y "$KEY" -l 3 -w ;;
    *)
        sed -n '2,7p' "$0"; exit 2 ;;
esac
