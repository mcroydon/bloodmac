# Bloodmac backlog

The machine list is in suggested bring-up order. Start with the Classic and
use the timing and regression work below to protect the models already shipped.
See [ROADMAP.md](ROADMAP.md) for completed milestones.

## Machine support

For each model, verify the no-disk prompt, a real disk boot to Finder, and
native mouse and keyboard input with an unmodified ROM.

- [ ] **Macintosh Classic** — reuse the SE FDHD’s 68000, monochrome display,
  ADB, and SWIM paths. Validate the Classic’s ROM, memory map, and timing.
- [ ] **Macintosh IIcx** — build on the SE/30’s 68030 core and ROM family.
  Add NuBus and one supported display card as the first color-video target.
- [ ] **Macintosh Classic II** — bring up its 68030 on the compact machine’s
  16-bit bus and support its Egret ADB controller.
- [ ] **Macintosh IIci** — reuse the desktop machine work and implement
  built-in color video after the IIcx display path is validated.

## Timing and compatibility

- [ ] Measure sustained frame pacing and input response on Apple Silicon,
  including native-window rendering. Keep guest traces and frame hashes
  stable across optimizations.
- [ ] Diagnose the 128K System 1.0 boot failure at `$FFFFFE`. Retain the
  passing System 1.1 boot and input regressions.
- [ ] Expand 68030 instruction, MMU, and FPU coverage and validate SE/30
  timing separately from the compact 68000 models.
- [ ] Compare Plus video fetches, RAM contention, audio DMA, VIA phase,
  interrupt acknowledgement, and peripheral RESET against hardware traces.
- [ ] Refine SE-family ADB and IWM/SWIM timing, floppy sensing, and keyboard
  and mouse behavior. Verify Sony drive timing and early-model disk PWM.

## Devices and usability

- [ ] Add live audio and verify volume control.
- [ ] Add writable floppy overlays with round-trip tests.
- [ ] Add a SCSI disk target and verify boot from it.
- [ ] Add persistent PRAM.
- [ ] Add serial communications.

## Next release

- [ ] Rerun the model boot and native input regressions and the separate
  68000 conformance suite. Document verified media and timing limitations.
- [ ] Build with the pinned Blood toolchain from a clean checkout. Audit
  the source archive and smoke-test it with externally supplied ROMs and
  disks. Exclude ROMs, disk images, test captures, fixtures, and binaries.
- [ ] Review the candidate locally before tagging or publishing.
