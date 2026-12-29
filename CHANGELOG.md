# Changelog

## 0.1.1

- Add a Macintosh 512Ke model with 512 KiB RAM, mirrored 128 KiB ROM,
  absent SCSI controller, and separate boot and UI regressions.
- Add original Macintosh 128K and 512K profiles, 64 KiB ROM mapping, and
  PWM-controlled 400K GCR support. Both boot System 1.1 to Finder; the 128K
  has separate mouse and keyboard checks.
- Boot the Macintosh SE's unmodified 256 KiB ROM and System 6.0.5 to
  interactive Finder. Add SE overlay/bus timing, ADB keyboard/mouse and
  separate no-disk, Finder and UI regressions.
- Boot the Macintosh SE FDHD with both 800K GCR and 1.44MB MFM, including
  TeachText input tests on both disks.
- Boot the Macintosh SE/30 with its original main and video ROMs and
  either 1.44MB System 6.0.8 or 800K System 6.0.5. Add a separate
  68030 core, VIA timers, slot-E video, shared SWIM and ADB, and a
  native Finder input regression on 1.44MB.
- Select with `--model plus|512ke|128k|512k|se|se-fdhd` (Plus remains the default).
- Add an SE/30 Finder screenshot and document Bloodmac's experimental status.

## 0.1.0

First Macintosh Plus source candidate for macOS on Apple Silicon.

- 68000 interpreter with bus tracing, prefetch, exceptions and interrupts.
- 1 MiB machine with a monochrome raster, RTC and read-only 800K GCR drive.
- Native Blood window, guest cursor and US keyboard input.
- Headless diagnostics, PBM and WAV captures, CPU and local boot regressions.

Supply your own ROM and disk. Live sound, disk writes and SCSI targets
remain pending. Peripheral timing has not been verified on hardware.
