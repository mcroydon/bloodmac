# Bloodmac backlog

Bloodmac `0.1.6` covers 16 classic 68k Macs across 1984–1993 (128K through
Color Classic, System 1.0 through Mac OS 7.5.3; see [ROADMAP.md](ROADMAP.md)).
Upcoming work is organized into four tracks by impact:

## Track 1 (`0.1.6`, complete) — Usability, zero-friction media, AppleTalk SCC & save-states

- [x] **Z8530 SCC Level 4 interrupts (Active AppleTalk / LocalTalk)** — wired
  SCC TX/RX/External-Status Level 4 interrupts and SDLC `Sync/Hunt` + `TX
  Underrun/EOM` handshaking into `pkg/macplus` and `pkg/mac30` so unmodified
  System 7.1–7.5.5 disks boot out-of-the-box with AppleTalk active.
- [x] **Auto-wrap raw HFS `.dsk` volumes for `--scsi`** — detects raw HFS
  volumes (`LK` boot blocks / `BD` MDB without an Apple Partition Map) and
  wraps them in memory with an Apple Partition Map + 504-byte clean-room MIT
  68000 SCSI boot driver so Mini vMac / Basilisk II images boot directly via
  `--scsi` and `--scsi-id` (including non-destructive `--scsi-overlay` writes).
- [x] **Instant save-states / snapshots** — pure `caps: []` machine state
  serialization (`pkg/macplus/state.blood`, `pkg/mac30/state.blood`, `--state`,
  `--save-state`, `--load-state`, plus `F5` save / `F9` restore hotkeys) with
  bit-exact cycle/framebuffer determinism across all 16 classic Macs.
- [x] **Interactive UX & display options** — `--monitor 12|13` selector for
  V8/Ariel LC II (512×384 16bpp vs 640×480 8bpp), hard-reset hotkey
  (`Cmd+Shift+R` preserving PRAM and mounted disks), and runtime drag-and-drop
  floppy insertion in the macOS window.

## Track 2 (`0.2.0`) — 68040 Quadra family (Mac OS 7.5.5 – 8.1)

- [ ] **68040 CPU / MMU / FPU core** (`MOVE16`, `CINV`/`CPUSH`, 3-level 68040
  MMU, 68040 `FSAVE`/`FRESTORE` frames).
- [ ] **Quadra 700 / 800 / 650** — DAFB 16/24-bit built-in video, NCR 53C96 ESP
  SCSI, SONIC onboard Ethernet, reusing CUDA, ASC/EASC, SWIM, and SCC for
  Mac OS 7.5.5–8.1 (HFS+, Appearance Manager).

## Track 3 — High-reuse 68030 machines & 24-bit color

- [ ] **Macintosh LC III / Color Classic II** — 32-bit clean Sonora/V8 bus with
  up to 36 MiB RAM and 640×480 16-bit color for Mac OS 7.5.5–7.6.1.
- [ ] **24-bit NuBus Direct Color card** — Apple 8•24 / Toby-24 Millions of
  Colors and larger displays (`832×624` / `1152×870`) on Mac II/IIx/IIcx/IIci/IIsi.
- [ ] **PowerBook 100 / 140 / 170** (PMU + 640×400 LCD) and **Macintosh IIfx**
  (OSS + dual 6502 IOPs).

## Track 4 — Engine speed & deep verification

- [ ] **68030 interpreter hot-path speedups** — direct RAM fetch/load
  fast-paths and block/dispatch caching for snappy System 7.5.3 and 68040 boots.
- [ ] **68020/68030 SingleStepTests & hardware timing calibration** — expand
  `pkg/mac30` ISA conformance and calibrate timing against physical hardware traces.
