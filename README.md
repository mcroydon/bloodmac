# Bloodmac

A Macintosh Plus emulator with a native Blood 0.0.25 window and headless tools.
The unmodified Macintosh Plus v3 ROM boots a read-only 800K System 6.0.5
System Tools image to Finder with 1 MiB of RAM. There are no ROM patches
or Toolbox trap replacements.

## Interactive Macintosh

On macOS, double-click `play.command` with the two reference images in
`~/Library/Caches/bloodmac/`, named `plus-v3.rom` and `System Tools.img`.
For other paths:

```sh
blood pkg fetch
sh scripts/build.sh
./target/bloodmac play /path/to/plus-v3.rom "/path/to/System Tools.img"
```

Use Blood 0.0.25 on Apple Silicon with macOS 15+ and Clang 16+.
`blood pkg fetch` installs the locked dependencies before the frozen build.
Startup runs accelerated for 4,400 guest frames, then targets the Plus
refresh rate. Double-click System Tools, then TeachText, to try typing.
Close the window to stop. The disk is **read-only**. Unsaved documents
disappear when you quit. Live audio output is not connected yet.

The resizable window uses `ui.Window`, `ui.Scene` and a reusable RGBA image.
The macOS window controls sit in a separate 36-point strip. A small AppKit
helper (`cursor.m`) hides the host cursor over the active guest display.
The Macintosh draws its own cursor, including text and busy cursors.
Mouse motion feeds the SCC and VIA quadrature inputs. The host reads the
guest's reported cursor position to compensate for acceleration. The US
keyboard sends key transitions through the VIA shift register. Extended
keys, non-US layouts and shortcuts intercepted by macOS are limited.

`sh tools/ui-test.sh` opens a temporary window, drives the disk and TeachText
double-clicks, types `hello from bloodmac`, checks the guest screen hash and
verifies that the native renderer returns a full buffer. It requires a desktop
and uses the same media paths as `tools/boot-test.sh`.

## Run

From this directory, run the Blood commands sequentially:

```sh
blood test --release
blood check
blood lint
sh scripts/build.sh
./target/bloodmac
./target/bloodmac bench
python3 tools/conformance.py
sh tools/boot-test.sh /path/to/plus-v3.rom "/path/to/System Tools.img"
```

The default command traces 64 instructions of the built-in diagnostic.
The guest fills 512 bytes of RAM with longword stores, then repeats.
Trace lines give the starting CPU clock, read/write direction, function
code (e.g. 6 = supervisor program, 5 = supervisor data), active lanes
(`W` = both, `U` = upper, `L` = lower), aligned address and bus data.
`RE` and `WE` indicate aborted transfers with no address strobe.
`bench` runs ten million instructions without tracing. Its MHz figure is
modeled CPU cycles divided by elapsed time. It includes video RAM stalls,
but skips pixel and audio capture and host pacing. Compare repeated runs
of the same workload.

`./target/bloodmac rom /path/to/plus-v3.rom` accepts a raw 128 KiB ROM.
Unsupported instructions and bus faults stop the trace with status 1.
For longer runs use `boot ROM [STEPS]` (default 10 million instructions).
`capture ROM STEPS PREFIX` also writes a 512×342 monochrome `PREFIX.pbm`
and 22,255 Hz unsigned mono `PREFIX.wav`. `disk` adds an 819,200-byte raw
image. Use a fresh output prefix; existing captures will be overwritten.

```sh
media="$HOME/Library/Caches/bloodmac"
./target/bloodmac disk "$media/plus-v3.rom" "$media/System Tools.img" 40000000 "$media/finder"
```

`tools/boot-test.sh` defaults to these media paths. It verifies the input
hashes and compares complete PBM captures at three instruction counts:

| Instructions | Disk | Expected display |
| ---: | --- | --- |
| 6,000,000 | None | Question-mark floppy |
| 10,000,000 | System Tools | Welcome to Macintosh |
| 40,000,000 | System Tools | Finder, System Tools icon and Trash |

These are deterministic regression snapshots. Revisit the capture points
when device timing changes, especially the blinking no-disk prompt.

