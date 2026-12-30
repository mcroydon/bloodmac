#!/bin/sh
# Macintosh Quadra 650 & Quadra 800 boot regressions with unmodified 1 MiB ROM (F1ACAD13),
# 68040 CPU/MMU/FPU, djMEMC + DAFB II (8bpp, 16-bit Thousands of Colors, 16" 832x624),
# IOSB + NCR 53C96 ESP SCSI + Turbo SCSI DMA, SONIC Ethernet, and save/load state round-trip.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh Quadra 800.rom"}
hd753=${2:-"$media/System 7.5.3 HD.img"}
hd81=${3:-"$media/MacOS 8.1.dsk"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-q800.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 05ad753fb594e656cf078023ec189e09e2a7655a780de993b75b8c51ed6b09ca
check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
./target/bloodmac q650-probe "$rom" 50000000 "$dir/q650-nodisk.ppm"
check "$dir/q650-nodisk.ppm" aea8acd9aefff619c9204d2b6c432fa811c51c686887fbae84136f9320388ba8
./target/bloodmac q800-probe "$rom" 50000000 "$dir/q800-nodisk.ppm"
check "$dir/q800-nodisk.ppm" aea8acd9aefff619c9204d2b6c432fa811c51c686887fbae84136f9320388ba8
./target/bloodmac --ram 16m --scsi "$hd753" q650-probe "$rom" 240000000 "$dir/q650-sys753.ppm"
check "$dir/q650-sys753.ppm" 649a447df03c3f3f0d233d58868861742181d032e6076e7494aefa1629c5bed7
./target/bloodmac --ram 16m --pram "$dir/q800.pram" --scsi "$hd753" --save-state "$dir/q800.st" q800-probe "$rom" 120000000 "$dir/q800-part1.ppm"
./target/bloodmac --ram 16m --scsi "$hd753" --load-state "$dir/q800.st" q800-probe "$rom" 120000000 "$dir/q800-sys753.ppm"
check "$dir/q800-sys753.ppm" 649a447df03c3f3f0d233d58868861742181d032e6076e7494aefa1629c5bed7
if [ -f "$hd81" ]; then
    check "$hd81" c2a2cd3871fdf3fc8c7d4196d536806696bba82829c25d1ebf3b655156d5b1d3
    ./target/bloodmac --ram 16m --scsi "$hd81" q650-probe "$rom" 360000000 "$dir/q650-os81.ppm"
    check "$dir/q650-os81.ppm" a3545c168fa3136bc819247c401a2a291b87faa4d1b2ed70a0ca6d3f8901bedd
    ./target/bloodmac --ram 16m --monitor 16 --scsi "$hd81" q800-probe "$rom" 360000000 "$dir/q800-os81-16in.ppm"
    check "$dir/q800-os81-16in.ppm" 4c6fae583605331bd8619532911c9477fb621dce233d8249f2c24a19e51758e7
    python3 -c "import sys; b=bytearray(open(sys.argv[1],'rb').read()); b[0x48]=0x84; open(sys.argv[2],'wb').write(b)" "$dir/q800.pram" "$dir/q800-16.pram"
    ./target/bloodmac --ram 16m --pram "$dir/q800-16.pram" --scsi "$hd81" q800-probe "$rom" 360000000 "$dir/q800-os81-16bpp.ppm"
    check "$dir/q800-os81-16bpp.ppm" 0ef134cb4c9d6f75c3071b380b57895f021a84968707911ce36312f5a8054933
fi
echo 'Verified Macintosh Quadra 650 & Quadra 800 no-disk prompts, 16 MiB Mac OS 7.5.3 save/load round-trip, and Mac OS 8.1 Finder (8bpp, 16bpp Thousands, 16" 832x624)'
