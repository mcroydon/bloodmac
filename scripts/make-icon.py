#!/usr/bin/env python3
"""Generate a clean-room macOS Bloodmac.icns icon using Python stdlib + iconutil."""
import argparse
import math
from pathlib import Path
import struct
import subprocess
import tempfile
import zlib


def encode_png(width: int, height: int, rgba: bytearray) -> bytes:
    stride = width * 4
    raw = bytearray((stride + 1) * height)
    for y in range(height):
        raw[y * (stride + 1)] = 0
        raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)] = rgba[y * stride:(y + 1) * stride]

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(bytes(raw), level=6))
        + chunk(b"IEND", b"")
    )


def clamp01(v: float) -> float:
    return 0.0 if v < 0.0 else (1.0 if v > 1.0 else v)


def blend_pixel(buf: bytearray, idx: int, r: float, g: float, b: float, a: float) -> None:
    if a <= 0.0:
        return
    if a >= 0.999:
        buf[idx] = int(r + 0.5)
        buf[idx + 1] = int(g + 0.5)
        buf[idx + 2] = int(b + 0.5)
        buf[idx + 3] = 255
        return
    da = buf[idx + 3] / 255.0
    out_a = a + da * (1.0 - a)
    if out_a <= 1e-6:
        return
    inv = da * (1.0 - a)
    buf[idx] = int((r * a + buf[idx] * inv) / out_a + 0.5)
    buf[idx + 1] = int((g * a + buf[idx + 1] * inv) / out_a + 0.5)
    buf[idx + 2] = int((b * a + buf[idx + 2] * inv) / out_a + 0.5)
    buf[idx + 3] = int(out_a * 255.0 + 0.5)


def sdf_rrect(px: float, py: float, cx: float, cy: float, hx: float, hy: float, r: float) -> float:
    qx = abs(px - cx) - (hx - r)
    qy = abs(py - cy) - (hy - r)
    ox = qx if qx > 0.0 else 0.0
    oy = qy if qy > 0.0 else 0.0
    return math.hypot(ox, oy) + min(max(qx, qy), 0.0) - r


def fill_rrect(buf: bytearray, size: int, x0: float, y0: float, x1: float, y1: float, r: float,
               top_rgb: tuple, bot_rgb: tuple, alpha: float = 1.0) -> None:
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    hx, hy = (x1 - x0) * 0.5, (y1 - y0) * 0.5
    iy0 = max(0, int(math.floor(y0 - 2)))
    iy1 = min(size, int(math.ceil(y1 + 2)))
    ix0 = max(0, int(math.floor(x0 - 2)))
    ix1 = min(size, int(math.ceil(x1 + 2)))
    span_y = max(1.0, y1 - y0)
    for y in range(iy0, iy1):
        py = y + 0.5
        t = clamp01((py - y0) / span_y)
        cr = top_rgb[0] + (bot_rgb[0] - top_rgb[0]) * t
        cg = top_rgb[1] + (bot_rgb[1] - top_rgb[1]) * t
        cb = top_rgb[2] + (bot_rgb[2] - top_rgb[2]) * t
        row = y * size * 4
        # Fast interior span when away from rounded corners
        if alpha >= 0.999 and y0 + r + 1.0 <= py <= y1 - r - 1.0:
            fast_l = max(ix0, int(math.ceil(x0 + 1.5)))
            fast_r = min(ix1, int(math.floor(x1 - 1.5)))
            if fast_r > fast_l:
                pix = bytes((int(cr + 0.5), int(cg + 0.5), int(cb + 0.5), 255))
                buf[row + fast_l * 4:row + fast_r * 4] = pix * (fast_r - fast_l)
                for x in range(ix0, fast_l):
                    d = sdf_rrect(x + 0.5, py, cx, cy, hx, hy, r)
                    cov = clamp01(0.5 - d) * alpha
                    if cov > 0.0:
                        blend_pixel(buf, row + x * 4, cr, cg, cb, cov)
                for x in range(fast_r, ix1):
                    d = sdf_rrect(x + 0.5, py, cx, cy, hx, hy, r)
                    cov = clamp01(0.5 - d) * alpha
                    if cov > 0.0:
                        blend_pixel(buf, row + x * 4, cr, cg, cb, cov)
                continue
        for x in range(ix0, ix1):
            d = sdf_rrect(x + 0.5, py, cx, cy, hx, hy, r)
            cov = clamp01(0.5 - d) * alpha
            if cov > 0.0:
                blend_pixel(buf, row + x * 4, cr, cg, cb, cov)


