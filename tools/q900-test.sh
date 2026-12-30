#!/bin/sh
# Macintosh Quadra 900 boot regressions with unmodified 1 MiB ROM (420DBFF3),
# 68040 CPU/MMU/FPU, Dual 65C02 IOPs (SCC IOP + ISM/SWIM/ADB IOP), Caboose/Egret,
# DAFB 2 MiB built-in video, Dual NCR 53C96 ESP SCSI, EASC sound, and SONIC Ethernet.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh PowerBook 140-170.rom"}
hd753=${2:-"$media/System 7.5.3 HD.img"}
hd81=${3:-"$media/MacOS 8.1.dsk"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-q900.XXXXXXXX")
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
./target/bloodmac --ram 4m q900-probe "$rom" 85000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" 37e253c220a2c2c237fb59443fc953daff4df0d1fc5f9acd158c9f44a5a10a73
./target/bloodmac --ram 16m --scsi "$hd753" q900-probe "$rom" 115000000 "$dir/sys753.ppm"
check "$dir/sys753.ppm" d3e6a3d178d42606d51ea925bf79f67905e15b166e2e5ccd6172f6cf7f82bb76
if [ -f "$hd81" ]; then
    check "$hd81" c2a2cd3871fdf3fc8c7d4196d536806696bba82829c25d1ebf3b655156d5b1d3
    ./target/bloodmac --ram 32m --scsi "$hd81" q900-probe "$rom" 240000000 "$dir/os81.ppm"
    check "$dir/os81.ppm" 106ff048283eb0601efaa9b59955b4bcedcd1d97172cf55f4d894792dc0c76b5
fi
rom950=${4:-"$media/Macintosh Quadra 950.rom"}
if [ -f "$rom950" ]; then
    check "$rom950" 7c11d2fce3217df8c70aaa07faea8b9420db561e6414bd4b557a2e72141374a4
    ./target/bloodmac --ram 4m q950-probe "$rom950" 85000000 "$dir/q950-nodisk.ppm"
    check "$dir/q950-nodisk.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
    ./target/bloodmac --ram 16m --scsi "$hd753" q950-probe "$rom950" 115000000 "$dir/q950-sys753.ppm"
    check "$dir/q950-sys753.ppm" be4df9f9c1a83e2e9adbf56f95506a8b7477747bc314e8720fec846e5f0651be
    if [ -f "$hd81" ]; then
        ./target/bloodmac --ram 32m --scsi "$hd81" q950-probe "$rom950" 240000000 "$dir/q950-os81.ppm"
        check "$dir/q950-os81.ppm" 39c0b8bfddd84152d4c01a6ff8a63b8b5bd2c04519a341da548b445c7b0ecdf7
    fi
fi
echo 'Verified Macintosh Quadra 900/950 no-disk prompt, 16 MiB Mac OS 7.5.3 Finder, and 32 MiB Mac OS 8.1 Finder'
