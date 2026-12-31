# Bloodmac roadmap

See [BACKLOG.md](BACKLOG.md) for upcoming machines and engineering work.

## 0.1.0 — macOS source release

- [x] Boot an unmodified Plus ROM and System 6.0.5 to Finder.
- [x] Double-click through to TeachText and type through the emulated keyboard.
- [x] Pass all 127 files at the pinned SingleStepTests revision.
- [x] Separate the machine from host services and package reviewed text files only.
- [x] Tag v0.1.0; hosted CI and GitHub Release remain separate checks.

## 0.1.1 — multi-model source release

- [x] Introduce model-specific bus configuration and boot the 512Ke to Finder.
- [x] Add original Macintosh 128K/512K ROM mapping and single-sided 400K
  GCR. Verify both no-disk prompts and the 512K System 1.1 Finder.
- [x] Boot the original 128K ROM and 400K System 1.1 to Finder with mouse
  and keyboard. The spindle tracks the ASG's PWM output, with matching
  tachometer and byte cadence.
- [x] Boot SE FDHD with both 800K GCR and 1.44MB MFM and verify ADB input
  on both. Retain an independent no-disk check.
- [x] Boot the original Macintosh SE ROM and System 6.0.5 to interactive
  Finder with ADB keyboard and mouse; verify the no-disk prompt separately.
- [x] Boot the SE/30 on a separate 68030/32-bit bus core with both original
  ROMs, slot-E video and VIA interrupts. Pin no-disk, 800K and 1.44MB boot,
  and the 1.44MB Finder mouse and keyboard checks.
- [x] Tag and push v0.1.1.

## 0.1.2 — color Macs, Classic II, live audio, SCSI boot and persistence

- [x] Security hardening pass: bounded file reads, pointer/display bounds
  checks, `RTE` throwaway-frame bounds, and strict `caps: []` core isolation.
- [x] Performance pass: fast-path memory access, event-driven IRQ scheduling,
  and 68030 MMU software TLB preserving bit-exact traces and frame hashes.
- [x] Diagnose and fix the Macintosh 128K System 1.0 `$FFFFFE` boot failure
  while keeping System 1.1 regressions bit-identical.
- [x] Add **Macintosh Classic** (`--model classic`): 512 KiB ROM, 800K GCR and
  1.44MB MFM Finder boot, and native ADB mouse/keyboard regressions.
- [x] Add **Macintosh IIcx** (`iicx-play` / `iicx-probe`): NuBus slot 9 Toby
  color video (640×480, 1/2/4/8bpp CLUT), Finder boot on 800K & 1.44MB, and
  native input regression.
- [x] Add **Macintosh IIci** (`iici-play` / `iici-probe`): built-in RBV + VDAC
  640×480 color video, ASC FIFO mode, 68882 FPU (`pkg/mac30/fpu.blood`),
  long-format 68030 MMU descriptors & early-termination addition, Finder boot
  on 800K & 1.44MB, and native input regression.
- [x] Add **Macintosh Classic II** (`classic2-play` / `classic2-probe`):
  68030 without FPU on Eagle 24-bit bus, VISA/RBV, 512×342 monochrome video at
  `$009F9A80`, Egret 3-wire ADB/RTC/PRAM controller, no-disk prompt, 1.44MB
  startup-disk model check, and native Egret mouse/keyboard regression.
- [x] Expand 68030 ISA/MMU/FPU coverage (`MOVEC` all 8 regs, `MOVE USP`,
  `MOVES`, `CAS`/`CAS2`, `CHK.L`, `CHK2`/`CMP2`, `TRAPcc`, `TAS`, `PACK`/`UNPK`,
  memory shifts, `TT0`/`TT1`, `PLOAD`/`PFLUSH`/`PTEST`, 68882 FPU) and validate
  SE/30 timing, compact Mac `RESET`/interrupts, Sony drive timing, and PWM.
- [x] Add live CoreAudio output (`app/audio.m`) with VIA Port A and ASC
  hardware volume attenuation.
- [x] Add writable GCR and MFM floppy diff overlays (`--floppy-overlay`),
  persistent 256-byte PRAM (`--pram`), and Z8530 SCC TX/RX FIFOs with WR14
  local loopback (`--serial-loopback`).
