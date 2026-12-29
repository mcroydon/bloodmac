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
