#!/bin/sh
# Original Macintosh II boot regressions with unmodified 256 KiB 800K v2 ROM and Toby NuBus color video.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh II.rom"}
vrom=${2:-"$media/Toby-Video.rom"}
gcr=${3:-"$media/System Tools.img"}
hd=${4:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-mac2.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 97f2a22bdb8972bfcc1f16aff1ebbe157887c26787a1c81747a9842fa7b97a06
check "$vrom" 02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc
check "$gcr" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1
check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac mac2-probe "$rom" "$vrom" 65000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac mac2-probe "$rom" "$vrom" 170000000 "$dir/finder-gcr.ppm" "$gcr"
check "$dir/finder-gcr.ppm" 86b2bbe398d7713b642a5207a0ad5afa96d935f5645c28fc900534fee06d434b
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/mac2.pram" mac2-probe "$rom" "$vrom" 260000000 "$dir/sys7-1bpp.ppm"
check "$dir/sys7-1bpp.ppm" a96c43f4bedb1e9cf8f0e1a4023771a3b83c1baabdf6efda86c51cbb11da1e8a
python3 - "$dir/mac2.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x48] = 0x83
open(sys.argv[1], "wb").write(p)
PY
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/mac2.pram" mac2-probe "$rom" "$vrom" 260000000 "$dir/sys7-8bpp.ppm"
check "$dir/sys7-8bpp.ppm" 5a0dc2ee863a22ad4cf63c71ce079ebd94006c07e4eddfe36156c98af865090a
echo 'Verified Mac II no-disk prompt, 800K System 6.0.5 Finder, and 8 MiB System 7.0.1 1bpp/8bpp Finder (Toby 640x480)'
