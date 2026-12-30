#!/bin/sh
# System 7.0.1 regressions: configurable RAM, DC42 unwrapping, SCSI overlays,
# PRAM persistence, RBV/Toby 1/2/4/8bpp color depths, 32-bit addressing, and
# Finder boots across Plus, SE, Classic, SE/30, IIcx, IIci, and Classic II.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
hd=${1:-"$media/MacOS 7.0.1 Compilation HD1.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-sys7.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT

check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}

check "$hd" 90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139
check "$media/plus-v3.rom" dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7
check "$media/Macintosh SE.rom" 0dea05180e66fddb5f5577c89418de31b97e2d9dc6affe84871b031df8245487
check "$media/Macintosh Classic.rom" c1c47260bacac2473e21849925fbfdf48e5ab584aaef7c6d54569d0cb6b41cce
check "$media/Macintosh SE30.rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$media/Macintosh SE30 video.rom" 8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409
check "$media/Toby-Video.rom" 02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc
check "$media/Macintosh IIci.rom" 0419966cfd7445680c0dd6ca78e8b1f4bc212e75caf56f4a5f523afa576ad3f2
check "$media/Macintosh Classic II.rom" 5e27acb45173a87e9dfd2c2a411f7cf521ff3cc8bfab083963cf4757d6ca289c
check "$media/System Tools.img" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1

# 1. Disk Copy 4.2 (.image) unwrapping boots identically to raw 800K media.
python3 - "$media/System Tools.img" "$dir/tools.image" <<'PY'
import struct, sys
raw = open(sys.argv[1], "rb").read()
csum = 0
for i in range(0, len(raw), 2):
    csum = (csum + ((raw[i] << 8) | raw[i + 1])) & 0xFFFFFFFF
    csum = ((csum >> 1) | ((csum & 1) << 31)) & 0xFFFFFFFF
hdr = bytearray(84)
hdr[0:5] = b"\x04Test"
struct.pack_into(">I", hdr, 64, len(raw))
struct.pack_into(">I", hdr, 72, csum)
hdr[80:84] = bytes([0x01, 0x22, 0x01, 0x00])
open(sys.argv[2], "wb").write(hdr + raw)
PY
./target/bloodmac disk "$media/plus-v3.rom" "$dir/tools.image" 40000000 "$dir/dc42"
check "$dir/dc42.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2

# 2. Compact 68000 System 7.0.1 Finder (Plus 4m, SE, Classic).
finder_512=45feb0d3acdf8aa28bc7696c790553f7f480d1607239bb480aec392fe630fcb9
./target/bloodmac --model plus --ram 4m --scsi "$hd" capture "$media/plus-v3.rom" 180000000 "$dir/plus4m"
check "$dir/plus4m.pbm" "$finder_512"
./target/bloodmac --model se --scsi "$hd" capture "$media/Macintosh SE.rom" 180000000 "$dir/se"
check "$dir/se.pbm" "$finder_512"
./target/bloodmac --model classic --scsi "$hd" capture "$media/Macintosh Classic.rom" 180000000 "$dir/classic"
check "$dir/classic.pbm" "$finder_512"

# 3. SE/30 (8 MiB RAM) System 7.0.1 Finder.
./target/bloodmac --ram 8m --scsi "$hd" se30-probe "$media/Macintosh SE30.rom" "$media/Macintosh SE30 video.rom" 260000000 "$dir/se30-8m.pbm"
check "$dir/se30-8m.pbm" "$finder_512"

