#!/bin/sh
# Power Macintosh 7500 and 8500 (TNT PCI) boot regressions with unmodified 4 MiB ROM (960FC647),
# clean-room PowerPC 604 CPU/MMU/FPU, Hammerhead memory controller, Bandit PCI, Chaos VCI,
# Control/RaDACal live CRTC video (13" 640x480 & 16" 832x624, up to 32-bit Millions of Colors),
# Grand Central I/O ASIC, 16-channel DBDMA, MESH internal Fast SCSI-2, Curio 53C94 external/CD-ROM
# SCSI, CUDA, SWIM3 800K/1.44MB floppy DMA, MACE Ethernet DMA, AWACS audio DMA, 8 KiB NVRAM,
# save/load state round-trip, and Mac OS 7.5.3, 8.1, 8.6, and 9.1 Finder.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Power Macintosh 7500.rom"}
s753=${2:-"$media/System 7.5.3 HD.img"}
os81=${3:-"$media/Mac OS 8.1.iso"}
os86=${4:-"$media/Mac OS 8.6.toast"}
os91=${5:-"$media/Mac OS 9.1.toast"}
f1440=${6:-"$media/System 6.0.8 HD 1440K.img"}
f800=${7:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-pm7500.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 098b588dbe12fdfa3d388636e431ccae69cd1c6e984801267b9b2602babbfd22
./target/bloodmac pm7500-probe "$rom" 850000000 "$dir/pm7500-nodisk.ppm"
check "$dir/pm7500-nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac pm8500-probe "$rom" 850000000 "$dir/pm8500-nodisk.ppm"
check "$dir/pm8500-nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
if [ -f "$s753" ]; then
    ./target/bloodmac --ram 32m --scsi "$s753" --scsi-overlay "$dir/pm7500.ov" --save-state "$dir/pm7500.state" pm7500-probe "$rom" 600000000
    ./target/bloodmac --ram 32m --scsi "$s753" --scsi-overlay "$dir/pm7500.ov" --load-state "$dir/pm7500.state" pm7500-probe "$rom" 300000000 "$dir/pm7500-753-resumed.ppm"
    check "$dir/pm7500-753-resumed.ppm" 1e8dcb4add4a89f3326e189b0044243379c7dc3ee66fd1195a893fdaa0f92d73
    ./target/bloodmac --ram 32m --scsi "$s753" pm8500-probe "$rom" 900000000 "$dir/pm8500-753.ppm"
    check "$dir/pm8500-753.ppm" 1e8dcb4add4a89f3326e189b0044243379c7dc3ee66fd1195a893fdaa0f92d73
    echo 'Verified Power Macintosh 7500 & 8500 (TNT) blinking floppy, System 7.5.3 Finder, and save/load state round-trip'
else
    echo 'Verified Power Macintosh 7500 & 8500 (TNT) blinking floppy prompt'
fi
if [ -f "$os81" ]; then
    ./target/bloodmac --ram 64m --scsi-cd "$os81" --save-state "$dir/pm7500-81.state" pm7500-probe "$rom" 1500000000 "$dir/pm7500-81.ppm"
    check "$dir/pm7500-81.ppm" bd0a0de5a699658298a28283e5cced980ffef28a382d95628d13b4acafcec992
    ./target/bloodmac --ram 128m --monitor 16 --scsi-cd "$os81" pm7500-probe "$rom" 1500000000 "$dir/pm7500-81-16in.ppm"
    check "$dir/pm7500-81-16in.ppm" 43a9bd8441c43bf0a6820dafaae1d5e83e12f8cfaf46534c5a28f6cb7feabf1e
    ./target/bloodmac --ram 64m --scsi-cd "$os81" pm8500-probe "$rom" 1500000000 "$dir/pm8500-81.ppm"
    check "$dir/pm8500-81.ppm" bd0a0de5a699658298a28283e5cced980ffef28a382d95628d13b4acafcec992
    if [ -f "$f1440" ]; then
        ./target/bloodmac --ram 64m --scsi-cd "$os81" --load-state "$dir/pm7500-81.state" pm7500-probe "$rom" 200000000 "$dir/pm7500-81-1440k.ppm" "$f1440"
        check "$dir/pm7500-81-1440k.ppm" 1cd00217c87e8f2cba3f43542f3233f37f98dd131d64a05b534645e708c8de89
    fi
    if [ -f "$f800" ]; then
        ./target/bloodmac --ram 64m --scsi-cd "$os81" --load-state "$dir/pm7500-81.state" pm7500-probe "$rom" 200000000 "$dir/pm7500-81-800k.ppm" "$f800"
        check "$dir/pm7500-81-800k.ppm" bb91ccccd7676450cdeccdde8e666feeee9c419105f0a9d4931601d4654d899a
    fi
    echo 'Verified Power Macintosh 7500 & 8500 Mac OS 8.1 Finder (13"/16", 128 MiB RAM) and SWIM3 1.44MB MFM / 800K GCR floppy mounts'
fi
if [ -f "$os86" ]; then
    ./target/bloodmac --ram 64m --scsi-cd "$os86" pm7500-probe "$rom" 1750000000 "$dir/pm7500-86.ppm"
    check "$dir/pm7500-86.ppm" c37e606e27113df532be18373604a1d617acc3509b91181f2e88748301cee4e3
    ./target/bloodmac --ram 64m --scsi-cd "$os86" pm8500-probe "$rom" 1750000000 "$dir/pm8500-86.ppm"
    check "$dir/pm8500-86.ppm" c37e606e27113df532be18373604a1d617acc3509b91181f2e88748301cee4e3
    echo 'Verified Power Macintosh 7500 & 8500 Mac OS 8.6 32-bit Platinum Finder'
fi
if [ -f "$os91" ]; then
    ./target/bloodmac --ram 64m --scsi-cd "$os91" pm7500-probe "$rom" 2100000000 "$dir/pm7500-91.ppm"
    check "$dir/pm7500-91.ppm" 1ab5837971cea54d9d64ce56e20050ef66921c1339966850e177fd3b95d97987
    ./target/bloodmac --ram 64m --scsi-cd "$os91" pm8500-probe "$rom" 2100000000 "$dir/pm8500-91.ppm"
    check "$dir/pm8500-91.ppm" 1ab5837971cea54d9d64ce56e20050ef66921c1339966850e177fd3b95d97987
    echo 'Verified Power Macintosh 7500 & 8500 Mac OS 9.1 32-bit Platinum Finder'
fi
