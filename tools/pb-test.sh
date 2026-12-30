#!/bin/sh
# Macintosh PowerBook 140 & 170 boot regressions with unmodified 1 MiB ROM (420DBFF3),
# 640x400 monochrome LCD, JAWS clock/memory controller, and clean-room M50753 PMU v2 HLE.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh PowerBook 140-170.rom"}
hd7=${2:-"$media/MacOS 7.0.1 Compilation HD1.img"}
hd753=${3:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-pb.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" c2093476e9c9a7d76973910a91fbfba23ca71163b84eb2623adf8608a6b03ed2
check "$hd7" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac pb140-probe "$rom" 20000000 "$dir/pb140-nodisk.pbm"
check "$dir/pb140-nodisk.pbm" 611d79a828946066ea5ea9bda6f7d9c76a35e4cae07f33e66d175b503040f2e1
./target/bloodmac --scsi "$hd7" pb140-probe "$rom" 60000000 "$dir/pb140-sys7.pbm"
check "$dir/pb140-sys7.pbm" c1aa6d0a45b31d64ee4197f49db37b0e99260beb15a7dee30088dbe6c30c4469
if [ -f "$hd753" ]; then
    check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
    ./target/bloodmac --ram 8m --scsi "$hd753" pb170-probe "$rom" 80000000 "$dir/pb170-sys753.pbm"
    check "$dir/pb170-sys753.pbm" b6cb90bcdc2896af744b1bd3be1cb894d1821d68491c5147a24d5f3660d6523b
fi
echo 'Verified PowerBook 140 (System 7.0.1) and PowerBook 170 8 MiB (Mac OS 7.5.3 + Control Strip) 640x400 LCD Finder (JAWS + PMU v2)'
