# Bloodmac roadmap

## 0.1.0 — macOS source release

- [x] Boot an unmodified Plus ROM and System 6.0.5 to Finder.
- [x] Double-click through to TeachText and type through the emulated keyboard.
- [x] Pass all 127 files at the pinned SingleStepTests revision.
- [x] Separate the machine from host services and package reviewed text files only.
- [x] Tag v0.1.0; hosted CI and GitHub Release remain separate checks.

## Next milestones

- [x] Introduce model-specific bus configuration and boot the 512Ke to Finder.
- [x] Add original Macintosh 128K/512K ROM mapping and single-sided 400K
  GCR. Verify both no-disk prompts and the 512K System 1.1 Finder.
- [x] Boot the original 128K ROM and 400K System 1.1 to Finder with mouse
  and keyboard. The spindle tracks the ASG's PWM output, with matching
  tachometer and byte cadence.
- [ ] Diagnose the System 1.0 disk's unmapped access at `$FFFFFE` on the 128K.
- [x] Boot SE FDHD with both 800K GCR and 1.44MB MFM and verify ADB input
  on both. Retain an independent no-disk check.
- [x] Boot the original Macintosh SE ROM and System 6.0.5 to interactive
  Finder with ADB keyboard and mouse; verify the no-disk prompt separately.
- [ ] Refine SE-family ADB, IWM/SWIM timing, and floppy sense behavior.
- [ ] Bring up the SE/30 on a separate 68030/32-bit bus core, VIA2 and
  slot-E monochrome video (with its separate 8 KiB video ROM); validate its
  ROM, boot disk and native inputs. `pkg/mac30` executes reset, VIA1 overlay
  removal, ROM checksum, early RAM POST, and the ASC startup register
  sequence. Next are VIA timers and interrupts and slot-E video initialization.
- [ ] Cut the next source release only after 128K, SE FDHD and SE/30 each
  have their own ROM, boot-media and UI regressions passing. Then rerun CPU
  conformance, check Apple Silicon frame pacing, and audit the source archive
  for ROMs, media, captures, fixture payloads and generated binaries before tagging.
- [ ] Separate CPU generations before attempting 68020/030 machines or color
  expansion buses; do not assume compact-video timing applies to them.
- Measure sustained frame pacing on an M2 at 7.8336 MHz, including input
  and display costs. Preserve guest traces and frame hashes across optimizations.
- Compare video fetches, RAM contention, audio DMA, VIA phase, interrupt
  acknowledge and peripheral RESET behavior with physical Plus traces.
- Refine keyboard and mouse timing. Add live audio and verify volume and disk PWM.
- Verify Sony drive timing and add writable disk overlays with round-trip tests.
- Add SCSI targets, serial communications and persistent PRAM.
