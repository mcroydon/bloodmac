#!/bin/sh
# Macintosh IIcx boot regressions with unmodified ROMs and Toby NuBus color video.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE30.rom"}
video=${2:-"$media/Toby-Video.rom"}
disk=${3:-"$media/System 6.0.8 HD 1440K.img"}
gcr=${4:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-iicx.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$video" 02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$gcr" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
./target/bloodmac iicx-probe "$rom" "$video" 65000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac iicx-probe "$rom" "$video" 160000000 "$dir/finder.ppm" "$disk"
check "$dir/finder.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
./target/bloodmac iicx-probe "$rom" "$video" 170000000 "$dir/finder-gcr.ppm" "$gcr"
check "$dir/finder-gcr.ppm" 86b2bbe398d7713b642a5207a0ad5afa96d935f5645c28fc900534fee06d434b
echo 'Verified IIcx no-disk prompt, 1.44MB System 6.0.8 Finder and 800K System 6.0.5 Finder (Toby 640x480)'