- [x] Add NCR 5380 SCSI-1 hard disk target (`pkg/macplus/scsi.blood`, `--scsi`)
  with Pseudo-DMA and verify Macintosh Plus and SE/30 Finder boot directly from
  SCSI with no floppy inserted (`tools/scsi-test.sh`).

## 0.1.3 — System 7

- [x] Configurable RAM sizes (`--ram 1m|2m|4m|6m|8m|16m`) so Plus, SE, Classic,
  SE/30, IIcx, IIci, and Classic II meet System 7 memory and 32-bit addressing setups.
- [x] Boot System 7.0.1 to Finder on **Macintosh Plus (4m)**, **SE**, **Classic**,
  **SE/30 (4m/8m/16m)**, **IIcx (Toby 1/8bpp)**, **IIci (RBV 1/2/4/8bpp)**, and
  **Macintosh Classic II (2m/4m/6m)**, including full Classic II Finder + Egret
  mouse/keyboard native UI verification (`BLOODMAC_MODEL=classic2-s7 sh tools/ui-test.sh`).
- [x] Add writable SCSI diff overlays (`--scsi-overlay`, up to 256 MiB images),
  Disk Copy 4.2 (`.image`) unwrapping with checksum verification, and runtime
  floppy swapping (`--swap-floppy`, F12 / Cmd+Opt+E / guest-eject auto-swap).
- [x] Validate System 7 32-bit addressing (IIci `--ram 16m`, PRAM `$8A`) and
  68030 Virtual Memory primitives (Format B bus-error retry frames with `An`
  rollback, `PTEST` `A` bit & full `MMUSR` bits, `U`/`M` PTE updates, indirect
  descriptors, supervisor-only `S` bit, `PMOVE`/`PFLUSH`/`PLOAD`).
- [x] Verify System 7 Sound Manager / startup chime capture, non-parity IIci
  VIA1 board ID (`0xEF`) eliminating warm-boot parity alerts, persistent PRAM
  across restarts (RTC & Egret 68HC05), ADB Control/arrow keys, and pinned
  System 7 headless & native UI regressions (`tools/sys7-test.sh`).

## 0.1.4 — Multi-ID SCSI & CD-ROM, networking, UX polish and 68030 verification

- [x] Multi-ID SCSI bus (IDs 0–6) and AppleCD SC / Sony CDU-8003A SCSI CD-ROM
  target (`READ TOC`, 2048-byte `READ(10)`, `MODE SELECT` block-size switching,
  `INQUIRY` type 5, `--scsi-id`, `--scsi-cd`, `--scsi-cd-id`).
- [x] Live host serial transport (`--serial-pty`, `--serial-tcp PORT`) bridging
  Z8530 SCC TX/RX FIFOs to a macOS PTY or `127.0.0.1` TCP socket via `app/hostio.m`.
- [x] NuBus Slot A DP8390 Ethernet card (`pkg/mac30/ethernet.blood`, valid
  NuBus Declaration ROM, 16 KiB shared RAM, RX/TX rings, Remote DMA, Slot A IRQ,
  `--ethernet`, `--eth-udp LOCAL:REMOTE`) for MacTCP and AppleTalk under System 7.
- [x] Interactive UX polish (window title bar RAM & device status, host
  clipboard paste into guest via `F11` / `Cmd+Shift+V`) and expanded 68030
  ISA/MMU/FPU conformance tests (fixing `TRAPF`).

## 0.1.5 — Blood 0.0.26, Mac II / IIx / IIsi, V8/Ariel LC II & Color Classic (Mac OS 7.5.3)

- [x] Upgrade workspace toolchain and CI to **Blood `0.0.26`**.
- [x] Add **Macintosh IIx** (`iix-play` / `iix-probe` / `iix-ui-test`): VIA1
  `PA6=0` + VIA2 `PB3=0` (`boxMacIIx`), Toby 640×480 color video, System 6.0.5/6.0.8
  and 8 MiB System 7.0.1 (1/8bpp) Finder regressions (`tools/iix-test.sh`).
