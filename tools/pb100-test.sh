#!/bin/sh
# Macintosh PowerBook 100 boot regressions with unmodified 256 KiB ROM (96645F9C),
# 640x400 monochrome LCD, clean-room M50753 PMU v1 HLE, SuperDrive floppy, and SCSI.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh PowerBook 100.rom"}
flp=${2:-"$media/System 6.0.8 HD 1440K.img"}
hd=${3:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-pb100.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 62558d5faae58e1d6642a8b046f5ec432fe99073e018ac46597ec024b773b6a8
check "$flp" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac --model pb100 capture "$rom" 20000000 "$dir/nodisk"
check "$dir/nodisk.pbm" 611d79a828946066ea5ea9bda6f7d9c76a35e4cae07f33e66d175b503040f2e1
./target/bloodmac --model pb100 disk "$rom" "$flp" 90000000 "$dir/finder-608"
check "$dir/finder-608.pbm" f5c214cfec90581c4d95fef2c341bf6da3afe43ac8167173b64a2fd4cd924446
./target/bloodmac --model pb100 --scsi "$hd" capture "$rom" 90000000 "$dir/sys7"
check "$dir/sys7.pbm" 2b04adb799d0c5a78af279016ce72b99f535a0f17249215a2487c5e81831ac76
echo 'Verified PowerBook 100 640x400 no-disk prompt, 1.44MB System 6.0.8 Finder, and System 7.0.1 SCSI Finder (PMU v1)'
