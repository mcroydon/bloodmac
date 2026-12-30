#!/bin/sh
# Macintosh IIsi boot regressions with unmodified 512 KiB ROM, RBV color video, and Egret ADB/PRAM.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh IIsi.rom"}
disk=${2:-"$media/System 6.0.8 HD 1440K.img"}
hd=${3:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-iisi.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" b8b04d1478a609de89dd62e51165cc7ca5757f6f881e9770621d09af82890feb
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac iisi-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac iisi-probe "$rom" 160000000 "$dir/finder.ppm" "$disk"
check "$dir/finder.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/iisi.pram" iisi-probe "$rom" 240000000 "$dir/sys7-1bpp.ppm"
check "$dir/sys7-1bpp.ppm" ae91361b0b76531466feb075166760423dab510bead90e93a1e821384e329062
python3 - "$dir/iisi.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x70] = 0x83
open(sys.argv[1], "wb").write(p)
PY
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/iisi.pram" iisi-probe "$rom" 240000000 "$dir/sys7-8bpp.ppm"
check "$dir/sys7-8bpp.ppm" db54b79e331e8c7f71ea151c0c5a1792ad266531cdbd2cf1371a936e90568cd1
echo 'Verified IIsi no-disk prompt, System 6.0.8 Finder, and 8 MiB System 7.0.1 1bpp/8bpp Finder (RBV 640x480 + Egret)'