- [x] Add & verify **Macintosh IIsi** (`iisi-play` / `iisi-probe` / `iisi-ui-test`):
  unmodified 512 KiB ROM (`36B7FB6C`), RBV + VDAC 640×480 color video, Egret
  3-wire ADB/RTC/PRAM, RBV `rIFR` clear fix & ASC FIFO half-empty/empty edge
  interrupts, System 6.0.8 and 8 MiB System 7.0.1 (1/8bpp) Finder (`tools/iisi-test.sh`).
- [x] Add & verify original **Macintosh II** (`mac2-play` / `mac2-probe` /
  `mac2-ui-test`): unmodified 256 KiB 800K v2 ROM (`9779D2C4`), 68851 PMMU
  `PMOVE TC, An` register support, 800K IWM floppy, Toby 640×480 NuBus color
  video, System 6.0.5 and 8 MiB System 7.0.1 (1/8bpp) Finder (`tools/mac2-test.sh`).
- [x] Add V8/Ariel 512×384 color video (512 KiB VRAM, 1/2/4/8bpp CLUT + 16bpp
  RGB555 Thousands of Colors) and **Macintosh LC II** (`lc2-play` / `lc2-probe` /
  `lc2-ui-test`): unmodified 512 KiB ROM (`35C28F5F`), up to 10 MiB RAM, System
  6.0.8 and System 7.0.1 (1/8/16bpp) Finder (`tools/lc2-test.sh`).
- [x] Add **CUDA** 3-wire controller and **Macintosh Color Classic** (`cc-play` /
  `cc-probe` / `cc-ui-test`): unmodified 1 MiB ROM (`ECD99DC0`), Spice/V8 +
  Ariel 512×384 color video, up to 10 MiB RAM, and full **Mac OS 7.5.3** 8bpp
  (256-color) & 16bpp (Thousands of Colors) Finder (`tools/cc-test.sh`).

## 0.1.6 — Usability, zero-friction media, AppleTalk SCC & save-states

- [x] Wire Z8530 SCC Level 4 interrupts (TX/RX/External-Status) and SDLC
  LocalTalk `Sync/Hunt` + `TX Underrun/EOM` handshaking into `pkg/mac30` so
  unmodified System 7.1–7.5.5 disks boot with AppleTalk active out-of-the-box.
- [x] Auto-wrap raw HFS `.dsk` volumes on `--scsi` / `--scsi-id` with an
  in-memory Apple Partition Map and 504-byte clean-room MIT 68000 SCSI boot
  driver (including `--scsi-overlay` round-trips).
- [x] Add pure `caps: []` instant save-states / snapshots (`--save-state`,
  `--load-state`, `--state`, plus `F5` save / `F9` restore hotkeys) verified
  bit-exact on Macintosh Plus, LC II, and Color Classic Mac OS 7.5.3.
- [x] Add `--monitor 12|13` selector for V8/Ariel LC II (512×384 vs 640×480),
  hard-reset hotkey (`Cmd+Shift+R`), and runtime drag-and-drop floppy insertion
  in the macOS window.

## 0.1.7 — 2× 68030 speedup, ISA verification, LC III, Color Classic II & 24-bit Direct Color

- [x] **68030 interpreter hot-path optimizations**: 1-entry instruction fetch
  page cache, inline TLB + direct RAM/ROM fast-paths in `load`/`store`,
  streamlined IRQ gating, and in-package `run_steps`/`run_until_cycle` loops
  (~1.5–2.0× faster, reaching 53+ MIPS on IIci System 7.0.1 with 100% bit-exact
  hashes).
- [x] **Expanded 68020/68030 ISA, MMU & FPU conformance**: added tests for
  memory bitfields, `CAS2`, `CHK2`/`CMP2`, pre-indexed EAs, 64-bit `MULS.L` /
  `DIVU.L` / `DIVSL.L`, `MOVEC`/stack banking, and 68882 FPU, fixing
  `FMOVEM.X -(An)` register order, `PMOVEFD TT0/TT1`, and `PMOVE TC` ATC
  prefetch.
