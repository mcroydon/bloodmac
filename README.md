# Bloodmac

Bloodmac is an **experimental** classic Macintosh emulator with a native Blood
window and headless tools. For a more fully featured, stable emulator, try
[Infinite Mac](https://infinitemac.org/) in your browser or
[Snow](https://github.com/twvd/snow) on your desktop.

![System 6.0.8 Finder on the emulated Macintosh SE/30, with the System Startup disk window open](docs/se30-finder.png)

## Supported boot configurations

The unmodified 128 KiB Plus ROM boots a 800K System 6.0.5
disk to Finder on the Plus (1 MiB RAM, SCSI) and 512Ke (512 KiB, no SCSI).
The original Macintosh 128K and 512K ROMs boot both 400K System 1.0 and
System 1.1 disks to Finder using the PWM-controlled spindle. The 128K passes
Finder mouse and keyboard checks.
The Macintosh SE boots its unmodified 256 KiB ROM and 800K
System 6.0.5 disk to Finder, with ADB mouse and keyboard input.
The SE FDHD, Macintosh Classic (`--model classic`, 512 KiB ROM), and **Macintosh
PowerBook 100** (`--model pb100`, 256 KiB ROM, 640×400 monochrome LCD, M50753
PMU v1 HLE, up to 8 MiB RAM) boot through SWIM and SCSI (`tools/pb100-test.sh`).
The `pkg/mac30` 68020/68030/68040 core boots unmodified ROMs for twenty-one
desktop, compact, and portable Macs:
- **Macintosh SE/30** (`se30-play` / `se30-probe`): 512×342 slot-E monochrome,
  800K System 6.0.5 and 1.44MB System 6.0.8 Finder, and native ADB UI check.
- **Macintosh II** (`mac2-play` / `mac2-probe`): original 1987 68020 + 68851
  PMMU + 68881 FPU with 800K IWM floppy and Toby 640×480 NuBus color video,
  System 6.0.5, 8 MiB System 7.0.1 (1/8bpp), and native UI check (`tools/mac2-test.sh`).
- **Macintosh IIcx** (`iicx-play` / `iicx-probe`): NuBus slot 9 Toby 640×480
  color video (1/2/4/8bpp CLUT), 800K and 1.44MB Finder, and native UI check.
- **Macintosh IIx** (`iix-play` / `iix-probe`): 6-slot desktop 68030 + 68882
  with Toby 640×480 color video, System 6.0.5/6.0.8, System 7.0.1 (1/8bpp), and
  native UI check (`tools/iix-test.sh`).
- **Macintosh IIci** (`iici-play` / `iici-probe`): built-in RBV + VDAC 640×480
  color video, ASC FIFO audio, 68882 FPU, long-format MMU, 800K and 1.44MB
  Finder, and native UI check.
- **Macintosh IIsi** (`iisi-play` / `iisi-probe`): RBV + VDAC 640×480 color
  video with Egret 3-wire ADB/RTC/PRAM (68030 without FPU), System 6.0.8, 8 MiB
  System 7.0.1 (1/8bpp), and native Egret UI check (`tools/iisi-test.sh`).
- **Macintosh Classic II** (`classic2-play` / `classic2-probe`): 68030 without
  FPU on the 24-bit Eagle/VISA bus, 512×342 monochrome video, Egret 3-wire
  ADB/RTC/PRAM controller, no-disk prompt, 1.44MB startup-disk model check,
  and native Egret mouse/keyboard check.
- **Macintosh LC II** (`lc2-play` / `lc2-probe`): 68030 without FPU on the V8
  bus with 512 KiB VRAM + Ariel RAMDAC (512×384 1/2/4/8/16bpp Thousands of
  Colors), Egret ADB/PRAM, up to 10 MiB RAM, System 6.0.8, System 7.0.1
  (1/8/16bpp), and native UI check (`tools/lc2-test.sh`).
- **Macintosh Color Classic** (`cc-play` / `cc-probe`): 1 MiB ROM, 68030
  without FPU on the Spice/V8 bus with 512 KiB VRAM + Ariel RAMDAC (512×384
  1/2/4/8/16bpp), CUDA 3-wire ADB/RTC/PRAM controller, up to 10 MiB RAM,
  **Mac OS 7.5.3** (8/16bpp Finder), and native CUDA UI check (`tools/cc-test.sh`).
- **Macintosh LC III** (`lc3-play` / `lc3-probe`): 1 MiB ROM, 32-bit clean
  Sonora ASIC with up to **36 MiB RAM**, 768 KiB VRAM + Ariel II RAMDAC
  (`512×384` / `640×480` 1/2/4/8/16bpp Thousands of Colors), Egret ADB/PRAM,
  and 36 MiB **Mac OS 7.5.3** Finder (`tools/lc3-test.sh`).
- **Macintosh Color Classic II** (`cc2-play` / `cc2-probe`): 1 MiB ROM, 32-bit
  clean Sonora/Ardbeg ASIC with up to **36 MiB RAM**, 768 KiB VRAM + Ariel II
  RAMDAC (`512×384` 1/2/4/8/16bpp), CUDA controller, and 36 MiB **Mac OS 7.5.3**
  Finder (`tools/cc2-test.sh`).
- **Macintosh PowerBook 140 & 170** (`pb140-play` / `pb140-probe`, `pb170-play` /
  `pb170-probe`): 1 MiB ROM (`420DBFF3`), 640×400 monochrome LCD, JAWS clock &
  memory controller (16 MHz 68030 without FPU on PB140; 25 MHz 68030 + 68882 FPU
  on PB170), up to 8 MiB RAM, clean-room M50753 PMU v2 HLE (AC charger, battery,
  ADB, XPRAM), System 7.0.1 and **Mac OS 7.5.3** with PowerBook Control Strip
  (`tools/pb-test.sh`).
- **Macintosh IIfx** (`iifx-play` / `iifx-probe`): 512 KiB ROM (`4147DD77`),
  40 MHz 68030 + 68882 FPU, OSS programmable interrupt controller, SCSI DMA,
  dual clean-room Rockwell 65C02 + Apple 343S1021 PIC IOPs running Apple's
  ROM-uploaded SCC and SWIM/ADB firmware (zero external IOP ROM blobs), up to
  **128 MiB RAM**, 1.44MB System 6.0.8 floppy, System 7.0.1, and 16 MiB
  **Mac OS 7.5.3** Finder with Display Card 8•24 (`tools/iifx-test.sh`).
- **Macintosh Quadra 700** (`q700-play` / `q700-probe`): 1 MiB ROM (`420DBFF3`),
  25 MHz **68040** CPU/MMU/FPU, Apple **DAFB** built-in video (2 MiB VRAM,
  1/2/4/8bpp CLUT + **24-bit Millions of Colors**, `--monitor 12|13|16|21`),
  NCR 53C96 ESP SCSI + Turbo SCSI DMA, SONIC DP83932C Ethernet, up to
  **128 MiB RAM**, **Mac OS 7.5.3**, and **Mac OS 8.1** Finder (1bpp & 24-bit
  Millions of Colors; `tools/q700-test.sh`).
- **Macintosh Quadra 650 & Quadra 800** (`q650-play` / `q650-probe`, `q800-play` /
  `q800-probe`): 1 MiB ROM (`F1ACAD13`), 33 MHz **68040** CPU/MMU/FPU, djMEMC +
  **DAFB II** built-in video (1 MiB VRAM, 1/2/4/8bpp + **16-bit Thousands of
  Colors**, `--monitor 12|13|16|21` up to 832×624 and 1152×870), IOSB + NCR
  53C96 ESP SCSI + Turbo SCSI DMA, SONIC Ethernet, up to **128 MiB RAM**,
  **Mac OS 7.5.3** (with save/load state round-trip), and **Mac OS 8.1** Finder
  with Platinum Appearance Manager (`tools/q800-test.sh`).
- **Macintosh Quadra 900 & Quadra 950** (`q900-play` / `q900-probe`,
  `q950-play` / `q950-probe`): 1 MiB ROM (`420DBFF3` / `3DC27823`), 25/33 MHz
  **68040** CPU/MMU/FPU, Dual 65C02 IOPs (SCC IOP + ISM/SWIM/ADB IOP),
  Caboose/Egret, DAFB 2 MiB built-in video, Dual NCR 53C96 ESP SCSI, EASC
  (`0xB0`) stereo sound, 32-bit SONIC Ethernet, up to **128 MiB RAM**, **Mac OS
  7.5.3**, and **Mac OS 8.1** Finder (`tools/q900-test.sh`).
- **Macintosh PowerBook 520c & 540c (Blackbird)** (`pb520c-play` /
  `pb520c-probe`, `pb540c-play` / `pb540c-probe`): 2 MiB ROM (`B6909089`),
  25/33 MHz **68LC040** CPU/MMU, Apple CSC (C&T 65220) 640×480 color LCD
  (1/2/4/8/16bpp), PG&E serial PMU with dual smart batteries, NCR 53C80 SCSI,
  16-bit SONIC Ethernet, up to **36 MiB RAM**, **Mac OS 7.5.3** (with dual-bay
  Control Strip), and **Mac OS 8.1** Finder (`tools/pb500-test.sh`).
- **Apple Macintosh Display Card 8•24** (`--video-rom PATH` / 32 KiB JMFB ROM
  `341-0868.BIN` in NuBus Slot 9 on Mac II / IIx / IIcx / IIci / IIsi / IIfx): 1 MiB
  VRAM, **24-bit Millions of Colors** Direct Color (`640×480` on IIci 32-bit
  mode with System 7.0.1 and Mac OS 7.5.3), plus 16" (`832×624`) and 21"
  (`1152×870`) displays via `--monitor 12|13|16|21` (`tools/video824-test.sh`).
- **Power Macintosh 6100, 7100 & 8100 (PDM)** (`pm6100-play` / `pm6100-probe`,
  `pm7100-play` / `pm7100-probe`, `pm8100-play` / `pm8100-probe`): clean-room
  `pkg/macppc` **PowerPC 601** 32-bit CPU/FPU/MMU (601 unified BATs, 16 segment
  registers, primary/secondary HTAB walker, O(1) generation-tagged software TLB,
  IEEE-754 FPU, POWER/601 legacy ops, calibrated 60/66/80 MHz `DEC` clock)
  running the unmodified 4 MiB Apple PDM ROM (`9FEB69B3`) through Apple's
  Nanokernel and built-in 68LC040 emulator, HMC SIMM bank RAM (up to **128 MiB**),
  AMIC Mode 1 edge-triggered IRQ controller, CUDA, Ariel II RAMDAC + DRAM video
  (`640×480` / `832×624` 1/2/4/8/16bpp via `--monitor 13|16`), **AWACS** stereo
  sound DMA, **Am79C940 MACE** Ethernet + AMIC TX/RX DMA (`--eth-nat` & AFP 2.2),
  **SWIM3** 800K GCR & 1.44MB MFM floppy DMA, NCR 53C96 ESP SCSI + AMIC SCSI
  DMA (and dual Fast SCSI-2 on Power Mac 8100), save/load snapshots, and
  full-color **Mac OS 7.5.3** and Universal PowerPC **Mac OS 8.1** Finder
  (`tools/pm6100-test.sh`).
- **Power Macintosh 7500 & 8500 (TNT PCI)** (`pm7500-play` / `pm7500-probe`,
  `pm8500-play` / `pm8500-probe`): clean-room `pkg/macppc` **PowerPC 604**
  CPU/FPU/MMU (split 4×IBAT + 4×DBAT, `mftb`/`mftbu`/`tlbia`/`tlbsync`, Book II
  `lwarx`/`stwcx.`, calibrated 64-bit Time Base & `DEC`) running the unmodified
  4 MiB Apple TNT ROM (`960FC647`) through Apple's Nanokernel, **Hammerhead**
  memory controller (up to **128 MiB** RAM), **Bandit** PCI host bridge,
  **Chaos** VCI bus, **Control** display controller + **RaDACal** RAMDAC (4 MiB
  VRAM, live CRTC sizing for 13" `640×480` & 16" `832×624`, up to **32-bit
  Millions of Colors**), **Grand Central** I/O ASIC with 16-channel **DBDMA**,
  **Apple MESH** internal Fast SCSI-2 (`0xF3018000`, DBDMA ch 10), **Curio
  53C94** external/CD-ROM SCSI (`0xF3010000`, DBDMA ch 0 with `S5` DREQ wiring),
  **CUDA**, **SWIM3** DBDMA ch 1 (800K GCR & 1.44MB MFM floppies), **MACE**
  DBDMA ch 2/3 Ethernet (`--eth-nat` & AFP 2.2), **AWACS** DBDMA ch 8/9 stereo
  audio, 8 KiB NVRAM, `"BMST"` kind=4 save/load snapshots, and **Mac OS 7.5.3**,
  **Mac OS 8.1**, **Mac OS 8.6**, and **Mac OS 9.1** 32-bit Platinum Finder
  (`tools/pm7500-test.sh`).

Both Macintosh Plus and Macintosh SE/30 also boot directly to Finder from an
emulated NCR 5380 SCSI-1 hard disk (`--scsi`, no floppy inserted; verified by
`tools/scsi-test.sh`). All seven System 7-capable models (**Plus `--ram 4m`**,
**SE**, **Classic**, **SE/30**, **IIcx**, **IIci**, and **Classic II**) boot
**System 7.0.1** from SCSI to Finder, including 1/2/4/8bpp color depths on IIci
(RBV) and IIcx (Toby), 16 MiB 32-bit addressing on IIci, writable SCSI diff
overlays (`--scsi-overlay`), Disk Copy 4.2 (`.image`) unwrapping, runtime floppy
swapping (`--swap-floppy`), and persistent PRAM across restarts (`tools/sys7-test.sh`,
`BLOODMAC_MODEL=classic2-s7 sh tools/ui-test.sh`).
68030 timing is approximate and the separate 68000 SingleStepTests suite covers
only `pkg/macplus`. There are no ROM patches or Toolbox trap replacements.

## Interactive Macintosh

On macOS, double-click `play.command` with the two reference images in
`~/Library/Caches/bloodmac/`, named `plus-v3.rom` and `System Tools.img`.
For other paths:

```sh
blood pkg fetch
sh scripts/build.sh
./target/bloodmac play /path/to/plus-v3.rom "/path/to/System Tools.img"
./target/bloodmac --model 512ke play /path/to/plus-v3.rom "/path/to/System Tools.img"
./target/bloodmac --model 512k play "/path/to/Macintosh 512K original.rom" "/path/to/System 1.1 400K.img"
./target/bloodmac --model se play /path/to/Macintosh-SE.rom "/path/to/System Tools.img"
./target/bloodmac --model se-fdhd play /path/to/Macintosh-SE-FDHD.rom "/path/to/System Tools.img"
./target/bloodmac --model se-fdhd play /path/to/Macintosh-SE-FDHD.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac --model 128k play /path/to/128k.rom "/path/to/System 1.1 400K.img"
./target/bloodmac --model classic play "/path/to/Macintosh Classic.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac --model pb100 --scsi "/path/to/MacOS 7.0.1 Compilation HD1.img" play "/path/to/Macintosh PowerBook 100.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac se30-play /path/to/SE30.rom /path/to/SE30-video.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac mac2-play "/path/to/Macintosh II.rom" /path/to/Toby-Video.rom "/path/to/System Tools.img"
./target/bloodmac iicx-play /path/to/SE30.rom /path/to/Toby-Video.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac iix-play /path/to/SE30.rom /path/to/Toby-Video.rom "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac iici-play "/path/to/Macintosh IIci.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac iisi-play "/path/to/Macintosh IIsi.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac classic2-play "/path/to/Macintosh Classic II.rom"
./target/bloodmac lc2-play "/path/to/Macintosh LC II.rom" "/path/to/System 6.0.8 HD 1440K.img"
./target/bloodmac --ram 10m --scsi "/path/to/System 7.5.3 SCSI.img" cc-play "/path/to/Macintosh Color Classic.rom"
./target/bloodmac --ram 36m --scsi "/path/to/System 7.5.3 HD.img" lc3-play "/path/to/Macintosh LC III.rom"
./target/bloodmac --ram 36m --scsi "/path/to/System 7.5.3 HD.img" cc2-play "/path/to/Macintosh Color Classic II.rom"
./target/bloodmac --ram 8m --scsi "/path/to/System 7.5.3 HD.img" pb170-play "/path/to/Macintosh PowerBook 140-170.rom"
./target/bloodmac --ram 16m --scsi "/path/to/System 7.5.3 HD.img" iifx-play "/path/to/Macintosh IIfx.rom" /path/to/Display-Card-8-24.rom
./target/bloodmac --ram 16m --scsi "/path/to/MacOS 8.1.dsk" q700-play "/path/to/Macintosh PowerBook 140-170.rom"
./target/bloodmac --ram 16m --scsi "/path/to/MacOS 8.1.dsk" q650-play "/path/to/Macintosh Quadra 800.rom"
./target/bloodmac --ram 16m --monitor 16 --scsi "/path/to/MacOS 8.1.dsk" q800-play "/path/to/Macintosh Quadra 800.rom"
./target/bloodmac --ram 32m --scsi-cd "/path/to/Mac OS 8.1.iso" --eth-nat pm6100-play "/path/to/Power Macintosh 6100.rom"
./target/bloodmac --ram 32m --scsi-cd "/path/to/Mac OS 8.1.iso" --eth-nat pm7100-play "/path/to/Power Macintosh 6100.rom"
./target/bloodmac --ram 32m --scsi-cd "/path/to/Mac OS 8.1.iso" --eth-nat pm8100-play "/path/to/Power Macintosh 6100.rom"
./target/bloodmac --ram 64m --scsi-cd "/path/to/Mac OS 9.1.toast" --eth-nat pm7500-play "/path/to/Power Macintosh 7500.rom"
./target/bloodmac --ram 64m --scsi-cd "/path/to/Mac OS 9.1.toast" --eth-nat pm8500-play "/path/to/Power Macintosh 7500.rom"
./target/bloodmac --ram 16m --video-rom /path/to/Display-Card-8-24.rom --monitor 13 --scsi "/path/to/System 7.5.3 HD.img" iici-play "/path/to/Macintosh IIci.rom"
```

Optional device flags before any subcommand: `--ram 1m|2m|4m|6m|8m|10m|16m|36m|64m|128m`
(configurable RAM: 1/2/4m on Plus/SE/Classic, 2/4/6m on Classic II, 2/4/6/8m on
PowerBook 100/140/170, 2/4/6/8/10m on LC II/Color Classic, 4/8/16m/36m on
LC III/Color Classic II, 4/8/16m on SE/30/Mac II/IIcx/IIx/IIci/IIsi,
4/8/16/32/64/128m on IIfx, Quadra 700/650/800/900/950, and Power Macintosh 6100/7100/8100/7500/8500), `--video-rom PATH` (plug a 4 KiB Toby or
32 KiB Apple Display Card 8•24 ROM into NuBus Slot 9 on Mac II/IIx/IIcx/IIci/IIsi/IIfx),
`--monitor 12|13|16|21` (12" 512×384 or 13" 640×480 on LC II/LC III; 12"/13"/16"
832×624/21" 1152×870 on Quadra 700/650/800 or Display Card 8•24), `--state PATH` /
`--save-state PATH` / `--load-state PATH` (instant bit-exact machine snapshots),
`--pram PATH` (persistent 256-byte PRAM), `--floppy-overlay PATH`
(non-destructive writable GCR/MFM sector diff overlay), `--swap-floppy PATH`
(repeatable runtime floppy swap via F12, Cmd+Opt+E, or guest eject),
`--scsi PATH` (SCSI ID 0 hard disk image up to 256 MiB — raw unpartitioned HFS
`.dsk`/`.img` volumes are auto-wrapped in memory with an Apple Partition Map and
clean-room MIT 68000 SCSI boot driver), `--scsi-overlay PATH`
(non-destructive writable SCSI 512-byte diff overlay), `--scsi-id N:PATH`
(attach additional SCSI hard disks on IDs 0–6), `--scsi-cd PATH` /
`--scsi-cd-id N:PATH` (AppleCD SC / Sony CDU-8003A SCSI CD-ROM target, default
ID 3), `--share-dir DIR` (synthesize a read-only HFS `"Bloodmac Share"` SCSI
volume in memory from a host folder, unpacking MacBinary II/III `.bin`,
AppleDouble `._`, and macOS native resource forks so host files auto-mount
directly onto the Classic Mac desktop), `--serial-loopback` / `--serial-pty` /
`--serial-tcp PORT` (Z8530 SCC Modem port loopback, macOS PTY, or `127.0.0.1`
TCP bridge; Level 4 SCC interrupts and SDLC LocalTalk handshaking allow
unmodified System 7.1–7.5.5 disks to boot with AppleTalk active), `--ethernet`
/ `--eth-udp LOCAL:REMOTE` (NuBus Slot A DP8390 Ethernet on Mac
II/IIx/IIcx/IIci/IIsi/IIfx, onboard DP83932C SONIC DMA on Quadra
700/650/800/900/950 & PowerBook 520c/540c, and onboard Am79C940 MACE + AMIC/DBDMA
on Power Macintosh 6100/7100/8100/7500/8500 with optional `127.0.0.1` UDP packet bridge), and `--eth-nat`
(zero-setup user-mode Ethernet NAT router: ARP, BOOTP/DHCP assigning
`10.0.2.15/24`, gateway `10.0.2.2`, DNS `10.0.2.3`, ICMP ping, UDP/DNS proxy,
and TCP NAT proxy — no root or tun/tap required). In the interactive window, a
live macOS toolbar in the top strip provides one-click buttons (and hotkeys)
for Pause/Resume (`F6` / `Cmd+Shift+P`), Turbo vs real-time speed (`F7` /
`Cmd+Shift+T`), quick-save / quick-restore snapshots (`F5` / `F9`), instant
`.ppm`/`.pbm` screenshot capture (`F8` / `Cmd+Shift+S`), host clipboard ASCII
paste (`F11` / `Cmd+Shift+V`, via native `ui.Window` clipboard), and hard reset
(`Cmd+Shift+R`, preserving PRAM and mounted disks), plus a live resolution
badge and dynamic `[Paused]`/`[Turbo]` window title. Drag and drop a raw or
Disk Copy 4.2 (`.image`) floppy file onto the window to insert it immediately;
guest resolution changes dynamically resize the display buffer. Run
`./target/bloodmac launch` (or double-click `play.command`) to open the native
macOS Machine Launcher, which auto-discovers ROMs and boot disks in
`~/Library/Caches/bloodmac` (or `$BLOODMAC_MEDIA`) across all 34 classic Macs
and remembers your last-used machine, RAM, monitor, NAT, and share-folder
configuration.

Use Blood 0.0.28 on Apple Silicon with macOS 15+ and Clang 16+.
`blood pkg fetch` installs the locked dependencies before the frozen build.
If a newer launcher rejects the workspace pin, set `BLOOD_TOOLCHAIN=0.0.28`
to use the pinned toolchain explicitly.
Startup runs accelerated for 4,400 guest frames, then targets the Mac
refresh rate with live CoreAudio output (`app/audio.m`) honoring guest VIA and
ASC volume levels. Floppies remain read-only unless `--floppy-overlay PATH` is
supplied. Close the window to stop.

The resizable window uses `ui.Window`, `ui.Scene` and a reusable RGBA image.
The macOS window controls sit in a separate 36-point strip. A small AppKit
helper (`cursor.m`) hides the host cursor over the active guest display.
The Macintosh draws its own cursor, including text and busy cursors.
Mouse motion feeds SCC/VIA quadrature on early models and the ADB
transceiver on the SE family and SE/30. The host reads the guest's reported cursor position
to compensate for acceleration. The US keyboard uses the VIA shift register,
directly on early models and through ADB on the SE family and SE/30. Extended
keys, non-US layouts and shortcuts intercepted by macOS are limited.

`sh tools/ui-test.sh` opens a temporary window, drives the disk and TeachText
double-clicks, types `hello from bloodmac`, checks the guest screen hash and
verifies that the native renderer returns a full buffer. It requires a desktop
and uses the same media paths as `tools/boot-test.sh`.
Use `BLOODMAC_MODEL=512ke sh tools/ui-test.sh` to test the 512Ke window.
For the SE, pass its ROM and disk to `BLOODMAC_MODEL=se sh tools/ui-test.sh`.
Use `BLOODMAC_MODEL=se-fdhd` with either of its boot images. Use
`BLOODMAC_MODEL=128k` with its ROM and 400K System 1.1 image to open the
disk, select the System Folder, and verify key press/release in the guest.
Use `BLOODMAC_MODEL=se30 sh tools/ui-test.sh` for the SE/30 Finder test.
With custom media, pass the main ROM, video ROM, and 1.44MB disk, in that order.

## Run

From this directory, run the Blood commands sequentially:

```sh
blood test --release
blood check
blood lint
sh scripts/build.sh
./target/bloodmac
./target/bloodmac bench
python3 tools/conformance.py
sh tools/boot-test.sh /path/to/plus-v3.rom "/path/to/System Tools.img"
sh tools/model-test.sh /path/to/plus-v3.rom "/path/to/System Tools.img"
sh tools/early-test.sh /path/to/128k.rom /path/to/512k.rom /path/to/400k.img
sh tools/se-test.sh /path/to/Macintosh-SE.rom "/path/to/System Tools.img"
sh tools/fdhd-test.sh /path/to/Macintosh-SE-FDHD.rom "/path/to/System Tools.img" "/path/to/System 6.0.8 HD 1440K.img"
sh tools/classic-test.sh "/path/to/Macintosh Classic.rom" "/path/to/System Tools.img" "/path/to/System 6.0.8 HD 1440K.img"
sh tools/se30-test.sh /path/to/SE30.rom /path/to/SE30-video.rom "/path/to/System 6.0.8 HD 1440K.img" "/path/to/System Tools.img"
sh tools/mac2-test.sh "/path/to/Macintosh II.rom" /path/to/Toby-Video.rom "/path/to/System Tools.img" "/path/to/MacOS 7.0.1 Compilation HD1.img"
sh tools/iicx-test.sh /path/to/SE30.rom /path/to/Toby-Video.rom "/path/to/System 6.0.8 HD 1440K.img" "/path/to/System Tools.img"
sh tools/iix-test.sh /path/to/SE30.rom /path/to/Toby-Video.rom "/path/to/System 6.0.8 HD 1440K.img" "/path/to/System Tools.img" "/path/to/MacOS 7.0.1 Compilation HD1.img"
sh tools/iici-test.sh "/path/to/Macintosh IIci.rom" "/path/to/System 6.0.8 HD 1440K.img" "/path/to/System Tools.img"
sh tools/iisi-test.sh "/path/to/Macintosh IIsi.rom" "/path/to/System 6.0.8 HD 1440K.img" "/path/to/MacOS 7.0.1 Compilation HD1.img"
sh tools/classic2-test.sh "/path/to/Macintosh Classic II.rom" "/path/to/System 6.0.8 HD 1440K.img"
sh tools/lc2-test.sh "/path/to/Macintosh LC II.rom" "/path/to/System 6.0.8 HD 1440K.img" "/path/to/MacOS 7.0.1 Compilation HD1.img"
sh tools/cc-test.sh "/path/to/Macintosh Color Classic.rom" "/path/to/System 7.5.3 SCSI.img"
sh tools/lc3-test.sh "/path/to/Macintosh LC III.rom" "/path/to/System 7.5.3 HD.img"
sh tools/cc2-test.sh "/path/to/Macintosh Color Classic II.rom" "/path/to/System 7.5.3 HD.img"
sh tools/pb100-test.sh "/path/to/Macintosh PowerBook 100.rom" "/path/to/System 6.0.8 HD 1440K.img" "/path/to/MacOS 7.0.1 Compilation HD1.img"
sh tools/pb-test.sh "/path/to/Macintosh PowerBook 140-170.rom" "/path/to/MacOS 7.0.1 Compilation HD1.img" "/path/to/System 7.5.3 HD.img"
sh tools/iifx-test.sh "/path/to/Macintosh IIfx.rom" /path/to/Display-Card-8-24.rom "/path/to/System 6.0.8 HD 1440K.img" "/path/to/MacOS 7.0.1 Compilation HD1.img" "/path/to/System 7.5.3 HD.img"
sh tools/q700-test.sh "/path/to/Macintosh PowerBook 140-170.rom" "/path/to/System 7.5.3 HD.img" "/path/to/MacOS 8.1.dsk"
sh tools/q800-test.sh "/path/to/Macintosh Quadra 800.rom" "/path/to/System 7.5.3 HD.img" "/path/to/MacOS 8.1.dsk"
sh tools/q900-test.sh "/path/to/Macintosh PowerBook 140-170.rom" "/path/to/Macintosh Quadra 950.rom" "/path/to/System 7.5.3 HD.img" "/path/to/MacOS 8.1.dsk"
sh tools/pb500-test.sh "/path/to/Macintosh PowerBook 520-540.rom" "/path/to/System 7.5.3 HD.img" "/path/to/MacOS 8.1.dsk"
sh tools/pm6100-test.sh "/path/to/Power Macintosh 6100.rom" "/path/to/System 7.5.3 HD.img" "/path/to/Mac OS 8.1.iso"
sh tools/pm7500-test.sh "/path/to/Power Macintosh 7500.rom" "/path/to/System 7.5.3 HD.img" "/path/to/Mac OS 8.1.iso" "/path/to/Mac OS 8.6.toast" "/path/to/Mac OS 9.1.toast"
sh tools/video824-test.sh "/path/to/Macintosh IIci.rom" /path/to/SE30.rom /path/to/Display-Card-8-24.rom "/path/to/MacOS 7.0.1 Compilation HD1.img" "/path/to/System 7.5.3 HD.img"
sh tools/scsi-test.sh /path/to/plus-v3.rom /path/to/SE30.rom /path/to/SE30-video.rom "/path/to/System Tools.img"
sh tools/sys7-test.sh "/path/to/MacOS 7.0.1 Compilation HD1.img"
BLOODMAC_MODEL=se sh tools/ui-test.sh /path/to/Macintosh-SE.rom "/path/to/System Tools.img"
BLOODMAC_MODEL=classic2-s7 sh tools/ui-test.sh "/path/to/Macintosh Classic II.rom" "/path/to/MacOS 7.0.1 Compilation HD1.img"
```

The default command traces 64 instructions of the built-in diagnostic.
The guest fills 512 bytes of RAM with longword stores, then repeats.
Trace lines give the starting CPU clock, read/write direction, function
code (e.g. 6 = supervisor program, 5 = supervisor data), active lanes
(`W` = both, `U` = upper, `L` = lower), aligned address and bus data.
`RE` and `WE` indicate aborted transfers with no address strobe.
`bench` runs ten million instructions without tracing. Its MHz figure is
modeled CPU cycles divided by elapsed time. It includes video RAM stalls,
but skips pixel and audio capture and host pacing. Compare repeated runs
of the same workload.

`./target/bloodmac rom /path/to/plus-v3.rom` accepts a raw 128 KiB ROM.
Use `--model 128k` or `--model 512k` with an original 64 KiB ROM.
Use `--model se` or `--model se-fdhd` with the matching original 256 KiB ROM.
Unsupported instructions and bus faults stop the trace with status 1.
For longer runs use `boot ROM [STEPS]` (default 10 million instructions).
`capture ROM STEPS PREFIX` also writes a 512×342 monochrome `PREFIX.pbm`
and 22,255 Hz unsigned mono `PREFIX.wav`. `disk` accepts an 819,200-byte raw
image on Plus/512Ke/SE/SE FDHD, or 409,600 bytes on 128K/512K.
SE FDHD also accepts a raw 1,474,560-byte high-density image. Use a
fresh output prefix; existing captures will be overwritten.

```sh
media="$HOME/Library/Caches/bloodmac"
./target/bloodmac disk "$media/plus-v3.rom" "$media/System Tools.img" 40000000 "$media/finder"
```

`tools/boot-test.sh` defaults to these media paths. It verifies the input
hashes and compares complete PBM captures at three instruction counts:
`tools/model-test.sh` exercises the 512Ke; `tools/early-test.sh` checks
both original ROM no-disk prompts and System 1.1 Finder on each model.
`tools/se-test.sh` and `tools/fdhd-test.sh` check the respective SE ROMs'
no-disk prompts and 800K System 6.0.5 Finder. The FDHD test also checks
1.44MB System 6.0.8 Finder. `tools/se30-test.sh` checks the SE/30 POST
checkpoint, its no-disk prompt, and both Finder boots via
`se30-probe ROM VIDEO_ROM STEPS [PBM [DISK]]`. Omit the disk from
`se30-play` to start the native window without media.

| Instructions | Disk | Expected display |
| ---: | --- | --- |
| 6,000,000 | None | Question-mark floppy |
| 10,000,000 | System Tools | Welcome to Macintosh |
| 40,000,000 | System Tools | Finder, System Tools icon and Trash |

These are deterministic regression snapshots. Revisit the capture points
when device timing changes, especially the blinking no-disk prompt.

## Display and bus timing

The model starts with 28 blank lines followed by 342 visible lines. Each
line lasts 352 CPU clocks. The first 256 clocks of each active line alternate
four clocks of video RAM access and four for the CPU. A conflicting CPU
access waits in two-clock increments. `video_wait` counts those clocks;
they are already included in `cycles`. Flat CPU fixtures bypass arbitration.

Capture reads a 16-pixel word every eight visible clocks. A screenshot
contains the most recent scan of each word, including any mid-frame page
changes. At horizontal blanking the sound circuit samples one byte and VIA
PB6 goes high. The emulator computes these events lazily before writes
and at capture, so the next CPU write cannot overwrite an earlier sample.
VPA transfers align to a ten-clock E period. These timing assumptions draw
on Snow's compact bus model and still need verification on a physical Plus.

## What is tested

`cpu.blood` keeps a two-word prefetch queue and the architectural PC.
`bus.blood` models big-endian byte and word transfers, 24-bit external addressing,
a partial 1 MiB Plus memory map, startup overlay and a word data latch.
The CPU stacks normal and address-error frames, switches stacks on privilege
changes and accepts autovectored interrupts at instruction boundaries.
Instruction-level tests exercise masking, level 7 edges and return to user mode.
Interrupt acknowledge timing, reset timing, floating bus behavior and phase
reads are provisional. VIA timer, VBlank and one-second flags feed level 1.
The RTC uses guest time and volatile PRAM. The SCC models initialization and
mouse interrupts; the NCR 5380 has no attached targets.

`floppy.blood` encodes both sides of all 80 cylinders with five speed zones,
sector interleave, zero tags and GCR checksums. The IWM and internal drive
model head selection, stepping, spin-up, write protection and ejection.
The reader approximates sync gaps as byte slots at 128 CPU clocks per byte.
Flux transitions, bit slip, speed changes during seeks and writes remain open.
The drive protocol and format draw on [Snow](https://github.com/twvd/snow)
(`core/src/mac/swim` and `floppy/src/macformat.rs`, MIT; see LICENSE).

The Python helper downloads SHA-256-pinned
[SingleStepTests/m68000](https://github.com/SingleStepTests/m68000/tree/64b253116a3de04aaac4346c43680960dc9b67e5)
fixtures (MIT, © 2024 SingleStepTests) into `~/.cache/bloodmac`.
It passes every verified file intact to the Blood runner.
`vectors.blood` checks data and address registers, both stack pointers, SR,
PC, both prefetch words, listed final memory, clocks, and ordered transfers
including address, data, direction, function code and start time.
These are MAME-generated expectations. Hardware traces remain necessary
for independent validation.

All 317,500 cases across 127 pinned files pass, including address exceptions.
The runner ignores undefined
data on aborted reads but checks address, direction, lanes and timing.
No coverage is implied for other addressing modes or instruction families.

## Development

`pkg/macplus` contains the machine and its tests. `app` owns the CLI,
native window and file access. See [BACKLOG.md](BACKLOG.md) for upcoming work
and [ROADMAP.md](ROADMAP.md) for completed milestones.

Enable the staged source check with `git config core.hooksPath .githooks`.
Review new files and their licenses before extending `scripts/source.py`.
Stage only reviewed sources, then run `python3 scripts/source.py --archive` to package the Git index under
`target/`. Inspect staged changes before sharing: a text check cannot
determine ownership. Retain [LICENSE](LICENSE) and [notices](THIRD-PARTY-NOTICES.md).

## Media

No Apple software is included in the project or covered by its MIT license.
Keep ROMs and disks outside the source tree. Reference images for local checks:

| Image | SHA-256 |
| --- | --- |
| Macintosh Plus v3 ROM | `dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7` |
| [System 6.0.5 System Tools, 800K](https://archive.org/details/apple-mac-os-6.0.5-3.5-800k.-7z) | `0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1` |
| Macintosh 128K original ROM (64 KiB) | `13fe8312cf6167a2bb4351297b48cc1ee29c523b788e58270434742bfeda864c` |
| Macintosh 512K original ROM (64 KiB) | `fe6a1ceff5b3eefe32f20efea967cdf8cd4cada291ede040600e7f6c9e2dfc0e` |
| Macintosh SE original ROM (256 KiB) | `0dea05180e66fddb5f5577c89418de31b97e2d9dc6affe84871b031df8245487` |
| Macintosh SE FDHD ROM (256 KiB) | `bb0cb4786e2e004b701dda9bec475598bc82a4f27eb7b11e6b78dfcee1434f71` |
| [System 6.0.8 HD Startup (raw 1.44MB)](https://archive.org/details/mac_MacOS_6.0.8) | `6861a10e435b378c17fbbfb68502dca6ce563d874bf2a575b13e3f08cd9a6c9e` |
| Macintosh SE/30 main ROM (256 KiB) | `79fae48e2d5cfde68520e46616503963f8c16430903f410514b62c1379af20cb` |
| Macintosh SE/30 built-in video ROM (8 KiB) | `8af892fd7fff89c2151bb3027f3dc61e531f24e4adb0e3face95c90daece4409` |
| Macintosh Classic ROM (512 KiB) | `c1c47260bacac2473e21849925fbfdf48e5ab584aaef7c6d54569d0cb6b41cce` |
| Toby Frame Buffer Card ROM (4 KiB) | `02261d5b8739352ead945de0fdccd3a364890fb67d75eb5449e4bd19e18c06fc` |
| Macintosh IIci ROM (512 KiB) | `0419966cfd7445680c0dd6ca78e8b1f4bc212e75caf56f4a5f523afa576ad3f2` |
| Macintosh IIsi ROM (512 KiB, `36B7FB6C`) | `b8b04d1478a609de89dd62e51165cc7ca5757f6f881e9770621d09af82890feb` |
| Macintosh II 800K v2 ROM (256 KiB, `9779D2C4`) | `97f2a22bdb8972bfcc1f16aff1ebbe157887c26787a1c81747a9842fa7b97a06` |
| Macintosh Classic II ROM (512 KiB) | `5e27acb45173a87e9dfd2c2a411f7cf521ff3cc8bfab083963cf4757d6ca289c` |
| Macintosh LC II ROM (512 KiB, `35C28F5F`) | `18c3de07ca15cf66dfbaa5984aca34b48a2d7b4d0d8c7656f79533899ccec0a0` |
| Macintosh Color Classic ROM (1 MiB, `ECD99DC0`) | `645a193a7817988f54ef0ec90b6ad882b698457600a41ec8d280bee94288c534` |
| [System 1.1 System Disk (raw 400K)](https://archive.org/details/mac-os-system-1.1-finder-1.1g-macintosh-system-disk-apr-1984-3.5-400k) | `b0a35cfb484dd91c70e5a5a16e382f1d1ec41b87b5f8ebeaddd8da643c8ce5ef` |
| [System 7.0.1 Compilation HD1 (SCSI hard disk)](https://archive.org/details/mac_MacOS_7.0.1_compilation) | `90ba6ea48dfb3d4f26f4f4ff939c667a1e2f33b37485840b4a04edf89e062139` |
