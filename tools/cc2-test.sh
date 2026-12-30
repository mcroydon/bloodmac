#!/bin/sh
# Macintosh Color Classic II boot regressions with unmodified 1 MiB ROM (EDE66CBD),
# Sonora/Ardbeg ASIC, 768 KiB VRAM + Ariel II 512x384 8/16bpp video, CUDA, and 36 MiB RAM.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh Color Classic II.rom"}
hd=${2:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-cc2.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 054cb8b0352c32ddb9bf786338fafb32e5b488556b3e2efcb84bf4252c9692a2
check "$hd" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
./target/bloodmac --ram 36m --pram "$dir/cc2.pram" cc2-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 38ced128d51c26d87972608764e522895f18ef900601d41271ab5c0d3a54a7b0
python3 - "$dir/cc2.pram" "$dir/cc2-8bpp.pram" "$dir/cc2-16bpp.pram" <<'PY'
import sys
base = bytearray(open(sys.argv[1], "rb").read())
for path, mode in [(sys.argv[2], 0x83), (sys.argv[3], 0x84)]:
    p = bytearray(base)
    p[0x58] = mode # 8bpp (256 colors) or 16bpp (Thousands of Colors)
    p[0x8a] = 0x05 # 32-bit addressing enabled (AppleTalk remains active)
    open(path, "wb").write(p)
PY
./target/bloodmac --ram 36m --scsi "$hd" --pram "$dir/cc2-8bpp.pram" cc2-probe "$rom" 520000000 "$dir/sys753-8bpp.ppm"
check "$dir/sys753-8bpp.ppm" 6ad7430a6742a3e3e52229f8c331881c0180cac87cfa97172ab47b39d8b37850
./target/bloodmac --ram 36m --scsi "$hd" --pram "$dir/cc2-16bpp.pram" cc2-probe "$rom" 520000000 "$dir/sys753-16bpp.ppm"
check "$dir/sys753-16bpp.ppm" 0e8192f23cbba91995b6c060b9582586ffa2c91173a3625a6247da01e546112f
echo 'Verified Color Classic II 36 MiB no-disk prompt and Mac OS 7.5.3 512x384 8bpp/16bpp Finder (Sonora + Ariel II + CUDA)'
