#!/bin/sh
# SE/30 reset, ROM checksum, and early RAM POST; no disk or UI test yet.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE30.rom"}
video=${2:-"$media/Macintosh SE30 video.rom"}
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$video" 8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409
result=$(./target/bloodmac se30-probe "$rom" "$video" 3741467)
expected='instructions=3741467 PC=40800572 VBR=00000000 overlay=false'
if [ "$result" != "$expected" ]; then
    echo "Unexpected SE/30 startup checkpoint: $result" >&2
    exit 1
fi
echo 'Verified SE/30 reset, ROM checksum, early RAM POST and startup sound register sequence'