# 4. IIcx (Toby NuBus) System 7.0.1 1bpp + 8bpp 256-color Finder via PRAM.
finder_640_1bpp=a96c43f4bedb1e9cf8f0e1a4023771a3b83c1baabdf6efda86c51cbb11da1e8a
finder_640_8bpp=5a0dc2ee863a22ad4cf63c71ce079ebd94006c07e4eddfe36156c98af865090a
./target/bloodmac --scsi "$hd" --pram "$dir/iicx.pram" iicx-probe "$media/Macintosh SE30.rom" "$media/Toby-Video.rom" 260000000 "$dir/iicx-1bpp.ppm"
check "$dir/iicx-1bpp.ppm" "$finder_640_1bpp"
python3 - "$dir/iicx.pram" <<'PY'
import sys
p = bytearray(open(sys.argv[1], "rb").read())
p[0x48] = 0x83
open(sys.argv[1], "wb").write(p)
PY
./target/bloodmac --scsi "$hd" --pram "$dir/iicx.pram" iicx-probe "$media/Macintosh SE30.rom" "$media/Toby-Video.rom" 260000000 "$dir/iicx-8bpp.ppm"
check "$dir/iicx-8bpp.ppm" "$finder_640_8bpp"

# 5. IIci: cold boot, warm PRAM + SCSI overlay reboot, 4bpp/8bpp RBV color, and 16 MiB 32-bit addressing.
./target/bloodmac --scsi "$hd" --scsi-overlay "$dir/iici.bmov" --pram "$dir/iici.pram" iici-probe "$media/Macintosh IIci.rom" 240000000 "$dir/iici-1.ppm"
check "$dir/iici-1.ppm" "$finder_640_1bpp"
[ -s "$dir/iici.bmov" ] || { echo "Expected non-empty SCSI overlay" >&2; exit 1; }
./target/bloodmac --scsi "$hd" --scsi-overlay "$dir/iici.bmov" --pram "$dir/iici.pram" iici-probe "$media/Macintosh IIci.rom" 240000000 "$dir/iici-2.ppm"
check "$dir/iici-2.ppm" "$finder_640_1bpp"
python3 - "$dir/iici.pram" "$dir/iici-4bpp.pram" "$dir/iici-8bpp.pram" "$dir/iici-32bit.pram" <<'PY'
import sys
base = bytearray(open(sys.argv[1], "rb").read())
for path, mode, mm in [(sys.argv[2], 0x82, 0x00), (sys.argv[3], 0x83, 0x00), (sys.argv[4], 0x80, 0x05)]:
    p = bytearray(base)
    p[0x58] = mode
    p[0x8a] = mm
    open(path, "wb").write(p)
PY
./target/bloodmac --scsi "$hd" --pram "$dir/iici-4bpp.pram" iici-probe "$media/Macintosh IIci.rom" 240000000 "$dir/iici-4bpp.ppm"
check "$dir/iici-4bpp.ppm" 227d05dddac4129d8b5b7e38d2acb0d72aa951e68c4cc94c6ecda094ba18ea3a
./target/bloodmac --scsi "$hd" --pram "$dir/iici-8bpp.pram" iici-probe "$media/Macintosh IIci.rom" 240000000 "$dir/iici-8bpp.ppm"
check "$dir/iici-8bpp.ppm" "$finder_640_8bpp"
./target/bloodmac --ram 16m --scsi "$hd" --pram "$dir/iici-32bit.pram" iici-probe "$media/Macintosh IIci.rom" 260000000 "$dir/iici-32bit.ppm"
check "$dir/iici-32bit.ppm" "$finder_640_1bpp"

# 6. Classic II (6 MiB RAM) System 7.0.1 Finder + Egret PRAM persistence across reboot.
finder_c2=a64bd9dfb7113a9c94cc3f3da739c691cb62281c0ee3b0453fe8a2c433efe538
./target/bloodmac --ram 6m --scsi "$hd" --pram "$dir/c2.pram" classic2-probe "$media/Macintosh Classic II.rom" 260000000 "$dir/c2-1.pbm"
check "$dir/c2-1.pbm" "$finder_c2"
./target/bloodmac --ram 6m --scsi "$hd" --pram "$dir/c2.pram" classic2-probe "$media/Macintosh Classic II.rom" 260000000 "$dir/c2-2.pbm"
check "$dir/c2-2.pbm" "$finder_c2"

echo 'Verified System 7.0.1 Finder across Plus 4m, SE, Classic, SE/30 8m, IIcx (1/8bpp), IIci (1/4/8bpp, 16m 32-bit, PRAM + SCSI overlay), Classic II 6m, and DC42 unwrapping'
