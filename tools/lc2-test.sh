#!/bin/sh
# Macintosh LC II boot regressions with unmodified 512 KiB ROM, V8/Ariel 512x384 color video, and Egret ADB/PRAM.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
rom=${1:-"$media/Macintosh LC II.rom"}
disk=${2:-"$media/System 6.0.8 HD 1440K.img"}
hd=${3:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-lc2.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$rom" 18c3de07ca15cf66dfbaa5984aca34b48a2d7b4d0d8c7656f79533899ccec0a0
check "$disk" 6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e
check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
./target/bloodmac lc2-probe "$rom" 110000000 "$dir/nodisk.ppm"
check "$dir/nodisk.ppm" d4aac402acabba135a05cd8d3396d2a2867749f3b57412e3f56c30452e042b4f
./target/bloodmac lc2-probe "$rom" 160000000 "$dir/finder.ppm" "$disk"
check "$dir/finder.ppm" e8c62429e9ac94f46dddaacb36aea427b312fca5680645a88823aba413e0cdde
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/lc2.pram" lc2-probe "$rom" 240000000 "$dir/sys7-1bpp.ppm"
check "$dir/sys7-1bpp.ppm" 55b3527601eb36ae0546c87dcb27bfe935e3a618e9a2f4241b9c272931203938
python3 - "$dir/lc2.pram" "$dir/lc2-8bpp.pram" "$dir/lc2-16bpp.pram" <<'PY'
import sys
base = bytearray(open(sys.argv[1], "rb").read())
for path, mode in [(sys.argv[2], 0x83), (sys.argv[3], 0x84)]:
    p = bytearray(base)
    p[0x58] = mode
    open(path, "wb").write(p)
PY
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/lc2-8bpp.pram" lc2-probe "$rom" 240000000 "$dir/sys7-8bpp.ppm"
check "$dir/sys7-8bpp.ppm" 63edd9308ff548707ad2aee483038118469cdc6d2a02d506ea8cddadcfadbd9c
./target/bloodmac --ram 8m --scsi "$hd" --pram "$dir/lc2-16bpp.pram" lc2-probe "$rom" 240000000 "$dir/sys7-16bpp.ppm"
check "$dir/sys7-16bpp.ppm" b076853b99e867d24462f0036769a0e6f3bb4ab2d4a8015c8a6c64e9a30e3486
./target/bloodmac --monitor 13 --save-state "$dir/lc2-13.state" lc2-probe "$rom" 60000000 "$dir/s6-13-p1.ppm" "$disk"
./target/bloodmac --monitor 13 --load-state "$dir/lc2-13.state" lc2-probe "$rom" 60000000 "$dir/s6-13-p2.ppm" "$disk"
check "$dir/s6-13-p2.ppm" 7e526087d8248e054c37ef158d7fc0ca28ae61c3a93c5d9f671fa63358a24fcd
echo 'Verified LC II no-disk prompt, System 6.0.8 Finder (12" and 13" 640x480 + save-state), and 8 MiB System 7.0.1 1bpp/8bpp/16bpp Finder (V8/Ariel + Egret)'
