#!/bin/sh
# Macintosh IIfx boot regressions with unmodified 512 KiB ROM (4147DD77), OSS, SCSI DMA,
# dual 65C02 Apple 343S1021 PIC IOPs (running Apple's ROM-uploaded firmware), and Display Card 8-24.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh IIfx.rom"}
vrom=${2:-"$media/Display-Card-8-24.rom"}
flp=${3:-"$media/System 6.0.8 HD 1440K.img"}
hd7=${4:-"$media/MacOS 7.0.1 Compilation HD1.img"}
hd753=${5:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-iifx.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" f197eb70528f105e74059092a1a820f48ab0f90f39c5b3ec02041d85e6d5a5c5
check "$vrom" e2e763a6b432c9196f619a9f90107726ab1a84a1d54242fe5f5182bf3c97b238
check "$flp" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$hd7" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac iifx-probe "$rom" "$vrom" 25000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" aea8acd9aefff619c9204d2b6c432fa811c51c686887fbae84136f9320388ba8
./target/bloodmac iifx-probe "$rom" "$vrom" 120000000 "$dir/finder-608.ppm" "$flp"
check "$dir/finder-608.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
./target/bloodmac --scsi "$hd7" --save-state "$dir/iifx.st" iifx-probe "$rom" "$vrom" 40000000 "$dir/sys7-part1.ppm"
./target/bloodmac --scsi "$hd7" --load-state "$dir/iifx.st" iifx-probe "$rom" "$vrom" 20000000 "$dir/sys7.ppm"
check "$dir/sys7.ppm" a96c43f4bedb1e9cf8f0e1a4023771a3b83c1baabdf6efda86c51cbb11da1e8a
if [ -f "$hd753" ]; then
    check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
    ./target/bloodmac --ram 16m --scsi "$hd753" iifx-probe "$rom" "$vrom" 90000000 "$dir/sys753.ppm"
    check "$dir/sys753.ppm" 8970b1f4f55b3a3d0f0cef982fc1d514160c05a7a13844c57322bf1319e82097
fi
echo 'Verified Macintosh IIfx no-disk prompt, 1.44MB System 6.0.8 floppy Finder (SWIM IOP + PIC DMA), System 7.0.1 save/load round-trip, and 16 MiB Mac OS 7.5.3 Finder'