## Display and bus timing

The model starts with 28 blank lines followed by 342 visible lines. Each
line lasts 352 CPU clocks. The first 256 clocks of each active line alternate
four clocks of video RAM access and four for the CPU. A conflicting CPU
access waits in two-clock increments. `video_wait` counts those clocks;
they are already included in `cycles`. Flat CPU fixtures bypass arbitration.

Capture reads a 16-pixel word every eight visible clocks. A screenshot
contains the most recent scan of each word, including any mid-frame page
changes. At horizontal blanking the sound circuit samples one byte and VIA
PB6 goes high. The emulator computes these events lazily before writes
and at capture, so the next CPU write cannot overwrite an earlier sample.
VPA transfers align to a ten-clock E period. These timing assumptions draw
on Snow's compact bus model and still need verification on a physical Plus.

## What is tested

`cpu.blood` keeps a two-word prefetch queue and the architectural PC.
`bus.blood` models big-endian byte and word transfers, 24-bit external addressing,
a partial 1 MiB Plus memory map, startup overlay and a word data latch.
The CPU stacks normal and address-error frames, switches stacks on privilege
changes and accepts autovectored interrupts at instruction boundaries.
Instruction-level tests exercise masking, level 7 edges and return to user mode.
Interrupt acknowledge timing, reset timing, floating bus behavior and phase
reads are provisional. VIA timer, VBlank and one-second flags feed level 1.
The RTC uses guest time and volatile PRAM. The SCC models initialization and
mouse interrupts; the NCR 5380 has no attached targets.

`floppy.blood` encodes both sides of all 80 cylinders with five speed zones,
sector interleave, zero tags and GCR checksums. The IWM and internal drive
model head selection, stepping, spin-up, write protection and ejection.
The reader approximates sync gaps as byte slots at 128 CPU clocks per byte.
Flux transitions, bit slip, speed changes during seeks and writes remain open.
The drive protocol and format draw on [Snow](https://github.com/twvd/snow)
(`core/src/mac/swim` and `floppy/src/macformat.rs`, MIT; see LICENSE).

The Python helper downloads SHA-256-pinned
[SingleStepTests/m68000](https://github.com/SingleStepTests/m68000/tree/64b253116a3de04aaac4346c43680960dc9b67e5)
fixtures (MIT, © 2024 SingleStepTests) into `~/.cache/bloodmac`.
It passes every verified file intact to the Blood runner.
`vectors.blood` checks data and address registers, both stack pointers, SR,
PC, both prefetch words, listed final memory, clocks, and ordered transfers
including address, data, direction, function code and start time.
These are MAME-generated expectations. Hardware traces remain necessary
for independent validation.

All 317,500 cases across 127 pinned files pass, including address exceptions.
The runner ignores undefined
data on aborted reads but checks address, direction, lanes and timing.
No coverage is implied for other addressing modes or instruction families.

## Development

`pkg/macplus` contains the machine and its tests. `app` owns the CLI,
native window and file access. See [ROADMAP.md](ROADMAP.md) for milestones.

Enable the staged source check with `git config core.hooksPath .githooks`.
Review new files and their licenses before extending `scripts/source.py`.
Stage only reviewed sources, then run `python3 scripts/source.py --archive` to package the Git index under
`target/`. Inspect staged changes before sharing: a text check cannot
determine ownership. Retain [LICENSE](LICENSE) and [notices](THIRD-PARTY-NOTICES.md).

## Media

No Apple software is included in the project or covered by its MIT license.
Keep ROMs and disks outside the source tree. Reference images for local checks:

| Image | SHA-256 |
| --- | --- |
| [Macintosh Plus v3](https://archive.org/details/Macintosh_ROMs_Collection_1990s) | `dd908e2b65772a6b1f0c859c24e9a0d3dcde17b1c6a24f4abd8955846d7895e7` |
| [System 6.0.5 System Tools, 800K](https://archive.org/details/apple-mac-os-6.0.5-3.5-800k.-7z) | `0ac4787916ee4dbe2193c2cd2cb720742b501c06b73e310806e96e6477a7e9e1` |