- [x] Add **Sonora ASIC** and **Macintosh LC III** (`lc3-play` / `lc3-probe` /
  `lc3-ui-test`): 1 MiB ROM (`ECBBC41C`), Egret ADB/PRAM, up to **36 MiB RAM**,
  768 KiB VRAM, `--monitor 12|13` (`512×384` / `640×480` up to 16bpp Thousands
  of Colors), verified on 36 MiB Mac OS 7.5.3 (`tools/lc3-test.sh`).
- [x] Add **Macintosh Color Classic II** (`cc2-play` / `cc2-probe` /
  `cc2-ui-test`): 1 MiB ROM (`EDE66CBD`), CUDA ADB/PRAM, up to **36 MiB RAM**,
  768 KiB VRAM, `512×384` up to 16bpp Thousands of Colors, verified on 36 MiB
  Mac OS 7.5.3 (`tools/cc2-test.sh`).
- [x] Add **Apple Macintosh Display Card 8•24** (`341-0868.BIN` / JMFB, 1 MiB
  VRAM, `--video-rom PATH`, `--monitor 12|13|16|21`): true **24-bit Millions of
  Colors** Direct Color (`640×480` on IIci 32-bit mode with System 7.0.1 &
  Mac OS 7.5.3) plus `16"` (`832×624`) and `21"` (`1152×870`) displays on
  Mac II / IIx / IIcx / IIci / IIsi (`tools/video824-test.sh`).

## 0.1.8 — PowerBook 100 / 140 / 170 & Macintosh IIfx (Track 3 complete)

- [x] Add clean-room **Apple M50753 PMU v1/v2 HLE** (`pkg/macplus/pmu.blood`,
  `caps: []`): VIA Port A + `PMREQ`/`PMACK` handshake, `VIA1 CB1` interrupts,
  ADB host/autopoll, RTC, PRAM/XPRAM, AC charger & battery status, and
  save-state serialization.
- [x] Add **Macintosh PowerBook 100** (`--model pb100`): unmodified 256 KiB ROM
  (`96645F9C`), 68000 CPU, 640×400 monochrome LCD, 2–8 MiB RAM, SuperDrive
  floppy, SCSI, and PMU v1, verified on 1.44MB System 6.0.8 and System 7.0.1
  SCSI Finder (`tools/pb100-test.sh`).
- [x] Add **Macintosh PowerBook 140 & 170** (`pb140-*` / `pb170-*`): unmodified
  1 MiB ROM (`420DBFF3`), JAWS clock/memory controller (16 MHz no-FPU PB140;
  25 MHz + 68882 FPU PB170), 640×400 monochrome LCD, 2–8 MiB RAM, and PMU v2,
  verified on System 7.0.1 and 8 MiB **Mac OS 7.5.3** Finder with PowerBook
  Control Strip (`tools/pb-test.sh`).
- [x] Add **Macintosh IIfx** (`iifx-*`): unmodified 512 KiB ROM (`4147DD77`),
  OSS programmable interrupt controller, SCSI DMA, dual clean-room Rockwell
  65C02 + Apple 343S1021 PIC IOPs (`pkg/mac30/iop.blood`, executing Apple's
  ROM-uploaded SCC and SWIM/ADB firmware with 1-wire ADB and PIC DMA — zero
  external IOP ROM blobs), 4–128 MiB RAM, verified on 1.44MB System 6.0.8
  floppy, System 7.0.1 save/load round-trip, and 16 MiB **Mac OS 7.5.3** Finder
  (`tools/iifx-test.sh`).

## 0.2.0 — 68040 Quadra family & Mac OS 8.1 (Track 2 complete)

- [x] Add clean-room **Motorola 68040 CPU / MMU / FPU core** (`pkg/mac30`):
  68040 `MOVEC` (`TC`/`ITT0`/`ITT1`/`DTT0`/`DTT1`/`MMUSR`/`URP`/`SRP`, 68040
  `CACR` mask, illegal `CAAR`), `CINV`/`CPUSH`, `PFLUSH`/`PFLUSHA`/`PTEST`,
  `MOVE16`, 3-level 4K/8K page tables with indirect descriptors and `U`/`M`
  updates, Format 7 (60-byte) Access Error stack frames + `RTE` Format 3/7,
  68040 `FS*`/`FD*` single/double FPU opmodes, 4-byte `FSAVE`/`FRESTORE` Idle
  frames, and Line-F FPSP traps for unimplemented transcendentals.
