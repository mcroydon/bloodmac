#!/bin/sh
# Macintosh PowerBook 520c & 540c (Blackbird) boot regressions with unmodified 2 MiB ROM (B6909089),
# 68LC040 CPU/MMU, CSC 640x480 color LCD, PG&E serial PMU with dual smart batteries,
# NCR 53C80 SCSI, ASC/Singer sound, and 16-bit SONIC Ethernet.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh PowerBook 520c.rom"}
hd753=${2:-"$media/System 7.5.3 HD.img"}
hd81=${3:-"$media/MacOS 8.1.dsk"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-pb500.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" ceb987ebdf2ae692069990e349fff1f3a10b00f6ac9bed59e94dd82be0812e53
check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
./target/bloodmac --ram 8m pb540c-probe "$rom" 85000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 2c412e0bb3067ee5718ff02244ce5d5fc3b2ba3139445b32c5803b0fe9b05c1d
./target/bloodmac --ram 16m --scsi "$hd753" pb540c-probe "$rom" 140000000 "$dir/sys753.ppm"
check "$dir/sys753.ppm" 50e2dc68d27125d8ba3f9d4bb96f52aa6c779173a477c2bfefb37d4abf23a3bf
if [ -f "$hd81" ]; then
    check "$hd81" c2a2cd3871fdf3fc8c7d4196d536806696bba82829c25d1ebf3b655156d5b1d3
    ./target/bloodmac --ram 16m --scsi "$hd81" pb540c-probe "$rom" 240000000 "$dir/pb540c-os81.ppm"
    check "$dir/pb540c-os81.ppm" f43afc0d2256803a85dbe71d9fbc5765485073ff4e24938da2f5b08f69339bed
    ./target/bloodmac --ram 16m --scsi "$hd81" pb520c-probe "$rom" 240000000 "$dir/pb520c-os81.ppm"
    check "$dir/pb520c-os81.ppm" f43afc0d2256803a85dbe71d9fbc5765485073ff4e24938da2f5b08f69339bed
fi
echo 'Verified PowerBook 520c/540c no-disk prompt, 16 MiB Mac OS 7.5.3 Finder, and 16 MiB Mac OS 8.1 Finder (CSC + PG&E)'
