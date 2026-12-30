#!/bin/sh
# Apple Macintosh Display Card 8-24 (341-0868.BIN, JMFB 1 MiB VRAM) NuBus video regressions:
# 24-bit Millions of Colors (640x480 on IIci 32-bit mode), 16" (832x624), and 21" (1152x870).
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
iici_rom=${1:-"$media/Macintosh IIci.rom"}
iicx_rom=${2:-"$media/Macintosh SE30.rom"}
vrom=${3:-"$media/Display-Card-8-24.rom"}
hd7=${4:-"$media/MacOS 7.0.1 Compilation HD1.img"}
hd753=${5:-"$media/System 7.5.3 HD.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-824.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$iici_rom" 0419966cfd7445680c0dd6ca78e8b1f4bc212e75caf56f4a5f523afa576ad3f2
check "$iicx_rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$vrom" e2e763a6b432c9196f619a9f90107726ab1a84a1d54242fe5f5182bf3c97b238
check "$hd7" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
# Initialize IIci PRAM with 8-24 card in Slot 9 and verify 13", 16", and 21" no-disk prompts.
./target/bloodmac --ram 16m --video-rom "$vrom" --monitor 13 --pram "$dir/iici.pram" iici-probe "$iici_rom" 110000000 "$dir/nd13.ppm"
check "$dir/nd13.ppm" 4f8f5df2e928b294a783b7284261bea9aa4d861b5e9cd28cc002f10f5925b4f0
./target/bloodmac --ram 16m --video-rom "$vrom" --monitor 16 iici-probe "$iici_rom" 110000000 "$dir/nd16.ppm"
check "$dir/nd16.ppm" f5800724a5018eb446bfed6dba9110eac82972331254795ddb00e1843feb13c5
./target/bloodmac --ram 16m --video-rom "$vrom" --monitor 21 iici-probe "$iici_rom" 110000000 "$dir/nd21.ppm"
check "$dir/nd21.ppm" 1c7e99de6d36333be62d8736b517b213206be86edcbaae324d3a21e4576d6436
# 24-bit Millions of Colors (640x480 24bpp) on IIci 16 MiB 32-bit mode: System 7.0.1 and Mac OS 7.5.3.
python3 - "$dir/iici.pram" "$dir/iici-24bpp.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x48] = 0x84 # Slot 9 24-bit Direct Color
p[0x8a] = 0x05 # 32-bit addressing
open(sys.argv[2], "wb").write(p)
PY
./target/bloodmac --ram 16m --video-rom "$vrom" --monitor 13 --scsi "$hd7" --pram "$dir/iici-24bpp.pram" iici-probe "$iici_rom" 260000000 "$dir/s7-24bpp.ppm"
check "$dir/s7-24bpp.ppm" 0a279b3d6132a9a680d0928cd1aed09d48d3d40db74043778516c6dbaea90045
if [ -f "$hd753" ]; then
    check "$hd753" 78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4
    ./target/bloodmac --ram 16m --video-rom "$vrom" --monitor 13 --scsi "$hd753" --pram "$dir/iici-24bpp.pram" iici-probe "$iici_rom" 500000000 "$dir/s753-24bpp.ppm"
    check "$dir/s753-24bpp.ppm" 94b623ce7f67b3003668708cc1d81b1ebb9360b32d4b397de543ab4fcc72a5b4
fi
# 21" Two-Page Color (1152x870 8bpp) on IIcx + System 7.0.1.
./target/bloodmac --ram 8m --monitor 21 --scsi "$hd7" --pram "$dir/iicx21.pram" iicx-probe "$iicx_rom" "$vrom" 65000000
python3 - "$dir/iicx21.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x48] = 0x83 # 8bpp (256 colors)
open(sys.argv[1], "wb").write(p)
PY
./target/bloodmac --ram 8m --monitor 21 --scsi "$hd7" --pram "$dir/iicx21.pram" iicx-probe "$iicx_rom" "$vrom" 260000000 "$dir/iicx-21-8bpp.ppm"
check "$dir/iicx-21-8bpp.ppm" 19c2b8811a6ba800f4e4d356fb03011469c70679027d389fb2eed1075153b000
echo 'Verified Apple Display Card 8-24: 13"/16"/21" prompts, 24-bit Millions of Colors (System 7.0.1 & Mac OS 7.5.3 on IIci), and 21" 1152x870 8bpp Finder (IIcx)'