- [x] Add clean-room **Quadra hardware devices** (`pkg/mac30/quadra.blood`,
  `caps: []`): Apple **DAFB / DAFB II** (djMEMC) built-in color video (2 MiB
  VRAM ver 1 / 1 MiB VRAM ver 3, 1/2/4/8/16bpp Thousands & 24bpp Millions of
  Colors, `--monitor 12|13|16|21`, Swatch VBL IRQ), **NCR 53C96 ESP SCSI** +
  16/32-bit Turbo SCSI Pseudo-DMA (with 32 KiB chunking in our clean-room
  68000 SCSI boot driver), and **DP83932C SONIC** Ethernet + bit-reversed Apple
  MAC PROM.
- [x] Add **Macintosh Quadra 700** (`q700-*`): unmodified 1 MiB ROM
  (`420DBFF3`), 4–128 MiB RAM, DAFB 2 MiB VRAM, verified on no-disk, 16 MiB
  Mac OS 7.5.3, and **Mac OS 8.1** Finder (1bpp & 24-bit Millions of Colors;
  `tools/q700-test.sh`).
- [x] Add **Macintosh Quadra 650 & Quadra 800** (`q650-*`, `q800-*`): unmodified
  1 MiB ROM (`F1ACAD13`), djMEMC + IOSB + DAFB II 1 MiB VRAM, 4–128 MiB RAM,
  verified on no-disk, 16 MiB Mac OS 7.5.3 save/load round-trip, and **Mac OS
  8.1** Finder (8bpp, 16bpp Thousands of Colors, and 16" `832×624`;
  `tools/q800-test.sh`).

## 0.2.1 — File sharing, UX controls, Quadra SONIC DMA & built-in NAT (Tracks 5 & 6)

- [x] Add clean-room `caps: []` HFS volume synthesizer (`pkg/macplus/hfs.blood`)
  and `--share-dir DIR`: mounts any host folder as `"Bloodmac Share"` on the
  Classic Mac desktop (System 6, System 7.5.3, Mac OS 8.1) with MacBinary II/III
  `.bin`, AppleDouble `._`, and macOS resource fork support via `.BloodSCSI`
  `accRun` (`diskEvt`) auto-mounting.
- [x] Add interactive UX upgrades (`app/window.blood`): dynamic runtime display
  resizing when the guest switches resolution, Pause/Resume (`F6` /
  `Cmd+Shift+P`), Turbo speed toggle (`F7` / `Cmd+Shift+T`), and instant
  screenshot capture (`F8` / `Cmd+Shift+S`).
- [x] Add full **Quadra SONIC DP83932C DMA** (`pkg/mac30/quadra.blood`): `LCAM`
  CAM loading, multi-fragment `TXP` descriptor gathering, `RRRA`/`RXEN` RX
  descriptor-ring delivery with EOL re-check, and VIA2 Slot 9 Level 2 IRQ.
- [x] Add **built-in user-mode Ethernet NAT bridge** (`--eth-nat`, `app/net.blood`
  + bounded non-blocking POSIX shims in `app/hostio.m`): ARP, BOOTP/DHCP
  (`10.0.2.15/24`, gateway `10.0.2.2`, DNS `10.0.2.3`), ICMP Echo responder,
  UDP/DNS proxy, and TCP NAT proxy working out-of-the-box for both NuBus DP8390
  and Quadra SONIC Ethernet with no root or tun/tap.

## 0.2.2 — Blood 0.0.28, Native Launcher, Live Toolbar & Quadra Polish

- [x] Upgrade workspace toolchain, `package.lock`, and CI to **Blood `0.0.28`**,
  replace custom Objective-C pasteboard FFI with native `ui.Window.clipboard_read`,
  wire `ui.Window.set_title` live `[Paused]`/`[Turbo]` indicators (fixing post-boot
  manual turbo toggle), and clean up dead code (`blood --frozen lint --dead`: 0
  lint findings, 0 dead definitions).
