# Bloodmac backlog

The immediate focus is **System 7** (`0.1.3`), starting with Classic II, IIci,
IIcx, and SE/30 floppy and SCSI boots, configurable RAM, writable SCSI
overlays, and 32-bit addressing / Virtual Memory validation. See
[ROADMAP.md](ROADMAP.md) for completed milestones.

## System 7 bring-up (next)

- [ ] **Configurable RAM (`--ram`)** — allow 1/2/4 MiB on compact 68000 models
  and 4/8/16 MiB on 68030 models (fixing Plus 2–4 MiB and IIci/IIcx/SE30/Classic II
  8–16 MiB layouts for System 7 and 32-bit mode).
- [ ] **Disk Copy 4.2 (`.image`) & runtime floppy swap** — unwrap 84-byte DC42
  headers in `app/` with checksum verification, and allow eject/swap of floppy
  images during interactive runs (for multi-disk System 7 installs).
- [ ] **Writable SCSI overlays (`--scsi-overlay`)** — persist modified 512-byte
  SCSI blocks in a non-destructive diff overlay (parallel to `--floppy-overlay`)
  and raise the SCSI image bound for multi-tens-of-MB System 7 volumes.
- [ ] **System 7.0.1 / 7.1 floppy boot regressions** — boot unmodified ROMs on
  **Macintosh Classic II** (first full Finder + Egret input check), **SE/30**,
  **IIcx**, and **IIci** with a System 7 Disk Tools image.
- [ ] **System 7 SCSI hard disk boot** — verify installing and booting a full
  System 7.0.1 / 7.1 volume from SCSI on IIci, IIcx, SE/30, and Classic II,
  including Monitors Control Panel color depth switching (1/2/4/8bpp) and
  Sound Manager playback.
- [ ] **32-bit addressing & 68030 Virtual Memory** — audit and verify 68030
  MMU page-fault exception frames (Format A/B bus-error retry), `PTEST`
  status bits, and Memory Control Panel 32-bit mode + VM on IIci and Classic II.
- [ ] **System 7 keyboard & Egret/ADB polish** — verify arrow keys, Function /
  Return / Delete / Escape / Shift-Option combinations, and PRAM persistence
  across warm restarts under System 7.

## Storage, networking, and devices

- [ ] **Multi-ID SCSI bus (IDs 0–6) & SCSI CD-ROM target** — support multiple
  targets (`--scsi-id N:PATH`) and CD-ROM (`READ TOC`, 2048-byte `READ(10)`,
  `INQUIRY` type 5) for System 7.5.x CD-ROM boot.
- [ ] **Live host serial transport** — bridge the Z8530 SCC TX/RX FIFOs to a
  macOS PTY or local TCP socket in `app/` (keeping `pkg/macplus` `caps: []`).
- [ ] **NuBus expansion** — support multiple NuBus slots and a DP8390 / SONIC
  Ethernet card for MacTCP and AppleTalk under System 7.

## Machines and verification

- [ ] **Additional 68k models** — Macintosh LC / LC II (V8/Ariel VDAC),
  Macintosh IIx, and 68040 Quadra bring-up (System 7.5–8.1).
- [ ] **68030 conformance & hardware timing** — add external 68030/MMU/FPU test
  vectors and calibrate compact/68030 timing against physical hardware traces.
