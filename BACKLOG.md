# Bloodmac backlog

Bloodmac covers **34 classic Macintosh models** across 1984–1996 (128K through
Color Classic II, PowerBook 100/140/170/520c/540c, Macintosh IIfx, **Quadra 700 /
650 / 800 / 900 / 950**, **Power Macintosh 6100 / 7100 / 8100**, and **Power
Macintosh 7500 / 8500**; System 1.0 through **Mac OS 9.1**, up to 128 MiB RAM
and 32-bit Millions of Colors; see [ROADMAP.md](ROADMAP.md)). Upcoming work is
organized by track:

## Track 3 (complete) — Portables & Macintosh IIfx

- [x] **Macintosh LC III / Color Classic II** — 32-bit clean Sonora/Ardbeg bus
  with up to 36 MiB RAM, 768 KiB VRAM, and `640×480` / `512×384` 16bpp Thousands
  of Colors (`lc3-*` / `cc2-*`, verified on 36 MiB Mac OS 7.5.3).
- [x] **24-bit NuBus Direct Color card** — Apple Macintosh Display Card 8•24
  (`341-0868.BIN` / JMFB, 1 MiB VRAM, `--video-rom PATH`, `--monitor 12|13|16|21`)
  supporting 24-bit Millions of Colors (`640×480`), 16" (`832×624`), and 21"
  (`1152×870`) displays on Mac II / IIx / IIcx / IIci / IIsi / IIfx.
- [x] **PowerBook 100 / 140 / 170** — clean-room M50753 PMU v1/v2 HLE + 640×400
  LCD + JAWS (`--model pb100`, `pb140-*`, `pb170-*`, verified on System 6.0.8,
  System 7.0.1, and 8 MiB Mac OS 7.5.3 with Control Strip).
- [x] **Macintosh IIfx** — OSS interrupt controller, SCSI DMA, and dual
  clean-room Rockwell 65C02 + Apple 343S1021 PIC IOPs (`iifx-*`, verified on
  1.44MB System 6.0.8 floppy, System 7.0.1, and 16 MiB Mac OS 7.5.3).

## Track 4 (remaining) — Engine speed & deep verification

- [x] **68030 interpreter hot-path speedups** — instruction fetch page cache,
  inline TLB + direct RAM/ROM fast-paths, streamlined IRQ gating, and
  in-package execution loops (~1.5–2.0× faster, reaching 53+ MIPS on IIci
  System 7.0.1 while remaining 100% bit-exact).
- [x] **68020/68030 ISA & FPU conformance expansion** — expanded conformance
  tests covering memory bitfields, `CAS2`, `CHK2`/`CMP2`, pre/post-indexed EAs,
  64-bit `MULS.L`/`DIVU.L`/`DIVSL.L`, `MOVEC`/stack banking, and 68882 FPU
  (fixing `FMOVEM.X -(An)` register order, `PMOVEFD TT0/TT1`, and `PMOVE TC`
  ATC prefetch).
- [x] **68020/68030/68040 SingleStepTests & 68040 speedups** — profiled
  Quadra 800 Mac OS 8.1 (`blood profile`) to **72+ MIPS** (`-18.5%` cycles,
  O(1) generation-tagged TLB, 8K dual-slot fills, hot/cold `fetch16`/`load`/
  `store`/`address` split, leaf `store()`, inline opcode fetch, full LTO) and
  verified **127/127** `SingleStepTests/m68000` fixture files (`102,000+` cases
  through the 68040 8K MMU via `python3 tools/conformance.py --mac30`), fixing
  `BTST Dn, #imm`, `NEGX` overflow (`V`), `DIVU`/`DIVS` overflow flags, and
  5 djMEMC/hw-id unaligned shift underflows.

## Track 5 (complete) — Daily-driver Usability, Native Launcher & File Sharing

- [x] **Host folder → Mac disk (`--share-dir PATH`)** — clean-room `caps: []`
  HFS (Mac OS Standard) volume synthesizer (`pkg/macplus/hfs.blood`) with
  MacBinary II/III `.bin`, AppleDouble `._`, and macOS native resource fork
  (`..namedfork/rsrc`) support + `.BloodSCSI` `dNeedTime`/`accRun` auto-mount
  so `"Bloodmac Share"` appears directly on System 6, System 7.5.3, and Mac OS
  8.1 desktops without disk-image tools.
