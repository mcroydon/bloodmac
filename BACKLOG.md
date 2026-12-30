# Bloodmac backlog

System 7.0.1 support (`0.1.3`) is complete across Plus, SE, Classic, SE/30,
IIcx, IIci, and Classic II (see [ROADMAP.md](ROADMAP.md) for completed
milestones). Remaining items focus on multi-ID SCSI/CD-ROM, live serial &
NuBus Ethernet, additional 68k machines, and 68030 conformance.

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
