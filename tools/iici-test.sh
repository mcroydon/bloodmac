#!/bin/sh
# Macintosh IIci boot regressions with unmodified 512 KiB ROM and built-in RBV color video.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh IIci.rom"}
disk=${2:-"$media/System 6.0.8 HD 1440K.img"}
gcr=${3:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-iici.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 0419966cfd7445680c0dd6ca78e8b1f4bc212e75caf56f4a5f523afa576ad3f2
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$gcr" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
./target/bloodmac iici-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 37e253c220a2c2c237fb59443fc953daff4df0d1fc5f9acd158c9f44a5a10a73
./target/bloodmac iici-probe "$rom" 160000000 "$dir/finder.ppm" "$disk"
check "$dir/finder.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
./target/bloodmac iici-probe "$rom" 170000000 "$dir/finder-gcr.ppm" "$gcr"
check "$dir/finder-gcr.ppm" 86b2bbe398d7713b642a5207a0ad5afa96d935f5645c28fc900534fee06d434b
echo 'Verified IIci no-disk prompt, 1.44MB System 6.0.8 Finder and 800K System 6.0.5 Finder (RBV 640x480)'
