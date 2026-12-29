#!/bin/sh
# SCSI hard disk boot regressions (no floppy inserted) on Macintosh Plus and SE/30.
set -eu
media=${BLOODMAC_MEDIA:-"$HOME/Library/Caches/bloodmac"}
plus_rom=${1:-"$media/plus-v3.rom"}
se30_rom=${2:-"$media/Macintosh SE30.rom"}
se30_vrom=${3:-"$media/Macintosh SE30 video.rom"}
hfs_img=${4:-"$media/System Tools.img"}
dir=$(mktemp -d "${TMPDIR:-/tmp}/bloodmac-scsi.XXXXXXXX")
trap 'rm -rf "$dir"' EXIT
check() {
    actual=$(shasum -a 256 < "$1")
    if [ "${actual%% *}" != "$2" ]; then
        echo "$1: expected $2, got ${actual%% *}" >&2
        exit 1
    fi
}
check "$plus_rom" dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7
check "$se30_rom" 79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb
check "$se30_vrom" 8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409
check "$hfs_img" 0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1

python3 - "$hfs_img" "$dir/scsi.hda" <<'PY'
import struct, sys
hfs = open(sys.argv[1], "rb").read()
HFS_START = 64
HFS_BLOCKS = len(hfs) // 512
TOTAL_BLOCKS = HFS_START + HFS_BLOCKS

class Asm:
    def __init__(self):
        self.buf = bytearray()
        self.labels = {}
        self.fixups = []
    def label(self, name): self.labels[name] = len(self.buf)
    def w(self, *words):
        for x in words: self.buf += struct.pack(">H", x & 0xffff)
    def b(self, data):
        self.buf += data
        if len(self.buf) & 1: self.buf.append(0)
    def rel16(self, label, base=None):
        pos = len(self.buf)
        self.w(0)
        self.fixups.append((pos, label, pos if base is None else base))
    def finish(self):
        for pos, label, base in self.fixups:
            delta = self.labels[label] - base
            struct.pack_into(">h", self.buf, pos, delta)
        return bytes(self.buf)