- [x] Add **native macOS Machine Launcher** (`app/launcher.blood`, `./target/bloodmac
  launch` & `play.command`): two-pane `pkg/ui` picker across all 25 classic Macs
  with native macOS **Choose Folder…** (`NSOpenPanel`) picker, automatic ROM and
  dynamic `.dsk`/`.img`/`.image`/`.hfv`/`.hda` discovery, RAM/monitor/disk/NAT/
  share-dir/snapshot selectors, keyboard navigation, and persistent `launcher.cfg`.
- [x] Add **live interactive emulator toolbar** in the 36-point window strip
  (`Pause`/`Resume`, `Turbo`, `Save`, `Restore`, `Shot`, `Paste`, `Reset`, live
  resolution readout) routed via `ui.Window.route_event_with` while keeping
  automated `ui-test` geometry pixel-identical.
- [x] Calibrate **Mac OS 7.5–8.1 ADB cursor tracking** (30 Hz critically damped
  non-stacking controller with 1px deadband eliminating Quadra 800 cursor orbit),
  scale `boot_turbo` & snapshot read limits (up to 160 MiB) for 64/128 MiB RAM
  (with RAM-keyed auto-snapshots), and add end-to-end tests for **Quadra 800
  SONIC DMA ↔ `NatRouter`**, **IIci NuBus DP8390 ↔ `NatRouter`**, **128 MiB RAM**,
  and **Quadra 800 EASC stereo FIFO audio** + VIA2 CB1 IRQ.

## 0.2.3 — Quadra 900/950, PowerBook 520c/540c, AFP 2.2 File Sharing & 68040 Speedups

- [x] **Macintosh Quadra 900 & Quadra 950** (`q900-*`, `q950-*`): unmodified
  1 MiB ROMs (`420DBFF3` / `3DC27823`), 68040 CPU/MMU/FPU (`MOVEP`, `FGETEXP`/
  `FGETMAN`, Level-4 IRQ at IPL 3), Dual 65C02 IOPs (SCC + ISM/SWIM/ADB),
  Caboose/Egret, DAFB 2 MiB, Dual ESP SCSI, EASC `0xB0`, 32-bit SONIC, Z8530
  BRG zero-count IRQ, verified on Mac OS 7.5.3 & 8.1 (`tools/q900-test.sh`).
- [x] **Macintosh PowerBook 520c & 540c (Blackbird)** (`pb520c-*`, `pb540c-*`):
  unmodified 2 MiB ROM (`B6909089`), 68LC040 CPU/MMU, Apple CSC 640×480 color
  LCD (`pkg/mac30/csc.blood`), PG&E serial PMU with dual smart batteries
  (`0x6f`), NCR 53C80 SCSI, 16-bit SONIC, verified on Mac OS 7.5.3 & 8.1
  (`tools/pb500-test.sh`).
- [x] **Launcher ROM checksum auto-matching & live toolbar `Floppy…` picker**
  (`NSOpenPanel` runtime floppy insertion across all 29 classic Macs).
- [x] **Two-way Host ↔ Classic Mac file sharing (AFP 2.2 over TCP/DSI)** inside
  `--eth-nat` (`10.0.2.2:548`, `app/afp.blood`) backed by `--share-dir DIR` with
  live read/write data forks, native macOS `..namedfork/rsrc` resource forks,
  `com.apple.FinderInfo` xattr preservation, and strict path confinement.
- [x] **68040 hot-path speedups & deep 68020/68030/68040 verification**:
  profiled Quadra 800 Mac OS 8.1 with `blood profile`, reaching **72+ MIPS**
  (wall time `6.34s → 4.97s`, `-18.5%` CPU cycles via O(1) generation-tagged
  TLB, 8K dual-slot fills with `ITT0 != DTT0` safety, hot/cold `fetch16`/`load`/
  `store`/`address` split, leaf `store()`, inline opcode fetch, and full LTO),
  and verified **127/127** `SingleStepTests/m68000` fixture files (**102,000+**
  cases through the real 68040 8K MMU via `vectors30` / `conformance.py --mac30`),
  fixing `BTST Dn, #imm`, `NEGX` overflow (`V`), `DIVU`/`DIVS` overflow flags,
  and 5 djMEMC/hw-id unaligned register shift underflows.

