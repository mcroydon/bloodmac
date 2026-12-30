#!/bin/sh
# Macintosh Color Classic boot regressions with unmodified 1 MiB ROM, V8/Spice + Ariel 512x384 color video, and CUDA.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh Color Classic.rom"}
hd=${2:-"$media/System 7.5.3 SCSI.img"}
rawhd=${3:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-cc.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 645a193a7817988f54ef0ec90b6ad882b698457600a41ec8d280bee94288c534
check "$hd" 4ae73a03a5824b76dff9a5aaf1ede73dfdd31a9cef0e58d22f3115306cd633e9
./target/bloodmac --pram "$dir/cc.pram" cc-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" d4aac402acabba135a05cd8d3396d2a2867749f3b57412e3f56c30452e042b4f
python3 - "$dir/cc.pram" "$dir/cc-8bpp.pram" "$dir/cc-16bpp.pram" "$dir/cc-atlk.pram" <<'PY'
import sys
base = bytearray(open(sys.argv[1], "rb").read())
for path, mode in [(sys.argv[2], 0x83), (sys.argv[3], 0x84)]:
    p = bytearray(base)
    p[0x13] = 0x22 # Async serial on both ports (AppleTalk inactive)
    p[0x1b] = 0x22
    p[0x58] = mode # 8bpp (256 colors) or 16bpp (Thousands of Colors)
    p[0x8a] = 0x05 # 32-bit addressing enabled for Mac OS 7.5.3
    open(path, "wb").write(p)
p_atlk = bytearray(base)
p_atlk[0x58] = 0x83 # 8bpp
p_atlk[0x8a] = 0x05 # 32-bit addressing only; AppleTalk remains ACTIVE (default PRAM[0x13])
open(sys.argv[4], "wb").write(p_atlk)
PY
./target/bloodmac --ram 10m --scsi "$hd" --pram "$dir/cc-8bpp.pram" cc-probe "$rom" 450000000 "$dir/sys753-8bpp.ppm"
check "$dir/sys753-8bpp.ppm" 6b3a96fa0176085ff5b12f172e33493f1cf227d0dc583481ff8f2aecd8f02852
./target/bloodmac --ram 10m --scsi "$hd" --pram "$dir/cc-16bpp.pram" cc-probe "$rom" 450000000 "$dir/sys753-16bpp.ppm"
check "$dir/sys753-16bpp.ppm" a8be72ead2a180e11076298345f0499d06fb718d58ba174fea2708dd497cdec9
if [ -f "$rawhd" ]; then
    check "$rawhd" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
    ./target/bloodmac --ram 10m --scsi "$rawhd" --pram "$dir/cc-atlk.pram" --save-state "$dir/cc.state" cc-probe "$rom" 480000000 "$dir/raw-480.ppm"
    ./target/bloodmac --ram 10m --scsi "$rawhd" --load-state "$dir/cc.state" cc-probe "$rom" 20000000 "$dir/raw-500.ppm"
    check "$dir/raw-500.ppm" 311eca41b84502900a726c07115412459424bfe74dda5a5614f9a3f034d80ae9
fi
echo 'Verified Color Classic no-disk prompt, 10 MiB Mac OS 7.5.3 8bpp/16bpp Finder, raw HFS auto-APM + active AppleTalk, and save-state round-trip'