- [x] **Native macOS Launcher & Interactive Toolbar** — two-pane `pkg/ui`
  machine launcher (`./target/bloodmac launch`, `play.command`) with 25-model
  ROM/disk auto-discovery and saved `launcher.cfg` profiles, live 36pt window
  toolbar (`Pause`, `Turbo`, `Save`, `Restore`, `Shot`, `Paste`, `Reset`,
  resolution badge), native `ui.Window.clipboard_read` & `set_title`, dynamic
  runtime display resizing, and verified Quadra EASC stereo FIFO + SONIC/NAT
  end-to-end integration tests on Blood `0.0.28`.

## Track 6 (complete) — Live Quadra SONIC Networking & Built-in NAT Bridge

- [x] **Quadra SONIC DP83932C DMA** — full CAM loading (`LCAM`), multi-fragment
  TX descriptor-ring gathering (`TXP`), RX descriptor-ring/RRA delivery with
  EOL re-check (`RXEN`/`RRRA`), and VIA2 Slot 9 Level 2 IRQ wired into
  `--eth-udp` and `--eth-nat` alongside NuBus DP8390 Ethernet.
- [x] **User-mode Ethernet NAT bridge (`--eth-nat`)** — zero-setup user-mode
  ARP, BOOTP/DHCP (`10.0.2.15/24`, gateway `10.0.2.2`, DNS `10.0.2.3`), ICMP
  Echo ping responder, UDP/DNS proxy, and non-blocking TCP NAT router
  (`app/net.blood` + bounded POSIX shims in `app/hostio.m`, blocking host
  loopback/link-local SSRF; no root or tun/tap).

## Track 7 — Next Hardware Frontier & Two-Way File Sharing

- [x] **Iconic 68k completions** — Macintosh Quadra 900/950 (dual 65C02 IOPs +
  Caboose/Egret + DAFB 2 MiB + dual ESP SCSI + EASC `0xB0` + 32-bit SONIC) and
  PowerBook 520c/540c (68LC040 + CSC 640×480 color LCD + PG&E serial PMU with
  dual smart batteries + 16-bit SONIC), plus ROM checksum auto-matching in the
  launcher and live `Floppy…` picker in the toolbar.
- [x] **Two-way Host ↔ Classic Mac file sharing (AFP-over-TCP)** — clean-room
  AFP 2.2 / DSI server inside `--eth-nat` (`10.0.2.2:548`, `app/afp.blood`)
  backed by `--share-dir DIR` with live read/write data forks, macOS native
  `..namedfork/rsrc` resource forks, `com.apple.FinderInfo` xattrs, and strict
  symlink/traversal confinement.
- [x] **0.3.0 PowerPC 601 & NuBus Power Mac** — clean-room `pkg/macppc` PowerPC
  601 CPU/MMU/FPU core and **Power Macintosh 6100 / 7100 / 8100** (PDM ROM
  `9FEB69B3`, Apple Nanokernel + 68LC040 emulator, AMIC SCSI DMA + 8100 dual
  Fast SCSI-2, SWIM3, Ariel II DRAM video, save/load state, interactive window,
  and Native Launcher — verified booting full-color Mac OS 7.5.3 Finder at ~80+
  PPC MIPS).

## Track 8 (complete — `0.3.1`) — PowerPC Peripherals & Universal PowerPC Mac OS 8.1