## 0.3.0 — PowerPC 601 & NuBus Power Macintosh

- [x] **Clean-room `pkg/macppc` PowerPC 601 CPU, FPU & MMU (`caps: []`)**:
  full 32-bit PowerPC integer ISA + POWER/601 legacy extensions (`MQ`,
  `RTCU`/`RTCL`, `DEC`, `PVR = 0x00010001`, `mul`/`div`/`divs`/`abs`/`nabs`/
  `doz`/`maskg`/`maskir`/`rlmi`/`lscbx`/`slq`..`sraiq`, `lwarx`/`stwcx.`,
  `dcbz`), bit-exact IEEE-754 FPU (single/double/FMA/compares/all 4 `FPSCR[RN]`
  rounding modes), and MPC601 MMU (4 unified BAT pairs, 16 segment registers
  with `T=1` direct-store & `N=1` no-execute, primary/secondary HTAB walker with
  `R`/`C` updates, O(1) generation-tagged software TLB).
- [x] **PDM Motherboard & Unmodified ROM Boot (`9FEB69B3`)**: HMC 35-bit serial
  configuration, AMIC Mode 1 dual-edge CPU IRQ controller (`0x50F2A000`),
  VIA1 + CUDA, VIA2/Slot/DMA IRQ routing, Ariel II RAMDAC + DRAM framebuffer at
  physical `0x00000000` (`640×480` & `832×624`, 1/2/4/8/16bpp), SWIM3 floppy
  controller, NCR 53C96 ESP SCSI + AMIC SCSI DMA, and Power Mac 8100 dual-SCSI
  (`esp1` Fast SCSI-2 on VIA2 IRQ bit 6 / DREQ bit 2).
- [x] **Power Macintosh 6100, 7100 & 8100 Interactive Window, State & Launcher**:
  boots unmodified 4 MiB PDM ROM through Apple's Nanokernel + built-in 68LC040
  emulator to both blinking `?` floppy and full-color **Mac OS 7.5.3** Finder at
  ~80+ PPC MIPS (`tools/pm6100-test.sh`), with `pm6100-play`/`pm7100-play`/
  `pm8100-play`, CUDA/ADB mouse/keyboard tracking via read-only MMU `MTemp` peek,
  `"BMST"` kind=3 save/load state, and Native Launcher integration (32 classic Macs).

## 0.3.1 — PowerPC Peripherals & Universal PowerPC Mac OS 8.1

