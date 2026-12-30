#!/bin/sh
# Macintosh LC III boot regressions with unmodified 1 MiB ROM (ECBBC41C), Sonora ASIC,
# 768 KiB VRAM + Ariel II 640x480 8/16bpp video, Egret ADB/PRAM, and 36 MiB RAM.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh LC III.rom"}
hd=${2:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-lc3.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" b2a411c1b24c92af8f6b58f745e52e0545cc0d4dcdc1e15a90e0a78937cde61e
check "$hd" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
./target/bloodmac --ram 36m --pram "$dir/lc3.pram" lc3-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
python3 - "$dir/lc3.pram" "$dir/lc3-8bpp.pram" "$dir/lc3-16bpp.pram" <<'PY'
import sys
base = bytearray(open(sys.argv[1], "rb").read())
for path, mode in [(sys.argv[2], 0x83), (sys.argv[3], 0x84)]:
    p = bytearray(base)
    p[0x58] = mode # 8bpp (256 colors) or 16bpp (Thousands of Colors)
    p[0x8a] = 0x05 # 32-bit addressing enabled (AppleTalk remains active)
    open(path, "wb").write(p)
PY
./target/bloodmac --ram 36m --scsi "$hd" --pram "$dir/lc3-8bpp.pram" lc3-probe "$rom" 520000000 "$dir/sys753-8bpp.ppm"
check "$dir/sys753-8bpp.ppm" d649bf0546001117c4c8a83e9fd73db7e382a201e769497055dc6396205a29a3
./target/bloodmac --ram 36m --scsi "$hd" --pram "$dir/lc3-16bpp.pram" lc3-probe "$rom" 520000000 "$dir/sys753-16bpp.ppm"
check "$dir/sys753-16bpp.ppm" 4bcb5c8cd03ce2582f7f468a11bbad624978985b4785d628ff982dfb94543a9a
echo 'Verified LC III 36 MiB no-disk prompt and Mac OS 7.5.3 640x480 8bpp/16bpp Finder (Sonora + Ariel II + Egret)'