def render_master(size: int = 512) -> bytearray:
    buf = bytearray(size * size * 4)
    s = size / 512.0

    # 1. Soft drop shadow beneath the macOS squircle
    cx, cy = 256.0 * s, 263.0 * s
    hx, hy, rad = 206.0 * s, 206.0 * s, 92.0 * s
    for y in range(int(40 * s), min(size, int(498 * s))):
        py = y + 0.5
        row = y * size * 4
        for x in range(int(36 * s), min(size, int(476 * s))):
            d = sdf_rrect(x + 0.5, py, cx, cy, hx, hy, rad)
            if d < 18.0 * s:
                a = 0.28 * clamp01(1.0 - max(0.0, d) / (18.0 * s)) ** 2
                blend_pixel(buf, row + x * 4, 8.0, 10.0, 16.0, a)

    # 2. macOS squircle backdrop: deep midnight graphite with subtle crimson glow
    sq_cx, sq_cy = 256.0 * s, 256.0 * s
    sq_h, sq_r = 206.0 * s, 92.0 * s
    for y in range(int(46 * s), min(size, int(466 * s))):
        py = y + 0.5
        t = clamp01((py - 50.0 * s) / (412.0 * s))
        row = y * size * 4
        for x in range(int(46 * s), min(size, int(466 * s))):
            px = x + 0.5
            d = sdf_rrect(px, py, sq_cx, sq_cy, sq_h, sq_h, sq_r)
            cov = clamp01(0.5 - d)
            if cov <= 0.0:
                continue
            # Base dark slate gradient + warm crimson halo behind the Mac
            dx = (px - 256.0 * s) / (230.0 * s)
            dy = (py - 230.0 * s) / (215.0 * s)
            glow = math.exp(-(dx * dx + dy * dy) * 2.1)
            r = 30.0 * (1.0 - t) + 18.0 * t + 74.0 * glow
            g = 34.0 * (1.0 - t) + 20.0 * t + 16.0 * glow
            b = 46.0 * (1.0 - t) + 28.0 * t + 26.0 * glow
            # Subtle inner rim highlight at the top edge
            if -3.0 * s < d < 0.0:
                rim = (1.0 - t) * 0.24
                r = min(255.0, r + 150.0 * rim)
                g = min(255.0, g + 155.0 * rim)
                b = min(255.0, b + 175.0 * rim)
            blend_pixel(buf, row + x * 4, r, g, b, cov)

    # 3. Soft shadow under the Compact Macintosh chassis
    fill_rrect(buf, size, 134 * s, 392 * s, 378 * s, 424 * s, 14 * s, (6, 8, 12), (6, 8, 12), 0.45)

    # 4. Compact Macintosh chassis (lower recessed pedestal + main platinum-beige body)
    fill_rrect(buf, size, 140 * s, 356 * s, 372 * s, 412 * s, 12 * s, (194, 186, 170), (168, 160, 144), 1.0)
    fill_rrect(buf, size, 130 * s, 96 * s, 382 * s, 372 * s, 22 * s, (238, 232, 219), (212, 204, 188), 1.0)
    # Subtle top-bezel highlight & bottom-edge bevel line
    fill_rrect(buf, size, 138 * s, 99 * s, 374 * s, 104 * s, 2 * s, (252, 249, 242), (252, 249, 242), 0.55)
    fill_rrect(buf, size, 138 * s, 366 * s, 374 * s, 372 * s, 2 * s, (170, 162, 146), (170, 162, 146), 0.65)

    # 5. Recessed CRT surround & glowing phosphor screen
    fill_rrect(buf, size, 152 * s, 120 * s, 360 * s, 286 * s, 14 * s, (168, 160, 146), (196, 188, 174), 1.0)
    fill_rrect(buf, size, 160 * s, 128 * s, 352 * s, 278 * s, 10 * s, (24, 34, 48), (16, 22, 32), 1.0)

    # Soft CRT center phosphor luminance + subtle glass reflection
    scr_x0, scr_y0, scr_x1, scr_y1 = 162.0 * s, 130.0 * s, 350.0 * s, 276.0 * s
    scx, scy = (scr_x0 + scr_x1) * 0.5, (scr_y0 + scr_y1) * 0.5
    shx, shy = (scr_x1 - scr_x0) * 0.5, (scr_y1 - scr_y0) * 0.5
    for y in range(int(scr_y0), int(scr_y1)):
        py = y + 0.5
        row = y * size * 4
        for x in range(int(scr_x0), int(scr_x1)):
            px = x + 0.5
            d = sdf_rrect(px, py, scx, scy, shx, shy, 8.0 * s)
            if d > 0.0:
                continue
            dx = (px - scx) / shx
            dy = (py - scy) / shy
            rad_glow = clamp01(1.0 - (dx * dx + dy * dy) * 0.72)
            blend_pixel(buf, row + x * 4, 155.0, 210.0, 250.0, 0.24 * rad_glow)
            if py < scr_y0 + 34.0 * s:
                gl = (1.0 - (py - scr_y0) / (34.0 * s)) * 0.14
                blend_pixel(buf, row + x * 4, 240.0, 248.0, 255.0, gl)

    # 6. Classic Happy Mac pixel-art face centered in the CRT (15x13 pixel grid)
    happy_mac = [
        "...............",
        "..###########..",
        ".#...........#.",
        ".#..##...##..#.",
        ".#..##...##..#.",
        ".#.....#.....#.",
        ".#.....#.....#.",
        ".#....##.....#.",
        ".#..#.....#..#.",
        ".#...#####...#.",
        ".#...........#.",
        "..###########..",
        "...............",
    ]
    cell = 8.0 * s
    gw = len(happy_mac[0]) * cell
    gh = len(happy_mac) * cell
    gx0 = scx - gw * 0.5
    gy0 = scy - gh * 0.5
    for ry, line in enumerate(happy_mac):
        for rx, ch in enumerate(line):
            if ch == "#":
                px0 = int(round(gx0 + rx * cell))
                py0 = int(round(gy0 + ry * cell))
                px1 = int(round(gx0 + (rx + 1) * cell))
                py1 = int(round(gy0 + (ry + 1) * cell))
                for y in range(max(0, py0), min(size, py1)):
                    t = clamp01((y - gy0) / gh)
                    cr = 242.0 * (1.0 - t) + 212.0 * t
                    cg = 250.0 * (1.0 - t) + 234.0 * t
                    cb = 255.0 * (1.0 - t) + 250.0 * t
                    row = y * size * 4
                    for x in range(max(0, px0), min(size, px1)):
                        blend_pixel(buf, row + x * 4, cr, cg, cb, 0.96)

    # 7. Iconic 3.5" floppy drive slot (right) and crimson Bloodmac emblem (left)
    fill_rrect(buf, size, 260 * s, 316 * s, 354 * s, 326 * s, 3.5 * s, (72, 68, 62), (48, 44, 40), 1.0)
    fill_rrect(buf, size, 290 * s, 312 * s, 324 * s, 330 * s, 4.0 * s, (64, 60, 54), (44, 40, 36), 1.0)
    fill_rrect(buf, size, 358 * s, 319 * s, 364 * s, 324 * s, 2.0 * s, (88, 82, 74), (62, 58, 52), 1.0)

    # Crimson Bloodmac badge on the lower-left bezel (classic Apple badge position)
    fill_rrect(buf, size, 158 * s, 311 * s, 184 * s, 337 * s, 6.0 * s, (218, 44, 62), (156, 20, 36), 1.0)
    fill_rrect(buf, size, 163 * s, 315 * s, 179 * s, 321 * s, 2.0 * s, (255, 164, 172), (242, 110, 124), 0.45)

    # 8. Keyboard port recess on lower pedestal
    fill_rrect(buf, size, 176 * s, 386 * s, 202 * s, 400 * s, 3.0 * s, (96, 90, 82), (68, 64, 58), 0.9)

    return buf


