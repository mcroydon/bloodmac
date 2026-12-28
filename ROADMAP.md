# Bloodmac roadmap

## 0.1.0 — macOS source release

- [x] Boot an unmodified Plus ROM and System 6.0.5 to Finder.
- [x] Double-click through to TeachText and type through the emulated keyboard.
- [x] Pass all 127 files at the pinned SingleStepTests revision.
- [x] Separate the machine from host services and package reviewed text files only.
- [ ] Review the source archive and notices, verify hosted CI, then tag v0.1.0.

## Next milestones

- Measure sustained frame pacing on an M2 at 7.8336 MHz, including input
  and display costs. Preserve guest traces and frame hashes across optimizations.
- Compare video fetches, RAM contention, audio DMA, VIA phase, interrupt
  acknowledge and peripheral RESET behavior with physical Plus traces.
- Refine keyboard and mouse timing. Add live audio and verify volume and disk PWM.
- Verify Sony drive timing and add writable disk overlays with round-trip tests.
- Add SCSI targets, serial communications and persistent PRAM.
