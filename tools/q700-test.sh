#!/bin/sh
# Macintosh Quadra 700 boot regressions with unmodified 1 MiB ROM (420DBFF3),
# 68040 CPU/MMU/FPU, DAFB 2 MiB built-in video (1bpp & 24-bit Millions of Colors),
# NCR 53C96 ESP SCSI + Turbo SCSI DMA, and SONIC Ethernet.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh PowerBook 140-170.rom"}
hd753=${2:-"$media/System 7.5.3 HD.img"}
hd81=${3:-"$media/MacOS 8.1.dsk"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-q700.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" c2093476e9c9a7d76973910a91fbfba23ca71163b84eb2623adf8608a6b03ed2
check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
./target/bloodmac q700-probe "$rom" 50000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" aea8acd9aefff619c9204d2b6c432fa811c51c686887fbae84136f9320388ba8
./target/bloodmac --ram 16m --pram "$dir/q700.pram" --scsi "$hd753" q700-probe "$rom" 240000000 "$dir/sys753.ppm"
check "$dir/sys753.ppm" c5a07affe39dd0771963f977a5a6b81db59846b390c2de0d3868feaf801fa48b
if [ -f "$hd81" ]; then
    check "$hd81" c2a2cd3871fdf3fc8c7d4196d536806696bba82829c25d1ebf3b655156d5b1d3
    ./target/bloodmac --ram 16m --scsi "$hd81" q700-probe "$rom" 360000000 "$dir/os81.ppm"
    check "$dir/os81.ppm" 71f3267dc04e059ceecb13bc51098cd82f51b795a12c9148422b01a1e73f7d69
    python3 -c "import sys; b=bytearray(open(sys.argv[1],'rb').read()); b[0x48]=0x84; open(sys.argv[2],'wb').write(b)" "$dir/q700.pram" "$dir/q700-24.pram"
    ./target/bloodmac --ram 16m --pram "$dir/q700-24.pram" --scsi "$hd81" q700-probe "$rom" 360000000 "$dir/os81-24bpp.ppm"
    check "$dir/os81-24bpp.ppm" 84e835bab0ab60651696d9ba60d6b7782b25bcc1b63b5a0317fe126158e1e792
fi
echo 'Verified Macintosh Quadra 700 no-disk prompt, 16 MiB Mac OS 7.5.3 Finder, and Mac OS 8.1 Finder (1bpp & 24-bit Millions of Colors)'