def build_icns(output_icns: Path, preview_png: Path | None) -> None:
    master_rgba = render_master(512)
    master_png = encode_png(512, 512, master_rgba)
    if preview_png is not None:
        preview_png.parent.mkdir(parents=True, exist_ok=True)
        preview_png.write_bytes(master_png)

    with tempfile.TemporaryDirectory(prefix="bloodmac-icon-") as tmp:
        tmp_dir = Path(tmp)
        src = tmp_dir / "master.png"
        src.write_bytes(master_png)
        sized: dict[int, bytes] = {}
        for px in (16, 32, 64, 128, 256, 512, 1024):
            if px == 512:
                sized[px] = master_png
            else:
                out = tmp_dir / f"icon_{px}.png"
                subprocess.run(
                    ["/usr/bin/sips", "-z", str(px), str(px), str(src), "--out", str(out)],
                    check=True,
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                sized[px] = out.read_bytes()

    # Standard macOS PNG-encoded ICNS entries (1x and 2x Retina sizes from 16pt to 512pt).
    entries = [
        (b"icp4", sized[16]),    # 16x16
        (b"ic11", sized[32]),    # 16x16@2x
        (b"icp5", sized[32]),    # 32x32
        (b"ic12", sized[64]),    # 32x32@2x
        (b"ic07", sized[128]),   # 128x128
        (b"ic13", sized[256]),   # 128x128@2x
        (b"ic08", sized[256]),   # 256x256
        (b"ic14", sized[512]),   # 256x256@2x
        (b"ic09", sized[512]),   # 512x512
        (b"ic10", sized[1024]),  # 512x512@2x
    ]
    body = bytearray()
    for tag, payload in entries:
        body += tag + struct.pack(">I", 8 + len(payload)) + payload
    icns = b"icns" + struct.pack(">I", 8 + len(body)) + bytes(body)
    output_icns.parent.mkdir(parents=True, exist_ok=True)
    output_icns.write_bytes(icns)


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Bloodmac.icns macOS app icon")
    parser.add_argument("output", help="Output .icns path")
    parser.add_argument("--preview", help="Optional path to also write a 512x512 PNG preview")
    args = parser.parse_args()
    preview = Path(args.preview) if args.preview else None
    build_icns(Path(args.output), preview)


if __name__ == "__main__":
    main()