- [x] **PDM AWACS Audio DMA & Live Sound** (`pkg/macppc/pdm.blood`,
  `app/window.blood`): full AWACS registers (`0x50F14000..1F`), AMIC Sound-Out
  DMA (`0x50F320C0`, DMA IRQ #8) reading dual 16-bit BE stereo buffers from
  HMC-mapped RAM and downsampling to live CoreAudio output for startup chimes
  and system alerts.
- [x] **PDM Am79C940 MACE Ethernet + AMIC DMA + `--eth-nat` / AFP 2.2**
  (`pkg/macppc/mace.blood`, `app/window.blood`, `app/launcher.blood`): bit-reversed
  Ethernet Address PROM (`0x50F08000` with XOR-FF checksum), Am79C940 MACE
  registers (`0x50F0A000`), AMIC TX DMA (`0x50F31C20`, DMA IRQ #4) & 48 KiB RX
  descriptor-ring DMA (`0x50F32028..34`, DMA IRQ #5 with 8-byte AMIC header +
  CRC-32 FCS), wired into `--eth-nat`, `--eth-udp`, AFP 2.2 (`10.0.2.2:548`),
  and Native Launcher, with end-to-end ARP/DHCP integration test.
- [x] **PDM SWIM3 Floppy Media Support** (`pkg/macppc/swim3.blood`): full SWIM3
  register set (`0x50F16000` stride `0x200`), Sony SuperDrive sense/strobe,
  async seek/sector completion via VIA2 bit 5 IRQ, and AMIC Floppy DMA
  (`0x50F32060..68`, DMA IRQ #6) supporting both **1.44MB MFM** and **800K GCR**
  (8-to-6 hardware nibble translation) floppies mounting live on the desktop
  (including toolbar `Floppy…` picker and drag-and-drop).
- [x] **Universal PowerPC Mac OS 8.1 on Power Macintosh 6100, 7100 & 8100**:
  calibrated PowerPC 601 `DEC` clock (`BoxFlag` `0x45` 6100/60, `0x6A` 7100/66,
  `0x3B` 8100/80), true PDM HMC physical RAM bank mapping (8 MiB Bank 0 +
  6100 `0x08000000` / 7100-8100 `0x01000000+` SIMM banks up to 128 MiB across
  CPU, MMU, and all 4 AMIC DMA engines), Launcher `.iso`/`.toast`/`.cdr` CD-ROM
  auto-discovery, and pinned deterministic **Mac OS 8.1** Platinum Finder +
  live 1.44MB/800K SWIM3 floppy mount regressions (`tools/pm6100-test.sh`).

## 0.4.0 — PCI Power Macintosh & Mac OS 8.6–9.1

- [x] **PowerPC 604 CPU / MMU Upgrades** (`pkg/macppc/cpu.blood`,
  `pkg/macppc/mmu.blood`): split 4×IBAT + 4×DBAT (`0x210..0x21F`) with separate
  instruction/data BAT translation, `mftb`/`mftbu`/`mtspr TBL/TBU`, `tlbia`,
  `tlbsync`, `PVR = 0x00040103`, unconditional `LR` updates on untaken
  `bcl`/`bclrl`/`bcctrl`, and Book II `lwarx`/`stwcx.` reservation semantics.
- [x] **TNT PCI Motherboard & Peripherals** (`pkg/macppc/tnt.blood`,
  `pkg/macppc/dbdma.blood`, `pkg/macppc/mesh.blood`): Hammerhead memory
  controller (up to 128 MiB RAM), Bandit PCI host bridge, Chaos VCI bus,
  Control/RaDACal display controller (4 MiB VRAM, live CRTC `640×480` &
  `832×624`, 8/16/**32-bit Millions of Colors**), Grand Central I/O ASIC with
  16-channel DBDMA (`ACTIVE` state transitions, GC `CLEAR` channel IRQ ack,
  ch 0 `S5` DREQ wiring), Apple MESH internal Fast SCSI-2 (`0xF3018000`,
  DBDMA ch 10), Curio 53C94 external/CD-ROM SCSI (`0xF3010000`, DBDMA ch 0,
  byte-granularity DMA), CUDA, SWIM3 DBDMA ch 1 (800K GCR & 1.44MB MFM
  floppies), MACE DBDMA ch 2/3 Ethernet (`--eth-nat` & AFP 2.2), AWACS DBDMA
  ch 8/9 stereo audio (`CODEC_STAT` rev 2), 8 KiB NVRAM, and `"BMST"` kind=4
  save/load state.
- [x] **Power Macintosh 7500 & 8500 — Mac OS 7.5.3, 8.1, 8.6 & 9.1**: boots the
  unmodified 4 MiB Apple TNT ROM (`960FC647`) to blinking `?` floppy,
  **Mac OS 7.5.3** (save/load round-trip), **Mac OS 8.1** (13"/16", 128 MiB RAM,
  live SWIM3 1.44MB/800K floppy mounts, dual MESH + Curio SCSI), **Mac OS 8.6**,
  and **Mac OS 9.1** 32-bit Platinum Finder (`tools/pm7500-test.sh`), wired into
  `pm7500-play`/`pm8500-play` and the Native Launcher (34 classic Macs).

## Future milestones

- [ ] **Power Macintosh 9500 (Tsunami) & Power Macintosh G3 (Gossamer / Beige G3)**:
  dual Bandit PCI bridges, ATI Mach64 / Rage II+ PCI video, PowerPC 750 (G3)
  L2CR & Heathrow I/O ASIC, IDE/ATA storage, and Mac OS 9.2.2.
