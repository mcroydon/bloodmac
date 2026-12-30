# Bloodmac backlog

`0.1.4` platform features (Multi-ID SCSI & CD-ROM, live serial PTY/TCP, NuBus
DP8390 Ethernet, clipboard paste UX polish, and 68030 conformance tests) are
complete (see [ROADMAP.md](ROADMAP.md)). Next up: upgrading the workspace to
**Blood `0.0.26`** and filling out the remaining 68k Macintosh models.

## Toolchain & additional 68k machines

- [ ] **Blood `0.0.26` toolchain upgrade** — bump `workspace.blood` and CI pin
  on the next toolchain pass.
- [ ] **High-reuse 68020/68030 models** — **Macintosh IIx**, **Macintosh IIsi**
  (RBV + Egret), **Macintosh LC / LC II** & **Color Classic** (V8/Ariel video),
  and original **Macintosh II**.
- [ ] **68040 Quadra family** — **Quadra 700 / 800 / 650** (68040 CPU/MMU/FPU,
  DAFB 16/24-bit video, NCR 53C96 ESP SCSI, SONIC Ethernet for System 7.5.5–8.1).
- [ ] **Macintosh IIfx & PowerBook 100 / 140 / 170** — OSS + dual 6502 IOPs
  (IIfx) and PMU + LCD controller (PowerBook).
- [ ] **24-bit NuBus Direct Color, save-states, and hardware timing** —
  16/24-bit NuBus display card, emulator snapshots, and physical hardware-trace
  timing calibration.
