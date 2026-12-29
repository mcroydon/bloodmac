#!/bin/sh
# SE/30 boot regressions with unmodified ROMs and a raw high-density disk.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE30.rom"}
video=${2:-"$media/Macintosh SE30 video.rom"}
disk=${3:-"$media/System 6.0.8 HD 1440K.img"}
gcr=${4:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-se30.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$video" 8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$gcr" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
result=$(./target/bloodmac se30-probe "$rom" "$video" 3741467)
expected='instructions=3741467 PC=40800572 VBR=00000000 overlay=false'
if [ "$result" != "$expected" ]; then
    echo "Unexpected SE/30 startup checkpoint: $result" >&2
    exit 1
fi
./target/bloodmac se30-probe "$rom" "$video" 65000000 "$dir/nodisk.pbm"
check "$dir/nodisk.pbm" 4974122262d5024e3fbcdd8a8a2dc613fa3e0b2d4641a5cd24cfcae981871184
./target/bloodmac se30-probe "$rom" "$video" 160000000 "$dir/finder.pbm" "$disk"
check "$dir/finder.pbm" 023600ae40b595a21144fe15748184ba8db398044d14a00727f8e003371094d9
./target/bloodmac se30-probe "$rom" "$video" 170000000 "$dir/finder-gcr.pbm" "$gcr"
check "$dir/finder-gcr.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2
echo 'Verified SE/30 POST, no-disk prompt, 1.44MB System 6.0.8 Finder and 800K System 6.0.5 Finder'
