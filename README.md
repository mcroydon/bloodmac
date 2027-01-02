# Bloodmac

Bloodmac is an **experimental** classic Macintosh emulator written in
[Blood](https://blood-lang.org/), spanning **34 classic Macintosh models
(1984–1996)** across **Motorola 68000, 68020, 68030, 68040** and **PowerPC 601
& 604** architectures. Every machine boots unmodified Apple ROMs from
**System 1.0 through Mac OS 9.1** with zero ROM patches or Toolbox trap
replacements, paired with a native macOS GUI launcher, CoreAudio sound,
user-mode Ethernet NAT & AFP file sharing, host folder mounting, and bit-exact
snapshots.

For a more mature, daily-driver classic Mac emulator, try
[Infinite Mac](https://infinitemac.org/) in your browser or
[Snow](https://github.com/twvd/snow) on your desktop.

![Bloodmac Native macOS Machine Launcher showing 34 supported Macintosh models](docs/launcher.png)

### From 1984 to 2001: Oldest & Newest Systems Booted

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/mac128k-system10.png" alt="1984 Macintosh 128K running System 1.0 Finder" /><br />
      <strong>Macintosh 128K (1984) — System 1.0 / Finder 1.0</strong><br />
      <sub>8 MHz 68000 · 128 KiB RAM · 400K GCR floppy · 512×342 1-bit B&amp;W</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/pm8500-macos91.png" alt="1995 Power Macintosh 8500 running Mac OS 9.1 Platinum Finder" /><br />
      <strong>Power Macintosh 8500 (1995) — Mac OS 9.1 Finder</strong><br />
      <sub>PowerPC 604 · 64 MiB RAM · PCI Control/RaDACal 32-bit color · MESH &amp; Curio SCSI</sub>
    </td>
  </tr>
</table>

---

## Supported Machines (34 Models)

| Family | Package | Models | CPU / MMU / FPU | Video | Max RAM | Verified OS Range |
| --- | --- | --- | --- | --- | --- | --- |
| **Compact 68000 & PB 100** | `pkg/macplus` | 128K, 512K, 512Ke, Plus, SE, SE FDHD, Classic, PowerBook 100 | 68000 (cycle-accurate prefetch & bus arbitration) | 512×342 1-bit (640×400 LCD on PB 100) | 128 KiB – 8 MiB | System 1.0 – System 7.0.1 |
| **NuBus & Modular 68020/68030** | `pkg/mac30` | SE/30, Mac II, IIx, IIcx, IIci, IIsi, IIfx | 68020/68030 + 68851/68030 PMMU + 68881/68882 FPU | 512×342, Toby 8bpp, RBV/VDAC 8bpp, Display Card 8•24 24-bit | 16 – 128 MiB | System 6.0.5 – Mac OS 7.5.3 |
| **Entry & Color 68030 / PowerBooks** | `pkg/mac30` | Classic II, LC II, Color Classic, LC III, Color Classic II, PowerBook 140, PowerBook 170 | 68030 (+ 68882 on PB 170) | 512×342, 640×400 LCD, V8/Sonora + Ariel/Ariel II 16-bit | 6 – 36 MiB | System 6.0.8 – Mac OS 7.5.3 |
| **68040 Quadra & PowerBook 500** | `pkg/mac30` | Quadra 700, 650, 800, 900, 950; PowerBook 520c, 540c | 68040 / 68LC040 + 68040 MMU + FPU | DAFB 24-bit, DAFB II 16-bit, CSC 16-bit color LCD | 36 – 128 MiB | Mac OS 7.5.3 – Mac OS 8.1 |
| **NuBus Power Macintosh (PDM)** | `pkg/macppc` | Power Macintosh 6100, 7100, 8100 | PowerPC 601 + 601 BAT/HTAB MMU + IEEE-754 FPU | Ariel II + DRAM 16-bit (`640×480` / `832×624`) | 128 MiB | Mac OS 7.5.3 – Mac OS 8.1 |
| **PCI Power Macintosh (TNT)** | `pkg/macppc` | Power Macintosh 7500, 8500 | PowerPC 604 + split IBAT/DBAT MMU + IEEE-754 FPU | PCI Control + RaDACal 32-bit Millions (`640×480` / `832×624`) | 128 MiB | Mac OS 7.5.3 – **Mac OS 9.1** |

### Highlights & Architecture
- **Three capability-free (`caps: []`) hardware packages**: `pkg/macplus` (68000 compact Macs + PowerBook 100), `pkg/mac30` (68020/68030/68040 desktops, color compacts, Quadras, and PowerBooks), and `pkg/macppc` (PowerPC 601 PDM & PowerPC 604 TNT PCI Power Macs). `app/` owns the CLI, native Blood `pkg/ui` window & launcher, CoreAudio, and host I/O bridges.
- **Full-speed pure-Blood interpreter**: On Apple Silicon (`--release`), `pkg/macppc` sustains **107–117 MIPS** on Power Macintosh 7500/8500 (above real-time vs. a 100 MHz PowerPC 604) and **~139 MIPS** on Power Macintosh 6100/7100/8100 (~2.3× real-time vs. a 60 MHz PowerPC 601) — without a JIT.
- **Rich peripheral emulation**:
  - **Storage**: 400K/800K GCR & 1.44MB MFM floppies (IWM, SWIM, SWIM3 DMA, Disk Copy 4.2 `.image` unwrapping, runtime swaps, drag-and-drop), NCR 5380, NCR 53C96 ESP, Curio 53C94, and Apple MESH Fast SCSI-2 hard disks & CD-ROMs, a clean-room universal SCSI Manager 4.3 (`_SCSIAtomic`) + Classic 1.0 (`_SCSIDispatch`) driver for blank HFS hard disks (`create-hd` / `New 128 MB HD`) and `--share-dir` volumes from System 6 through Mac OS 9.1, non-destructive `.bmov` diff overlays (`--floppy-overlay`, `--scsi-overlay`), and zero-copy CD/disk mounting with live runtime CD-ROM swapping.
  - **Video**: 1-bit monochrome, NuBus Toby (8bpp), RBV/VDAC (8bpp), V8/Sonora Ariel/Ariel II (16bpp), Apple Display Card 8•24 (24bpp), DAFB/DAFB II (16/24bpp, up to 21" `1152×870`), PowerBook CSC color LCD (16bpp), and PCI Control/RaDACal live CRTC (32-bit Millions of Colors).
  - **Audio**: Native 16-bit 44.1 kHz stereo CoreAudio output driven by PowerPC AWACS 44.1 kHz stereo DBDMA/AMIC DMA, ASC/EASC stereo FIFO, and Compact VIA PWM sound (with smooth 2× interpolated upsampling).
  - **Input & System Controllers**: Full 128-key extended ADB keyboard (Forward Delete, Home/End, Page Up/Down, Help, numeric keypad, F1–F4, right modifiers), quadrature mouse/keyboard, ADB transceiver, Egret, CUDA, M50753 PMU v1/v2, PG&E dual smart-battery PMU, and clean-room dual 65C02 IOPs (IIfx, Quadra 900/950) running Apple's ROM-uploaded firmware.
  - **Networking & Host Sharing**: NuBus DP8390, SONIC DP83932C, and MACE Am79C940 Ethernet with zero-setup user-mode NAT (`--eth-nat`: ARP, DHCP, ICMP, UDP/DNS, TCP) plus built-in **AFP 2.2 over TCP** and in-memory HFS `"Bloodmac Share"` volume synthesis (`--share-dir`, unpacking MacBinary II/III, AppleDouble, and macOS resource forks).

---

## Detailed Model Notes

### Compact 68000 & PowerBook 100 (`pkg/macplus`)
- **Macintosh 128K & 512K** (`--model 128k` / `--model 512k`): original 64 KiB ROMs booting 400K System 1.0 and System 1.1 disks via PWM-controlled spindle (`tools/early-test.sh`).
- **Macintosh Plus & 512Ke** (`--model plus` / `--model 512ke`): 128 KiB v3 ROM booting 800K System 6.0.5 and (on Plus `--ram 4m`) System 7.0.1 over NCR 5380 SCSI (`tools/boot-test.sh`, `tools/model-test.sh`, `tools/scsi-test.sh`).
- **Macintosh SE, SE FDHD & Classic** (`--model se` / `--model se-fdhd` / `--model classic`): 256/512 KiB ROMs with ADB, SWIM 1.44MB MFM floppies, and SCSI System 7.0.1 (`tools/se-test.sh`, `tools/fdhd-test.sh`, `tools/classic-test.sh`).
- **Macintosh PowerBook 100** (`--model pb100`): 256 KiB ROM, 640×400 monochrome LCD, M50753 PMU v1 HLE, up to 8 MiB RAM, SWIM + SCSI (`tools/pb100-test.sh`).

### 68020, 68030 & 68040 Macs (`pkg/mac30`)
- **Macintosh SE/30** (`se30-play` / `se30-probe`): 512×342 slot-E monochrome, 800K/1.44MB System 6 & SCSI System 7.0.1 (`tools/se30-test.sh`).
- **Macintosh II, IIx & IIcx** (`mac2-play`, `iix-play`, `iicx-play`): 68020+68851+68881 (Mac II) and 68030+68882 (IIx/IIcx), NuBus Toby 640×480 8bpp or Display Card 8•24 24bpp, System 6.0.5–7.5.3 (`tools/mac2-test.sh`, `tools/iix-test.sh`, `tools/iicx-test.sh`).
- **Macintosh IIci & IIsi** (`iici-play`, `iisi-play`): built-in RBV + VDAC 640×480 color video, ASC FIFO audio, Egret on IIsi, optional NuBus Display Card 8•24 (`tools/iici-test.sh`, `tools/iisi-test.sh`, `tools/video824-test.sh`).
- **Macintosh Classic II, LC II & Color Classic** (`classic2-play`, `lc2-play`, `cc-play`): 68030 without FPU, Eagle/V8/Spice bus, Egret/CUDA, 512 KiB VRAM + Ariel 16bpp, up to 10 MiB RAM, System 6.0.8–Mac OS 7.5.3 (`tools/classic2-test.sh`, `tools/lc2-test.sh`, `tools/cc-test.sh`).
- **Macintosh LC III & Color Classic II** (`lc3-play`, `cc2-play`): 32-bit clean Sonora/Ardbeg ASIC, up to 36 MiB RAM, 768 KiB VRAM + Ariel II 16bpp, Mac OS 7.5.3 (`tools/lc3-test.sh`, `tools/cc2-test.sh`).
- **Macintosh PowerBook 140 & 170** (`pb140-play`, `pb170-play`): 640×400 monochrome LCD, JAWS controller, M50753 PMU v2 HLE, up to 8 MiB RAM, System 7.0.1 & Mac OS 7.5.3 with Control Strip (`tools/pb-test.sh`).
- **Macintosh IIfx** (`iifx-play`): 40 MHz 68030 + 68882, OSS interrupt controller, SCSI DMA, dual clean-room Rockwell 65C02 IOPs running ROM-uploaded SCC and SWIM/ADB firmware, up to 128 MiB RAM, Display Card 8•24 (`tools/iifx-test.sh`).
- **Macintosh Quadra 700, 650, 800, 900 & 950** (`q700-play`, `q650-play`, `q800-play`, `q900-play`, `q950-play`): 68040 CPU/MMU/FPU, DAFB (24-bit) / DAFB II (16-bit) up to 21" `1152×870`, dual 65C02 IOPs + dual ESP SCSI + EASC on 900/950, SONIC Ethernet, up to 128 MiB RAM, Mac OS 7.5.3 & Mac OS 8.1 Platinum (`tools/q700-test.sh`, `tools/q800-test.sh`, `tools/q900-test.sh`).
- **Macintosh PowerBook 520c & 540c (Blackbird)** (`pb520c-play`, `pb540c-play`): 68LC040, Apple CSC 640×480 16-bit color LCD, PG&E serial PMU with dual smart batteries, SONIC Ethernet, up to 36 MiB RAM, Mac OS 7.5.3 & 8.1 (`tools/pb500-test.sh`).

### PowerPC Macs (`pkg/macppc`)
- **Power Macintosh 6100, 7100 & 8100 (PDM)** (`pm6100-play`, `pm7100-play`, `pm8100-play`): clean-room PowerPC 601 running the unmodified 4 MiB PDM ROM (`9FEB69B3`) through Apple's Nanokernel and built-in 68LC040 emulator, HMC RAM up to 128 MiB, AMIC IRQ/DMA, CUDA, Ariel II DRAM video (`640×480` / `832×624` up to 16bpp), AWACS audio, MACE Ethernet, SWIM3 floppy DMA, ESP SCSI (dual SCSI on 8100), Mac OS 7.5.3 & Universal PowerPC Mac OS 8.1 (`tools/pm6100-test.sh`).
- **Power Macintosh 7500 & 8500 (TNT PCI)** (`pm7500-play`, `pm8500-play`): clean-room PowerPC 604 running the unmodified 4 MiB TNT ROM (`960FC647`), Hammerhead memory controller up to 128 MiB, Bandit PCI bridge, Chaos VCI bus, Control + RaDACal live CRTC video (4 MiB VRAM, 13"/16", up to 32-bit Millions of Colors), Grand Central I/O ASIC with 16-channel DBDMA, Apple MESH internal Fast SCSI-2 + Curio 53C94 external/CD-ROM SCSI, CUDA, SWIM3, MACE Ethernet, AWACS audio, 8 KiB NVRAM, `"BMST"` save/load snapshots, and Mac OS 7.5.3, 8.1, 8.6 & 9.1 Platinum Finder (`tools/pm7500-test.sh`).

---

## Quick Start & Interactive Macintosh

### Standalone `Bloodmac.app` (macOS Apple Silicon)

Download the latest **`Bloodmac-<version>-macos-arm64.dmg`** (or `.zip`) from
**GitHub Releases**, drag `Bloodmac.app` to `/Applications`, and double-click to
open the native 34-model Classic Macintosh Launcher. `Bloodmac.app` is
self-contained (zero third-party dynamic libraries), Developer ID signed,
notarized, and stapled for macOS Gatekeeper, registers `.rom`, `.dsk`, `.img`,
`.image`, `.hfv`, `.hda`, `.iso`, `.toast`, and `.cdr` file associations, and
saves screenshots to `~/Desktop` and quick snapshots under
`~/Library/Caches/bloodmac`.

### Building from Source

Use **Blood 0.0.30** on Apple Silicon with macOS 15+ and Apple Clang 17+ (or
upstream Clang 18+). `blood pkg fetch` installs locked dependencies before the
frozen build. If a newer launcher rejects the workspace pin, set
`BLOOD_TOOLCHAIN=0.0.30`.

```sh
blood pkg fetch
sh scripts/build.sh
./target/bloodmac launch
```

To build a standalone macOS `.app` bundle (plus optional `.zip` and `.dmg`
release archives with SHA-256 checksums, Developer ID signing, and notarization):

```sh
sh scripts/bundle-macos.sh            # creates ad-hoc signed target/Bloodmac.app
sh scripts/bundle-macos.sh --zip --dmg
sh scripts/release-macos.sh           # Developer ID sign, notarize, staple & upload to GitHub Release
```

Or double-click `play.command` on macOS. The **Native Machine Launcher**
auto-discovers ROMs and boot disks in `~/Library/Caches/bloodmac` (or
`$BLOODMAC_MEDIA`, or via the in-app **Choose Folder...** picker) across all 34
models, provides separate Hard Disk + Extra CD slots, a sparse blank HFS hard
disk creator (`20 MB`–`4 GB` size picker, using sparse APFS storage & demand-paged
64 KiB SCSI memory), and automatic per-disk **Writable HD Overlay** (`.bmov`)
persistence, and remembers your last-used machine, RAM, monitor, NAT, and
share-folder settings.

### Direct CLI Launch Examples

```sh
./target/bloodmac create-hd /path/to/Macintosh-HD.img 128
./target/bloodmac --model 128k play "/path/to/Macintosh 128K original.rom" "/path/to/System 1.0 400K.img"
./target/bloodmac --model 512k play "/path/to/Macintosh 512K original.rom" "/path/to/System 1.1 400K.img"
./target/bloodmac play /path/to/plus-v3.rom "/path/to/System Tools.img"
./target/bloodmac --model se-fdhd play /path/to/Macintosh-SE-FDHD.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac --model classic play "/path/to/Macintosh Classic.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac --model pb100 --scsi "/path/to/MacOS 7.0.1 Compilation HD1.img" play "/path/to/Macintosh PowerBook 100.rom"
./target/bloodmac se30-play /path/to/SE30.rom /path/to/SE30-video.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac mac2-play "/path/to/Macintosh II.rom" /path/to/Toby-Video.rom "/path/to/System Tools.img"
./target/bloodmac --ram 16m --video-rom /path/to/Display-Card-8-24.rom --monitor 13 --scsi "/path/to/System 7.5.3 HD.img" iici-play "/path/to/Macintosh IIci.rom"
./target/bloodmac --ram 10m --scsi "/path/to/System 7.5.3 SCSI.img" cc-play "/path/to/Macintosh Color Classic.rom"
./target/bloodmac --ram 36m --scsi "/path/to/System 7.5.3 HD.img" lc3-play "/path/to/Macintosh LC III.rom"
./target/bloodmac --ram 8m --scsi "/path/to/System 7.5.3 HD.img" pb170-play "/path/to/Macintosh PowerBook 140-170.rom"
./target/bloodmac --ram 16m --scsi "/path/to/System 7.5.3 HD.img" iifx-play "/path/to/Macintosh IIfx.rom" /path/to/Display-Card-8-24.rom
./target/bloodmac --ram 16m --monitor 16 --scsi "/path/to/MacOS 8.1.dsk" --eth-nat q800-play "/path/to/Macintosh Quadra 800.rom"
./target/bloodmac --ram 32m --scsi-cd "/path/to/Mac OS 8.1.iso" --eth-nat pm6100-play "/path/to/Power Macintosh 6100.rom"
./target/bloodmac --ram 64m --scsi /path/to/Macintosh-HD.img --scsi-overlay /path/to/Macintosh-HD.bmov --scsi-cd "/path/to/Mac OS 9.1.toast" --eth-nat pm8500-play "/path/to/Power Macintosh 7500.rom"
```

### Optional Device Flags

Pass any of these before the subcommand:

- `--ram 1m|2m|4m|6m|8m|10m|16m|32m|36m|64m|128m` — configurable RAM per model (up to 128 MiB on IIfx, Quadra 700/650/800/900/950, and all Power Macintosh models).
- `--video-rom PATH` — attach a 4 KiB Toby or 32 KiB Apple Display Card 8•24 ROM in NuBus Slot 9 (Mac II/IIx/IIcx/IIci/IIsi/IIfx).
- `--monitor 12|13|16|21` — monitor sense selection (12" `512×384`, 13" `640×480`, 16" `832×624`, 21" `1152×870`).
- `--state PATH` / `--save-state PATH` / `--load-state PATH` — instant bit-exact machine snapshots (`"BMST"`).
- `--pram PATH` — persistent 256-byte PRAM.
- `--floppy-overlay PATH` / `--swap-floppy PATH` — non-destructive writable GCR/MFM sector diff overlay and repeatable runtime floppy swap (`F12`, `Cmd+Opt+E`, or guest eject).
- `--scsi PATH` / `--scsi-id N:PATH` / `--scsi-overlay PATH` — SCSI hard disks (raw unpartitioned HFS `.dsk`/`.img` volumes are auto-wrapped in memory with an Apple Partition Map and clean-room MIT 68000 SCSI driver — using a universal SCSI Manager 4.3 `_SCSIAtomic` + Classic 1.0 `_SCSIDispatch` fallback driver on blank/non-bootable HFS volumes so they mount natively across all 34 Macs through Mac OS 9.1 MESH) plus non-destructive 512-byte `.bmov` diff overlays.
- `--scsi-cd PATH` / `--scsi-cd-id N:PATH` — SCSI CD-ROM target (default ID 3; `.iso` / `.toast` / raw HFS).
- `--share-dir DIR` — synthesize an in-memory `"Bloodmac Share"` HFS SCSI volume (and expose the folder over AFP 2.2 when combined with `--eth-nat`), unpacking MacBinary II/III `.bin`, AppleDouble `._`, and macOS native resource forks.
- `--serial-loopback` / `--serial-pty` / `--serial-tcp PORT` — Z8530 SCC Modem port bridges.
- `--ethernet` / `--eth-udp LOCAL:REMOTE` / `--eth-nat` — Ethernet with optional UDP bridge or zero-setup user-mode NAT router (`10.0.2.15/24`, gateway `10.0.2.2`, DNS `10.0.2.3`, ICMP/UDP/TCP + AFP 2.2 — no root or tun/tap required).

### Interactive Window Controls

The resizable window uses `ui.Window`, `ui.Scene`, and a live RGBA surface with
a 36-point macOS toolbar strip:
- **Pause / Resume**: `F6` or `Cmd+Shift+P`
- **Turbo / Real-time**: `F7` or `Cmd+Shift+T` (boot runs accelerated automatically, then switches to real-time pacing — 60 MIPS on PowerPC — with live 16-bit 44.1 kHz stereo CoreAudio output)
- **Quick Save / Restore Snapshot**: `F5` / `F9`
- **Screenshot (`.ppm`/`.pbm`)**: `F8` or `Cmd+Shift+S`
- **Clipboard ASCII Paste**: `F11` or `Cmd+Shift+V`
- **Hard Reset**: `Cmd+Shift+R` (preserves PRAM and mounted disks)
- **Live Media Mounting**: click **`Floppy…`** or **`CD…`** in the toolbar, or drag-and-drop any raw / Disk Copy 4.2 (`.image`) floppy or `.iso`/`.toast`/`.cdr` CD-ROM directly onto the window to mount it immediately

Host mouse motion feeds SCC/VIA quadrature on early Macs and ADB / Egret / CUDA /
PMU / PG&E / IOP ADB on later models, compensating for guest cursor acceleration
while `app/cursor.m` hides the host cursor over the active Mac display.

---

## Testing & Verification

From this directory, run the Blood checks and test suites sequentially:

```sh
blood --frozen check
blood --frozen lint --dead
blood --frozen test --release
sh scripts/build.sh
sh scripts/bundle-macos.sh --skip-build
python3 scripts/source.py
./target/bloodmac
./target/bloodmac bench
python3 tools/conformance.py
```

### Bit-Exact ROM Boot Regression Suites

Each script verifies SHA-256 hashes of input ROMs/disks and compares deterministic
PBM/PPM framebuffer captures at pinned instruction counts:

```sh
sh tools/boot-test.sh          # Macintosh Plus (nodisk, Welcome, Finder)
sh tools/model-test.sh         # Macintosh 512Ke
sh tools/early-test.sh         # Macintosh 128K & 512K (System 1.1)
sh tools/se-test.sh            # Macintosh SE
sh tools/fdhd-test.sh          # Macintosh SE FDHD (800K & 1.44MB)
sh tools/classic-test.sh       # Macintosh Classic
sh tools/pb100-test.sh         # Macintosh PowerBook 100
sh tools/se30-test.sh          # Macintosh SE/30
sh tools/mac2-test.sh          # Macintosh II (68020 + 68851 + 68881 + Toby)
sh tools/iicx-test.sh          # Macintosh IIcx
sh tools/iix-test.sh           # Macintosh IIx
sh tools/iici-test.sh          # Macintosh IIci (RBV + VDAC)
sh tools/iisi-test.sh          # Macintosh IIsi (Egret)
sh tools/classic2-test.sh      # Macintosh Classic II
sh tools/lc2-test.sh           # Macintosh LC II (Ariel 16bpp)
sh tools/cc-test.sh            # Macintosh Color Classic (CUDA, Mac OS 7.5.3)
sh tools/lc3-test.sh           # Macintosh LC III (Sonora 36 MiB, Mac OS 7.5.3)
sh tools/cc2-test.sh           # Macintosh Color Classic II (36 MiB, Mac OS 7.5.3)
sh tools/pb-test.sh            # Macintosh PowerBook 140 & 170 (PMU v2)
sh tools/iifx-test.sh          # Macintosh IIfx (Dual 65C02 IOPs, 128 MiB)
sh tools/q700-test.sh          # Macintosh Quadra 700 (68040, DAFB 24-bit, Mac OS 8.1)
sh tools/q800-test.sh          # Macintosh Quadra 650 & 800 (DAFB II, Mac OS 8.1)
sh tools/q900-test.sh          # Macintosh Quadra 900 & 950 (Dual IOPs, Dual ESP, Mac OS 8.1)
sh tools/pb500-test.sh         # Macintosh PowerBook 520c & 540c (CSC 16bpp, PG&E, Mac OS 8.1)
sh tools/pm6100-test.sh        # Power Macintosh 6100, 7100 & 8100 (PowerPC 601, Mac OS 7.5.3 & 8.1)
sh tools/pm7500-test.sh        # Power Macintosh 7500 & 8500 (PowerPC 604, Mac OS 7.5.3, 8.1, 8.6 & 9.1)
sh tools/video824-test.sh      # Apple Display Card 8•24 (24-bit Direct Color, 13"/16"/21")
sh tools/scsi-test.sh          # NCR 5380 SCSI boot (Plus & SE/30)
sh tools/sys7-test.sh          # System 7.0.1 SCSI, overlays, PRAM, DC42 across 7 models
sh tools/ui-test.sh            # Live macOS window mouse/keyboard UI check (BLOODMAC_MODEL=...)
```

### What Is Tested
- **135 unit tests** (`blood --frozen test --release`) across `pkg/macplus`, `pkg/mac30`, `pkg/macppc`, and `app/` covering 68000/68020/68030/68040 & PowerPC 601/604 ISA/FPU/MMU conformance, PMMU/BAT/HTAB translation, VIA/SCC/IWM/SWIM/SWIM3, NCR 5380/53C96/Curio/MESH SCSI & SCSI Manager 4.3 APM wrapping, DBDMA, MACE/SONIC/DP8390 Ethernet, end-to-end TNT MACE DBDMA + NAT + AFP 2.2, HFS synthesis, save-state round-trips, and Launcher config parsing.
- **317,500 Motorola 68000 SingleStepTests vectors** (`python3 tools/conformance.py`): downloads SHA-256-pinned [SingleStepTests/m68000](https://github.com/SingleStepTests/m68000/tree/64b253116a3de04aaac4346c43680960dc9b67e5) fixtures (MIT, © 2024 SingleStepTests) into `~/.cache/bloodmac` and checks every register, prefetch word, memory write, clock count, and ordered bus transfer across 127 files.
- **Compact Mac bus timing** (`pkg/macplus`): 28 blank + 342 active lines × 352 CPU clocks/line with interleaved 4-clock video/CPU RAM arbitration, lazy HBlank sound/VIA PB6 sampling, and 10-clock VPA E-clock alignment (drawing on [Snow](https://github.com/twvd/snow)'s compact bus & floppy models, MIT; see [LICENSE](LICENSE)). 68020/68030/68040/PowerPC instruction timing is approximate.

---

## Development

- `pkg/macplus` — 68000 compact Macs (128K through Classic) & PowerBook 100 (`caps: []`).
- `pkg/mac30` — 68020, 68030, and 68040 Macs (SE/30, Mac II family, LC/Color Classic, IIfx, PowerBook 140/170/520c/540c, Quadra 650–950) (`caps: []`).
- `pkg/macppc` — PowerPC 601 (PDM 6100/7100/8100) and PowerPC 604 (TNT PCI 7500/8500) (`caps: []`).
- `app/` — CLI, native Blood `pkg/ui` window & Launcher, CoreAudio, NAT/AFP, and conformance runner.

See [BACKLOG.md](BACKLOG.md) for upcoming work, [ROADMAP.md](ROADMAP.md) for
completed milestones, and [CHANGELOG.md](CHANGELOG.md) for release notes.

Enable the staged source check with `git config core.hooksPath .githooks`.
Review new files and their licenses before extending `scripts/source.py`.
Stage only reviewed sources, then run `python3 scripts/source.py --archive` to
package the Git index under `target/`. Retain [LICENSE](LICENSE) and
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

---

## Media

No Apple software is included in the project or covered by its MIT license.
Keep ROMs and disk images outside the source tree (default
`~/Library/Caches/bloodmac`). Reference images verified by local test scripts:

| Image | SHA-256 |
| --- | --- |
| Macintosh 128K original ROM (64 KiB) | `13fe8312cf6167a2bb4351297b48cc1ee29c523b788e58270434742bfeda864c` |
| Macintosh 512K original ROM (64 KiB) | `fe6a1ceff5b3eefe32f20efea967cdf8cd4cada291ede040600e7f6c9e2dfc0e` |
| Macintosh Plus v3 ROM (128 KiB) | `dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7` |
| Macintosh SE original ROM (256 KiB) | `0dea05180e66fddb5f5577c89418de31b97e2d9dc6affe84871b031df8245487` |
| Macintosh SE FDHD ROM (256 KiB) | `bb0cb4786e2e004b701dda9bec475598bc82a4f27eb7b11e6b78dfcee1434f71` |
| Macintosh Classic ROM (512 KiB) | `c1c47260bacac2473e21849925fbfdf48e5ab584aaef7c6d54569d0cb6b41cce` |
| Macintosh PowerBook 100 ROM (256 KiB) | `62558d5faae58e1d6642a8b046f5ec432fe99073e018ac46597ec024b773b6a8` |
| Macintosh SE/30 / IIx / IIcx ROM (256 KiB) | `79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb` |
| Macintosh SE/30 built-in video ROM (8 KiB) | `8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409` |
| Macintosh II 800K v2 ROM (256 KiB, `9779D2C4`) | `97f2a22bdb8972bfcc1f16aff1ebbe157887c26787a1c81747a9842fa7b97a06` |
| Toby Frame Buffer Card ROM (4 KiB) | `02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc` |
| Apple Display Card 8•24 ROM (32 KiB, `341-0868.BIN`) | `e2e763a6b432c9196f619a9f90107726ab1a84a1d54242fe5f5182bf3c97b238` |
| Macintosh IIci ROM (512 KiB) | `0419966cfd7445680c0dd6ca78e8b1f4bc212e75caf56f4a5f523afa576ad3f2` |
| Macintosh IIsi ROM (512 KiB, `36B7FB6C`) | `b8b04d1478a609de89dd62e51165cc7ca5757f6f881e9770621d09af82890feb` |
| Macintosh Classic II ROM (512 KiB) | `5e27acb45173a87e9dfd2c2a411f7cf521ff3cc8bfab083963cf4757d6ca289c` |
| Macintosh LC II ROM (512 KiB, `35C28F5F`) | `18c3de07ca15cf66dfbaa5984aca34b48a2d7b4d0d8c7656f79533899ccec0a0` |
| Macintosh Color Classic ROM (1 MiB, `ECD99DC0`) | `645a193a7817988f54ef0ec90b6ad882b698457600a41ec8d280bee94288c534` |
| Macintosh LC III ROM (1 MiB) | `b2a411c1b24c92af8f6b58f745e52e0545cc0d4dcdc1e15a90e0a78937cde61e` |
| Macintosh Color Classic II ROM (1 MiB) | `054cb8b0352c32ddb9bf786338fafb32e5b488556b3e2efcb84bf4252c9692a2` |
| Macintosh IIfx ROM (512 KiB, `4147DD77`) | `f197eb70528f105e74059092a1a820f48ab0f90f39c5b3ec02041d85e6d5a5c5` |
| Macintosh PB 140/170 & Quadra 700/900 ROM (1 MiB, `420DBFF3`) | `c2093476e9c9a7d76973910a91fbfba23ca71163b84eb2623adf8608a6b03ed2` |
| Macintosh Quadra 650 / 800 ROM (1 MiB, `F1ACAD13`) | `05ad753fb594e656cf078023ec189e09e2a7655a780de993b75b8c51ed6b09ca` |
| Macintosh Quadra 950 ROM (1 MiB, `3DC27823`) | `7c11d2fce3217df8c70aaa07faea8b9420db561e6414bd4b557a2e72141374a4` |
| Macintosh PowerBook 520c/540c ROM (2 MiB, `B6909089`) | `ceb987ebdf2ae692069990e349fff1f3a10b00f6ac9bed59e94dd82be0812e53` |
| Power Macintosh 6100/7100/8100 PDM ROM (4 MiB, `9FEB69B3`) | `9056dd92740d6425e93dcbc8c08c41647f1a14fcb6f5540a5bb2e96b534e8aee` |
| Power Macintosh 7500/8500 TNT ROM (4 MiB, `960FC647`) | `098b588dbe12fdfa3d388636e431ccae69cd1c6e984801267b9b2602babbfd22` |
| [System 1.1 System Disk (raw 400K)](https://archive.org/details/mac-os-system-1.1-finder-1.1g-macintosh-system-disk-apr-1984-3.5-400k) | `b0a35cfb484dd91c70e5a5a16e382f1d1ec41b87b5f8ebeaddd8da643c8ce5ef` |
| [System 6.0.5 System Tools, 800K](https://archive.org/details/apple-mac-os-6.0.5-3.5-800k.-7z) | `0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1` |
| [System 6.0.8 HD Startup (raw 1.44MB)](https://archive.org/details/mac_MacOS_6.0.8) | `6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e` |
| [System 7.0.1 Compilation HD1 (SCSI hard disk)](https://archive.org/details/mac_MacOS_7.0.1_compilation) | `90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139` |
| Mac OS 7.5.3 HD image | `78b24e3d19aa6186b61eb2fdd7325f1b2ba2ed4f25dd7fc20a6eb41b6291eac4` |
| Mac OS 8.1 68k HD image | `c2a2cd3871fdf3fc8c7d4196d536806696bba82829c25d1ebf3b655156d5b1d3` |
