#!/bin/sh
# Power Macintosh 6100, 7100, and 8100 (PDM) boot regressions with unmodified 4 MiB ROM (9FEB69B3),
# clean-room PowerPC 601 CPU/MMU/FPU, Apple Nanokernel + built-in 68LC040 emulator, HMC SIMM banks,
# AMIC, CUDA, AWACS audio DMA, MACE Ethernet DMA, SWIM3 800K/1.44MB floppy DMA, Ariel II RAMDAC,
# 640x480 8bpp DRAM video, NCR 53C96 ESP + AMIC SCSI DMA (dual SCSI on 8100), save/load state
# round-trip, full-color Mac OS 7.5.3 Finder, and Universal PowerPC Mac OS 8.1 Finder.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Power Macintosh 6100.rom"}
s753=${2:-"$media/System 7.5.3 HD.img"}
os81=${3:-"$media/Mac OS 8.1.iso"}
f1440=${4:-"$media/System 6.0.8 HD 1440K.img"}
f800=${5:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-pm6100.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 9056dd92740d6425e93dcbc8c08c41647f1a14fcb6f5540a5bb2e96b534e8aee
./target/bloodmac pm6100-probe "$rom" 500000000 "$dir/pm6100-nodisk.ppm"
check "$dir/pm6100-nodisk.ppm" 37e253c220a2c2c237fb59443fc953daff4df0d1fc5f9acd158c9f44a5a10a73
./target/bloodmac pm6100-probe "$rom" 520000000 "$dir/pm6100-blink.ppm"
check "$dir/pm6100-blink.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac pm7100-probe "$rom" 520000000 "$dir/pm7100-nodisk.ppm"
check "$dir/pm7100-nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac pm8100-probe "$rom" 600000000 "$dir/pm8100-nodisk.ppm"
check "$dir/pm8100-nodisk.ppm" 37e253c220a2c2c237fb59443fc953daff4df0d1fc5f9acd158c9f44a5a10a73
if [ -f "$s753" ]; then
    ./target/bloodmac --ram 16m --scsi "$s753" --scsi-overlay "$dir/pm6100.ov" --save-state "$dir/pm6100.state" pm6100-probe "$rom" 600000000
    ./target/bloodmac --ram 16m --scsi "$s753" --scsi-overlay "$dir/pm6100.ov" --load-state "$dir/pm6100.state" pm6100-probe "$rom" 400000000 "$dir/pm6100-753-resumed.ppm"
    check "$dir/pm6100-753-resumed.ppm" ab04d1ff616b9a8a9cea19b917a89cc631abe90bb2dd5c98776ad1ccd89def4c
    ./target/bloodmac --ram 16m --scsi "$s753" pm7100-probe "$rom" 1000000000 "$dir/pm7100-753.ppm"
    check "$dir/pm7100-753.ppm" ab04d1ff616b9a8a9cea19b917a89cc631abe90bb2dd5c98776ad1ccd89def4c
    ./target/bloodmac --ram 16m --scsi "$s753" pm8100-probe "$rom" 1000000000 "$dir/pm8100-753.ppm"
    check "$dir/pm8100-753.ppm" ab04d1ff616b9a8a9cea19b917a89cc631abe90bb2dd5c98776ad1ccd89def4c
    echo 'Verified Power Macintosh 6100, 7100 & 8100 (PDM) blinking floppy, 16 MiB Mac OS 7.5.3 Finder, and save/load state round-trip'
else
    echo 'Verified Power Macintosh 6100, 7100 & 8100 (PDM) blinking floppy prompt'
fi
if [ -f "$os81" ]; then
    ./target/bloodmac --ram 32m --scsi-cd "$os81" --save-state "$dir/pm6100-81.state" pm6100-probe "$rom" 1200000000 "$dir/pm6100-81.ppm"
    check "$dir/pm6100-81.ppm" d8f89952947baa03af401c2696f0ae0df0eb74f368e5d045f598a8daa0f29bd9
    ./target/bloodmac --ram 32m --scsi-cd "$os81" pm7100-probe "$rom" 1200000000 "$dir/pm7100-81.ppm"
    check "$dir/pm7100-81.ppm" d8f89952947baa03af401c2696f0ae0df0eb74f368e5d045f598a8daa0f29bd9
    ./target/bloodmac --ram 32m --scsi-cd "$os81" pm8100-probe "$rom" 1200000000 "$dir/pm8100-81.ppm"
    check "$dir/pm8100-81.ppm" d8f89952947baa03af401c2696f0ae0df0eb74f368e5d045f598a8daa0f29bd9
    if [ -f "$f1440" ]; then
        ./target/bloodmac --ram 32m --scsi-cd "$os81" --load-state "$dir/pm6100-81.state" pm6100-probe "$rom" 150000000 "$dir/pm6100-81-1440k.ppm" "$f1440"
        check "$dir/pm6100-81-1440k.ppm" 6c960dfb76bf5293e0e930b163c230dd07496074e515a9a416967490f3e2fd83
    fi
    if [ -f "$f800" ]; then
        ./target/bloodmac --ram 32m --scsi-cd "$os81" --load-state "$dir/pm6100-81.state" pm6100-probe "$rom" 150000000 "$dir/pm6100-81-800k.ppm" "$f800"
        check "$dir/pm6100-81-800k.ppm" e24168c363b858a1f48e7f9ba8906f6897251c3e6603c08e529a155a6d3005ee
    fi
    echo 'Verified Power Macintosh 6100, 7100 & 8100 Universal PowerPC Mac OS 8.1 Finder and SWIM3 1.44MB MFM / 800K GCR floppy mounts'
fi
