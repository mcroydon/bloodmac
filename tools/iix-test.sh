#!/bin/sh
# Macintosh IIx boot regressions with unmodified 256 KiB IIx/IIcx/SE30 ROM and Toby NuBus color video.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh SE30.rom"}
vrom=${2:-"$media/Toby-Video.rom"}
disk=${3:-"$media/System 6.0.8 HD 1440K.img"}
gcr=${4:-"$media/System Tools.img"}
hd=${5:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-iix.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$vrom" 02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$gcr" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac iix-probe "$rom" "$vrom" 65000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac iix-probe "$rom" "$vrom" 160000000 "$dir/finder.ppm" "$disk"
check "$dir/finder.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
./target/bloodmac iix-probe "$rom" "$vrom" 170000000 "$dir/finder-gcr.ppm" "$gcr"
check "$dir/finder-gcr.ppm" 86b2bbe398d7713b642a5207a0ad5afa96d935f5645c28fc900534fee06d434b
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/iix.pram" iix-probe "$rom" "$vrom" 260000000 "$dir/sys7-1bpp.ppm"
check "$dir/sys7-1bpp.ppm" a96c43f4bedb1e9cf8f0e1a4023771a3b83c1baabdf6efda86c51cbb11da1e8a
python3 - "$dir/iix.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x48] = 0x83
open(sys.argv[1], "wb").write(p)
PY
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/iix.pram" iix-probe "$rom" "$vrom" 260000000 "$dir/sys7-8bpp.ppm"
check "$dir/sys7-8bpp.ppm" 5a0dc2ee863a22ad4cf63c71ce079ebd94006c07e4eddfe36156c98af865090a
echo 'Verified IIx no-disk prompt, System 6.0.8/6.0.5 Finder, and 8 MiB System 7.0.1 1bpp/8bpp Finder (Toby 640x480)'