a = Asm()
a.w(0x48e7, 0xfffe)
a.w(0x49fa); a.rel16("scsi_id")
a.w(0x3885, 0x70df, 0x9045, 0x3c00, 0xa03d)
a.w(0x3206, 0x4641, 0xe549, 0x2078, 0x011c, 0x2070, 0x1000, 0xa029, 0x2250)
a.w(0x41fa); a.rel16("drvr_hdr")
a.w(0x2288, 0x337c, 0x4f20, 0x0004, 0x3346, 0x0018)
a.w(0x7018, 0xa71e, 0x20bc, 0x0008, 0x0000, 0x5888)
a.w(0x317c, 0x0001, 0x0004, 0x317c, HFS_BLOCKS & 0xffff, 0x000c, 0x317c, (HFS_BLOCKS >> 16) & 0xffff, 0x000e)
a.w(0x7008, 0x4840, 0x3006, 0xa04e, 0x4cdf, 0x7fff, 0x4e75)
a.label("scsi_id"); a.w(0)
a.label("drvr_hdr")
hb = len(a.buf)
a.w(0x4f00, 0, 0, 0)
a.rel16("drvr_open", hb); a.rel16("drvr_prime", hb); a.rel16("drvr_ctl", hb)
a.rel16("drvr_status", hb); a.rel16("drvr_close", hb)
a.b(b"\x0a.BloodSCSI")
a.label("drvr_open"); a.label("drvr_close"); a.w(0x7000, 0x4e75)
a.label("drvr_prime")
a.w(0x48e7, 0x1f38, 0x2448, 0x2649, 0x262a, 0x0024, 0x42aa, 0x0028, 0x2803, 0x4a84)
a.w(0x6700); a.rel16("prime_ok")
a.w(0x7e09, 0xeeb4, 0x2a2b, 0x0010, 0xeeb5, 0x0685, 0x0000, HFS_START, 0x1c2a, 0x0007, 0x9efc, 0x0020)
a.w(0x426f, 0x0000, 0x426f, 0x0006, 0x426f, 0x0008)
a.w(0x1e3c, 0x0028, 0x0c06, 0x0003, 0x6604, 0x1e3c, 0x002a)
a.w(0x1f47, 0x0000, 0x2f45, 0x0002, 0x1f44, 0x0008, 0xe04c, 0x1f44, 0x0007)
a.w(0x3f7c, 0x0001, 0x000c, 0x2f6a, 0x0020, 0x000e, 0x2f43, 0x0012)
a.w(0x3f7c, 0x0007, 0x0016, 0x42af, 0x0018, 0x42af, 0x001c)
a.w(0x554f, 0x3f3c, 0x0001, 0xa815, 0x301f, 0x6600); a.rel16("prime_err_sp")
a.w(0x554f, 0x3f3a); a.rel16("scsi_id")
a.w(0x3f3c, 0x0002, 0xa815, 0x301f, 0x6600); a.rel16("prime_err_sp")
a.w(0x204f, 0x554f, 0x2f08, 0x3f3c, 0x000a, 0x3f3c, 0x0003, 0xa815, 0x301f, 0x6600); a.rel16("prime_complete")
a.w(0x41ef, 0x000c, 0x554f, 0x2f08, 0x0c06, 0x0003, 0x6706, 0x3f3c, 0x0005, 0x6004, 0x3f3c, 0x0006, 0xa815, 0x301f)
a.label("prime_complete")
a.w(0x41ef, 0x0000, 0x43ef, 0x0002, 0x554f, 0x2f08, 0x2f09, 0x2f3c, 0x0000, 0x012c, 0x3f3c, 0x0004, 0xa815, 0x301f)
a.w(0xdefc, 0x0020, 0x4a40, 0x6600); a.rel16("prime_done")
a.w(0x2543, 0x0028, 0xd7ab, 0x0010)
a.label("prime_ok"); a.w(0x7000)
a.label("prime_done"); a.w(0x204a, 0x224b, 0x4cdf, 0x1cf8, 0x2f38, 0x08fc, 0x4e75)
a.label("prime_err_sp"); a.w(0xdefc, 0x0020, 0x303c, 0xffec, 0x6000); a.rel16("prime_done")
a.label("drvr_ctl")
a.w(0x3028, 0x001a, 0x0c40, 0x0001, 0x6700); a.rel16("ctl_rts")
a.w(0x0c40, 0x0005, 0x6700); a.rel16("ctl_ok")
a.w(0x0c40, 0x0006, 0x6700); a.rel16("ctl_ok")
a.w(0x0c40, 0x0017, 0x6600); a.rel16("ctl_err")
a.w(0x217c, 0x0000, 0x0401, 0x001c)
a.label("ctl_ok"); a.w(0x7000, 0x2f38, 0x08fc, 0x4e75)
a.label("ctl_rts"); a.w(0x7000, 0x4e75)
a.label("ctl_err"); a.w(0x303c, 0xffef, 0x2f38, 0x08fc, 0x4e75)
a.label("drvr_status")
a.w(0x3028, 0x001a, 0x0c40, 0x0008, 0x6600); a.rel16("stat_err")
a.w(0x4268, 0x001c, 0x117c, 0x0000, 0x001e, 0x117c, 0x0008, 0x001f, 0x117c, 0x0001, 0x0020, 0x117c, 0x0000, 0x0021)
a.w(0x7000, 0x2f38, 0x08fc, 0x4e75)
a.label("stat_err"); a.w(0x303c, 0xffee, 0x2f38, 0x08fc, 0x4e75)

driver = a.finish()
img = bytearray(TOTAL_BLOCKS * 512)
struct.pack_into(">2sHIHHIH", img, 0, b"ER", 512, TOTAL_BLOCKS, 1, 1, 0, 1)
struct.pack_into(">IHH", img, 18, 16, 2, 1)
def put_pm(blk, total_pms, start, count, name, ptype, status):
    off = blk * 512
    struct.pack_into(">2sHIII", img, off, b"PM", 0, total_pms, start, count)
    img[off+16:off+16+len(name)] = name
    img[off+48:off+48+len(ptype)] = ptype
    struct.pack_into(">III", img, off+80, 0, count, status)
put_pm(1, 3, 1, 15, b"Apple", b"Apple_partition_map", 0x37)
put_pm(2, 3, 16, 2, b"BloodSCSI", b"Apple_Driver", 0x7f)
put_pm(3, 3, HFS_START, HFS_BLOCKS, b"Macintosh HD", b"Apple_HFS", 0x37)
img[16*512:16*512+len(driver)] = driver
img[HFS_START*512:HFS_START*512+len(hfs)] = hfs
open(sys.argv[2], "wb").write(img)
PY

./target/bloodmac --scsi "$dir/scsi.hda" capture "$plus_rom" 45000000 "$dir/plus"
check "$dir/plus.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2
./target/bloodmac --scsi "$dir/scsi.hda" se30-probe "$se30_rom" "$se30_vrom" 110000000 "$dir/se30.pbm"
check "$dir/se30.pbm" e7ea4fe46cb8b12cfd2b72058067a8450ba6f818110c70926dbdd6a65c9763b2
echo 'Verified Macintosh Plus and SE/30 Finder boot directly from SCSI disk (no floppy)'
