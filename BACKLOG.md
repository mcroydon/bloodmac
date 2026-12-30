# Bloodmac backlog

Bloodmac `0.2.0` covers **25 classic 68k Macs** across 1984–1993 (128K through
Color Classic II, PowerBook 100/140/170, Macintosh IIfx, and **Quadra 700 / 650 /
800**; System 1.0 through **Mac OS 8.1**, up to 128 MiB RAM and 24-bit Millions
of Colors; see [ROADMAP.md](ROADMAP.md)). Upcoming work is organized by track:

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
- [ ] **Full 68020/68030 SingleStepTests & hardware timing calibration** — run an
  external 68020/68030 instruction vector corpus against `pkg/mac30` and
  calibrate cycle timing against physical hardware traces.

## Track 2 (complete — `0.2.0`) — 68040 Quadra family (Mac OS 7.5.3 – 8.1)

- [x] **68040 CPU / MMU / FPU core** (`MOVEC` 68040 regs, `MOVE16`, `CINV`/`CPUSH`,
  `PFLUSH`/`PTEST`, 3-level 4K/8K 68040 MMU, Format 7 Access Error + `RTE`,
  `FS*`/`FD*` opmodes, 4-byte `FSAVE`/`FRESTORE`, Line-F FPSP traps).
- [x] **Quadra 700 / 650 / 800** — DAFB / DAFB II 16/24-bit built-in video
  (`--monitor 12|13|16|21`), NCR 53C96 ESP SCSI + Turbo SCSI DMA, SONIC
  onboard Ethernet, djMEMC + IOSB, verified on Mac OS 7.5.3 and **Mac OS 8.1**
  (Appearance Manager, `tools/q700-test.sh`, `tools/q800-test.sh`).