- [x] **PDM AWACS Audio DMA & MACE Ethernet NAT** — full PDM AWACS registers &
  AMIC Sound-Out DMA (`0x50F320C0`, DMA IRQ #8) streaming live audio, plus
  Am79C940 MACE Ethernet (`pkg/macppc/mace.blood`, bit-reversed PROM, AMIC TX
  & 48 KiB RX ring DMA) wired into `--eth-nat`, AFP 2.2 (`10.0.2.2:548`), and
  Native Launcher.
- [x] **SWIM3 Floppy Media Support** — `pkg/macppc/swim3.blood` SWIM3 controller
  + AMIC Floppy DMA (`0x50F32060..68`, VIA2 bit 5 & DMA IRQ #6) mounting both
  **1.44MB MFM** and **800K GCR** floppies live on Power Macintosh Finder.
- [x] **Universal PowerPC Mac OS 8.1 on Power Macintosh 6100 / 7100 / 8100** —
  calibrated PowerPC 601 `DEC` clock (`BoxFlag` `0x45`/`0x6A`/`0x3B`), true PDM
  HMC physical RAM bank mapping (up to 128 MiB across CPU/MMU/DMA), Launcher
  `.iso` CD-ROM discovery, and pinned Mac OS 8.1 Finder + SWIM3 floppy
  regressions (`tools/pm6100-test.sh`).

## Track 9 (complete — `0.4.0` / `0.4.1`) — PCI Power Macintosh & Mac OS 8.6–9.1

- [x] **PowerPC 604 CPU/MMU & TNT PCI Power Macintosh 7500 / 8500** — split
  IBAT/DBAT 604 CPU/MMU (`mftb`/`tlbia`/`tlbsync`, Book II `lwarx`/`stwcx.`,
  unconditional `LR` on untaken `bcl*`), Hammerhead, Bandit PCI, Chaos VCI,
  Control/RaDACal live CRTC 32-bit video (13"/16"), Grand Central I/O ASIC,
  16-ch DBDMA, MESH internal Fast SCSI-2 + Curio 53C94 external/CD-ROM SCSI,
  CUDA, SWIM3 DBDMA floppies, MACE DBDMA Ethernet (`--eth-nat` & AFP 2.2),
  AWACS DBDMA audio, 8 KiB NVRAM, save/load state, Native Launcher, and pinned
  **Mac OS 7.5.3 / 8.1 / 8.6 / 9.1** 32-bit Platinum Finder regressions
  (`tools/pm7500-test.sh`).
- [x] **PowerPC 604/601 interpreter hot-path optimizations (`0.4.1`)** —
  pre-decoded `rom32`, 256-entry resolved I-TLB/D-TLB RAM/ROM page bases, fused
  `run` loop, branchless `sext`/`ea_ra_or_zero`, inline `bctr`/`blr`/`bc`/hot
  `op 31`/`lhz`/`lhzu`, Control scanline rendering, and zero-copy SCSI CD/disk
  mounting (**107–117 MIPS** on PM7500/8500, **138.6 MIPS** on PM6100).

## Track 10 (complete) — Daily-Driver Usability & Interactive Polish

- [x] **Real-speed interactive PowerPC pacing** — decouple interactive PowerPC
  VBL & AWACS cadence (`frame_cycles`) from headless regression probes so
  interactive Power Mac 6100–8500 runs at ~60 MIPS (4× faster than the 15 MIPS
  boot-probe rate) with accurate 60 Hz cursor blink and audio timing.
- [x] **16-bit 44.1 kHz stereo CoreAudio** — upgrade `app/audio.m` to native
  16-bit stereo 44.1 kHz PCM with lossless PowerPC AWACS stereo streaming and
  smooth 2× interpolated upsampling for 8-bit 22 kHz Compact/68k sound.
- [x] **Full extended keyboard support** — widen ADB held-key tracking to all
  128 keycodes (`key_change_128` / `queue_adb_key_128`) so Forward Delete,
  Home/End, Page Up/Down, Help, keypad keys, right modifiers, and F1–F4 pass
  cleanly through ADB/Egret/CUDA/PMU/IOPs.
- [x] **Persistent writable hard disks, blank HD creator & live CD-ROM swap** —
  automatic per-disk `.bmov` writable SCSI overlays in the Launcher, separate
  Hard Disk + Extra CD-ROM slots in the Launcher, a clean-room blank formatted
  HFS hard disk creator (`New 128 MB HD` / `create-hd PATH [SIZE_MB]`), and
  live `CD…` runtime CD-ROM mounting + drag-and-drop `.iso`/`.toast` support
  in the interactive toolbar.

## Track 11 (complete) — PowerPC Deep Verification & SCSI Manager 4.3 Multi-Bus MESH

- [x] **PowerPC 601/604 ISA, IEEE-754 FPU & 604 MMU conformance suite** — audited
  and fixed `FPSCR_VXSOFT`/`FPSCR_VXSQRT`/`VXSNAN`/FMA invalid flags and
  bit-level `-0.0`-preserving `fnmadd`/`fnmsub`/`fnmadds`/`fnmsubs` negation in
  `pkg/macppc/fpu.blood`; added `pkg/macppc/conformance_tests.blood` covering
  FPU rounding/NaNs/`fsel`/`fctiw`/`mcrfs`, integer carry/overflow/wrapped
  rotates/byte-reversed & string load-stores, and 604 split IBAT/DBAT +
  secondary HTAB PTEG + cross-page DSI faults.
- [x] **Universal SCSI Manager 4.3 driver, TNT Open Firmware MESH fix &
  end-to-end AFP 2.2 verification** — fixed Grand Central's `0xF301A000`
  Machine ID register (LE bit 14 `/bandit/gc/mesh`, LE bit 13 `AAPL,7500` vs
  `AAPL,8500`), added a 972-byte clean-room universal SCSI Manager 4.3
  (`_SCSIAtomic` `$A089`, 512-byte `SCSIExecIOPB`, Bus 0 ↔ 1 retry, `UTableBase`
  free-slot scan) + Classic 1.0 (`_SCSIDispatch` `$A815`) fallback driver
  (`.BloodSCSI4`) for blank HDs and `--share-dir` volumes across all 34 Macs
  (verified mounting writable `create-hd` HDs + `.bmov` persistence on Mac Plus
  System 6.0.8, Power Mac 6100 Mac OS 8.1, Power Mac 8500 Mac OS 8.6, and Power
  Mac 7500 Mac OS 9.1), plus an end-to-end Power Mac 8500 MACE DBDMA +
  `--eth-nat` + AFP 2.2 integration test in `app/afp.blood`.

## Track 12 — Power Macintosh G3 (Beige "Gossamer") & Mac OS 9.2.2

- [ ] **Power Macintosh 9500 (Tsunami) & Power Macintosh G3 (Gossamer)** —
  PowerPC 750 (G3), dual Bandit / Grackle (MPC106) PCI bridges, PCI ATI 3D Rage
  II+ / Rage Pro graphics (`1024×768` / `1280×1024` 32-bit), Heathrow I/O ASIC,
  IDE/ATA DBDMA storage, and **Mac OS 9.2.2** (completing the entire 1984–2002
  Classic Mac OS arc).

## Track 13 (complete) — Standalone `Bloodmac.app` Bundle & GitHub Releases

- [x] **Standalone macOS `.app` bundle & release pipeline** — clean-room
  procedural `scripts/make-icon.py` (`Bloodmac.icns`, 16px–1024px Retina),
  `scripts/bundle-macos.sh` assembling and ad-hoc signing `Bloodmac.app` (with
  `Info.plist`, `.rom`/`.dsk`/`.img`/`.image`/`.hfv`/`.hda`/`.iso`/`.toast`/
  `.cdr` associations, and `--zip`/`--dmg` SHA-256 archives), app-bundle
  auto-launcher + Finder `kAEOpenDocuments` handler + writable Desktop/Cache
  defaults, CI bundle verification, and tagged Apple Silicon GitHub Releases
  (`.github/workflows/release.yml`).

## Track 14 — Mac OS 9 Performance, CD-DA Audio & HFS+ Storage

- [ ] **Mac OS 9 / PowerPC performance pass** — profile Mac OS 9.1/9.2.2 and add
  basic-block / threaded dispatch or further PowerPC 604/750 hot-path speedups
  beyond the current 60–117 MIPS to make Mac OS 9 feel closer to real G3 speed.
- [ ] **CD-DA (Red Book) audio & `.cue`/`.bin` CD images** — parse `.cue`/`.bin`
  multi-track CD images and stream Red Book audio tracks (`PLAY AUDIO(10)` /
  `PLAY AUDIO MSF` / `READ SUB-CHANNEL`) through the existing 16-bit 44.1 kHz
  stereo CoreAudio pipeline for classic Mac CD-ROM games.
- [ ] **HFS+ (`create-hd --hfsplus`) & larger writable disks** — clean-room
  HFS+ (Mac OS Extended) volume formatter for `create-hd` and the Launcher so
  Mac OS 8.1–9.2.2 can use larger writable volumes beyond classic HFS limits.

## Track 2 (complete — `0.2.0`) — 68040 Quadra family (Mac OS 7.5.3 – 8.1)

- [x] **68040 CPU / MMU / FPU core** (`MOVEC` 68040 regs, `MOVE16`, `CINV`/`CPUSH`,
  `PFLUSH`/`PTEST`, 3-level 4K/8K 68040 MMU, Format 7 Access Error + `RTE`,
  `FS*`/`FD*` opmodes, 4-byte `FSAVE`/`FRESTORE`, Line-F FPSP traps).
- [x] **Quadra 700 / 650 / 800** — DAFB / DAFB II 16/24-bit built-in video
  (`--monitor 12|13|16|21`), NCR 53C96 ESP SCSI + Turbo SCSI DMA, SONIC
  onboard Ethernet, djMEMC + IOSB, verified on Mac OS 7.5.3 and **Mac OS 8.1**
  (Appearance Manager, `tools/q700-test.sh`, `tools/q800-test.sh`).
