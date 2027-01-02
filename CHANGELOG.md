# Changelog

## 0.4.6

- Upgrade workspace toolchain, `package.lock`, CI/Release workflows, and docs
  to **Blood `0.0.30`** (`c28f09053cb2`, Apple Clang 17+ / Clang 18+ on
  non-Windows arm64):
  - Verified zero code regressions, `0` lint findings, `0` dead definitions,
    `135/135` unit tests, and bit-exact ROM boot regressions across 68000,
    68030, 68040, PowerPC 601, and PowerPC 604.
  - Cross-core performance improved across all 6 benchmarks vs. Blood `0.0.28`
    (68000 synthetic `-23.1%`, Plus Finder `-10.7%`, IIci 68030 `-27.8%`,
    Quadra 800 68040 `-0.9%`, Power Mac 6100 PPC 601 `-1.8%`, Power Mac 7500
    Mac OS 9.1 PPC 604 `-9.5%`).

## 0.4.5

- Add **sparse 64 KiB demand-paged SCSI storage** (`pkg/macplus/scsi.blood`,
  `pkg/macplus/hfs.blood`, `app/hostio.m`, `app/window.blood`, `app/main.blood`):
  - Added `build_blank_hfs_sparse` scaling HFS allocation block size
    (`4..64 KiB`) up to **4 GB** (`4000 MiB`, strictly under 4 GiB for Classic
    Mac OS unsigned 32-bit `ioPosOffset` and `.bmov` compatibility; `2000 MiB`
    strictly under signed 2 GiB for System 6 compatibility), generating only
    ~200 KiB of metadata chunks.
  - Added sparse 64 KiB page tables (`page_dir`/`pages`), zero-copy 4 KiB
    `apm_prefix`, and lazy per-sector dirty overlay tracking (`ov_dir`/`ov_pages`/
    `ov_dirty_lo`/`ov_dirty_hi`) to `ScsiTarget` (`caps: []`), eliminating
    duplicate `scsi_base` RAM copies and full-disk diff scans on overlay export.
  - Added APFS sparse file creation (`ftruncate` + `pwrite`) and `SEEK_DATA`
    hole-skipping streaming disk loading in `app/hostio.m` so a 4 GB blank HFS
    disk creates in ~10 ms using ~220 KB on SSD and mounts using < 1 MB RAM.
- Add **hard drive size picker (`20 MB` – `4 GB`)** in the Native Launcher
  (`app/launcher.blood`, `README.md`):
  - Added a **`New Blank HD:`** row cycling **`20 MB` → `40 MB` → `80 MB` →
    `128 MB` → `256 MB` → `512 MB` → `1 GB` → `2 GB` → `4 GB`** beside
    **`Create HD`**, persisting `new_hd_mb` in `launcher.cfg`, and refreshed
    `docs/launcher.png`.
- Fix **GitHub Actions CI & Release runner label** (`.github/workflows/ci.yml`,
  `.github/workflows/release.yml`): switched `runs-on` from `macos-15-arm64`
  (queued indefinitely) to the standard Apple Silicon runner `macos-15` so CI
  and tagged `.dmg`/`.zip` GitHub Releases execute immediately.

## 0.4.4

- Add **standalone `Bloodmac.app` macOS bundle & automated GitHub Releases**
  (`scripts/bundle-macos.sh`, `scripts/make-icon.py`, `.github/workflows/release.yml`,
  `.github/workflows/ci.yml`):
  - Added pure-Python procedural macOS icon generator (`scripts/make-icon.py`)
    building a 10-size Retina `Bloodmac.icns` (`16×16` through `512×512@2x`)
    with zero binary icon assets in Git.
  - Added `scripts/bundle-macos.sh` assembling, linting (`plutil -lint`), and
    ad-hoc signing (`codesign --force --deep --sign -`) a self-contained
    `Bloodmac.app` bundle (zero third-party dylibs, `LSMinimumSystemVersion`
    `15.0`, `.rom`/`.dsk`/`.img`/`.image`/`.hfv`/`.hda`/`.iso`/`.toast`/`.cdr`
    document associations) plus optional `--zip` (`ditto`) and `--dmg`
    (userspace `hdiutil makehybrid` + `UDZO`) archives with `.sha256` checksums.
  - Added app-bundle detection (`bloodmac_is_app_bundle`), `-psn_*` LaunchServices
    arg handling, automatic Native Launcher startup when launched from Finder,
    an `NSAppleEventManager` `kAEOpenDocuments` handler to open ROMs/disks from
    Finder/Dock into the Launcher, and writable `~/Desktop` screenshot and
    `~/Library/Caches/bloodmac/bloodmac.state` default snapshot paths.
  - Updated CI to check `--version` dynamically and verify `Bloodmac.app`
    bundling, added `.github/workflows/release.yml` to publish tagged Apple
    Silicon `.dmg`, `.zip`, `-source.tar.gz`, and `.sha256` GitHub Release
    assets, and updated `scripts/source.py` to derive archive version from
    `app/package.blood`.
- Updated [README.md](README.md) with `Bloodmac.app` installation & bundling
  docs and added Track 14 (Mac OS 9 performance, CD-DA audio, HFS+) to
  [BACKLOG.md](BACKLOG.md).

## 0.4.3

- Fix **PowerPC 601/604 IEEE-754 FPU edge cases** (`pkg/macppc/fpu.blood`):
  - Added `FPSCR_VXSOFT` (`0x00000400`) and `FPSCR_VXSQRT` (`0x00000200`) to
    `FPSCR` and `fpscr_refresh_summary`.
  - Fixed `fnmadd`/`fnmsub`/`fnmadds`/`fnmsubs` to negate via bit-level sign
    flip (`negate_bits`) so IEEE-754 `-0.0` is preserved.
  - Added `VXSNAN`, `VXSQRT` (negative `fsqrt`/`fsqrts`/`frsqrte`), and FMA
    invalid (`VXIMZ`/`VXISI`) exception reporting.
- Add **PowerPC 601/604 ISA, FPU & 604 MMU conformance suite**
  (`pkg/macppc/conformance_tests.blood`, `scripts/source.py`):
  - Covers FPU rounding modes (`fctiw`/`fctiwz`), `NaN`/`SNaN`/`fsel`/`mcrfs`/
    `fcmpu`/`fcmpo`, integer carry/overflow (`addc`/`adde`/`addo.`/`nego`/
    `divwo`/`mulhw`), wrapped rotate masks (`rlwinm`/`rlwimi`), byte-reversed
    and string load/stores (`lwbrx`/`stwbrx`/`lswi`/`stswi`), PowerPC 604
    split IBAT/DBAT + secondary HTAB PTEG + cross-page DSI `DAR` faults,
    Grand Central Machine ID bits, and SCSI Manager 4.3 APM wrapping.
- Fix **TNT Grand Central Open Firmware MESH discovery**
  (`pkg/macppc/tnt.blood`, `tools/pm7500-test.sh`):
  - Corrected Grand Central's Machine ID register (`0xF301A000`, read in 32-bit
    little-endian via `lwbrx` by Open Firmware and shifted right by 11): LE bit
    14 (`0x40`) now exposes `/bandit/gc/mesh` (`AAPL,343S1146`) whenever
    internal MESH targets are mounted, and LE bit 13 (`0x20`) authentically
    distinguishes `AAPL,7500` (no Sixty6) from `AAPL,8500`.
- Add **clean-room Universal SCSI Manager 4.3 + Classic 1.0 Fallback Driver**
  (`pkg/macplus/scsi.blood`):
  - Added a 972-byte clean-room MIT 68000 driver (`.BloodSCSI4`) inside the
    existing 2-block APM header for non-bootable/blank HFS volumes (`create-hd`
    / Launcher `New 128 MB HD`) and `--share-dir` volumes, while keeping
    bootable `'LK'` images bit-exact on `.BloodSCSI`.
  - Runtime-detects `_SCSIAtomic` (`$A089`) via `_GetOSTrapAddress`/
    `_GetToolTrapAddress`: uses `SCSIAction` (`D0 = 1`) with a 512-byte
    `SCSIExecIOPB`, automatic Bus 0 ↔ Bus 1 retry, and `UTableBase` free-slot
    scanning on Mac OS 7.5.3–9.1 (including Power Mac 7500/8500 MESH), and
    falls back cleanly to Classic `_SCSIDispatch` (`$A815`) on System 6/7 68k
    Macs.
- Add **end-to-end Power Macintosh 8500 MACE DBDMA + `--eth-nat` + AFP 2.2
  integration test** (`app/afp.blood`) and mark Track 11 complete in
  [BACKLOG.md](BACKLOG.md) and [README.md](README.md).

## 0.4.2

- Add **real-speed interactive PowerPC pacing** (`pkg/macppc/tnt.blood`,
  `pkg/macppc/pdm.blood`, `app/window.blood`):
  - Decoupled interactive Power Macintosh `frame_cycles` (`1,000,000`
    insns/frame = **60 MIPS**, 4× faster than the 15 MIPS headless probe rate)
    with synchronized 60 Hz VBL, AWACS audio cadence, snapshot frame numbering,
    and boot-turbo framing while keeping all 23 PowerPC headless boot
    regressions 100% bit-exact.
- Upgrade **CoreAudio output to 16-bit 44.1 kHz stereo** (`app/audio.m`,
  `app/package.blood`, `app/window.blood`, `pkg/macppc/tnt.blood`,
  `pkg/macppc/pdm.blood`, `pkg/macppc/state.blood`):
  - Native signed 16-bit stereo 44.1 kHz `AudioQueue` (`bloodmac_audio_push16_stereo`)
    for lossless PowerPC AWACS stereo playback, with smooth 2× linearly
    interpolated upsampling for 8-bit 22 kHz Compact/68k sound.
- Add **full 128-key extended ADB keyboard support** (`pkg/macplus/input.blood`,
  `app/window.blood`):
  - Widened held-key tracking to 128 bits (`key_change_128` / `queue_adb_key_128`),
    passing Forward Delete, Home, End, Page Up/Down, Help, numeric keypad
    (`65..92`), F1–F4, and right-side modifiers cleanly through
    ADB/Egret/CUDA/PMU/IOP controllers.
- Add **persistent writable hard disks, blank HFS HD creator & live CD-ROM
  swapping** (`pkg/macplus/hfs.blood`, `pkg/macplus/scsi.blood`, `app/hostio.m`,
  `app/launcher.blood`, `app/window.blood`, `app/main.blood`):
  - **Writable HD Overlay: ON** toggle in the Launcher automatically persists
    SCSI hard disk writes to `<disk>.bmov` without modifying the base image.
  - **New 128 MB HD** button in the Launcher + `create-hd PATH [SIZE_MB]` CLI
    subcommand (`build_blank_hfs_volume`), plus automatic `accRun` auto-mount
    for non-bootable HFS volumes on SCSI ID 0.
  - Secondary **Extra CD** slot in the Launcher plus live **`CD…`** toolbar
    picker (`bloodmac_pick_cdrom`) and drag-and-drop `.iso`/`.toast`/`.cdr`
    CD-ROM mounting in the interactive window.
- Update [README.md](README.md) with the refreshed [docs/launcher.png](docs/launcher.png),
  1984 Macintosh 128K (System 1.0) & 1995 Power Macintosh 8500 (Mac OS 9.1)
  screenshots, and updated [BACKLOG.md](BACKLOG.md) Tracks 10–13.

## 0.4.1

- Optimize **PowerPC 604 & 601 interpreter hot path** (`pkg/macppc/bus.blood`,
  `pkg/macppc/mmu.blood`, `pkg/macppc/cpu.blood`, `pkg/macppc/ppc_tests.blood`):
  - Pre-decoded `rom32: Vec<u32>` ROM word table, bypassed PDM RAM bank
    remapping on TNT physical accesses, and added resolved RAM/ROM page base
    arrays (`itlb_base`, `dtlb_r_ram`, `dtlb_w_ram`) on the 256-entry I-TLB and
    D-TLB so Apple's 512 KiB 68k-emulator threaded-code table and data accesses
    hit RAM/ROM inline without re-walking `phys_read*`/`phys_write*`.
  - Fused `step_core` + `advance_timers` directly into `run`, hoisted
    loop-invariant machine flags (`is_601`/`is_tnt`/`is_pdm`/`pdm_dec_step`),
    cached `msr` and TLB tag base per instruction, extracted cold opcodes into
    `exec_cold_op` and cold `exec_op31`, made `sext16`/`sext8`/`ea_ra_or_zero`
    branchless, and inlined `bctr`/`blr`/`bctrl`, fast-path `bc`, hot `op 31`
    opcodes, and DTLB-hit `lhz`/`lhzu`.
  - Raises release throughput on Apple Silicon from `~68–76 MIPS` to
    **`107–117 MIPS`** on Power Macintosh 7500/8500 (~1.08–1.17× a 100 MHz
    PowerPC 604) and **`138.6 MIPS`** on Power Macintosh 6100/7100/8100 (~2.3×
    a 60 MHz PowerPC 601), while keeping all 23 PowerPC boot SHA-256 hashes
    100% bit-exact.
- Optimize **Control/RaDACal framebuffer rendering** (`pkg/macppc/tnt.blood`):
  - Hoisted 8/16/32-bit pixel depth dispatch and per-row VRAM bounds checks out
    of the inner pixel loop in `tnt_screen_rgba`.
- Add **zero-copy SCSI CD-ROM & disk mounting** (`pkg/macplus/scsi.blood`,
  `app/window.blood`, `app/main.blood`):
  - Added `mount_scsi_cdrom_owned_at` and `mount_scsi_disk_owned_at` so owned
    `Vec<u8>` images move directly into `ScsiTarget.data` without copying up to
    641 MiB byte-by-byte at startup, reducing launch time and cutting peak RAM
    on Mac OS 8.6 / 9.1 CD boots by ~640 MiB.

## 0.4.0

- Add **PowerPC 604 CPU & MMU** (`pkg/macppc/cpu.blood`, `pkg/macppc/mmu.blood`):
  split 4×IBAT + 4×DBAT (`0x210..0x21F`) with separate instruction/data BAT
  translation, `mftb`/`mftbu`/`mtspr TBL/TBU`, `tlbia`/`tlbsync`,
  `PVR = 0x00040103`, unconditional `LR = CIA + 4` updates on untaken
  `bcl`/`bclrl`/`bcctrl`, and Book II `lwarx`/`stwcx.` reservation semantics.
- Add **TNT PCI Motherboard & Peripherals** (`pkg/macppc/tnt.blood`,
  `pkg/macppc/dbdma.blood`, `pkg/macppc/mesh.blood`, `pkg/mac30/quadra.blood`,
  `pkg/macplus/scsi.blood`):
  - **Hammerhead** memory controller (up to **128 MiB** RAM), **Bandit** PCI
    host bridge, **Chaos** VCI bus, and **Control / RaDACal** live CRTC video
    (4 MiB VRAM, 13" `640×480` & 16" `832×624`, 8/16/**32-bit Millions of
    Colors**).
  - **Grand Central** I/O ASIC with 16-channel **DBDMA** (`ACTIVE` state
    transitions, Grand Central `CLEAR` channel IRQ ack, byte-read support on
    32-bit registers, and ch 0 `S5` wired to Curio 53C94 `DREQ`), 8 KiB NVRAM,
    **CUDA**, **SWIM3** DBDMA ch 1 (800K GCR & 1.44MB MFM floppies), **MACE**
    DBDMA ch 2/3 Ethernet (`--eth-nat` & AFP 2.2), and **AWACS** DBDMA ch 8/9
    stereo audio (`CODEC_STAT` rev 2).
  - **Dual SCSI**: **Apple MESH** internal Fast SCSI-2 (`0xF3018000`, DBDMA ch
    10) for hard disks and **Curio 53C94** external/CD-ROM SCSI (`0xF3010000`,
    DBDMA ch 0, byte-granularity DMA), plus read-only raw-HFS `_SCSIRead`
    CD-ROM wrapping.
- Add **Power Macintosh 7500 & 8500 — Mac OS 7.5.3, 8.1, 8.6 & 9.1**
  (`pkg/macppc/state.blood`, `app/main.blood`, `app/window.blood`,
  `app/launcher.blood`, `tools/pm7500-test.sh`):
  - Boots the unmodified 4 MiB Apple TNT ROM (`960FC647`) to blinking `?`
    floppy, **Mac OS 7.5.3** (with bit-exact `"BMST"` kind=4 save/load &
    `--scsi-overlay` round-trip), **Mac OS 8.1** (13"/16", 128 MiB RAM, live
    SWIM3 1.44MB/800K floppy mounts, and dual MESH + Curio SCSI),
    **Mac OS 8.6**, and **Mac OS 9.1** 32-bit Platinum Finder.
  - Added `pm7500-play`/`pm8500-play` interactive windows and Native Launcher
    presets with `960FC647` ROM auto-matching across **34 classic Macs**.

## 0.3.1

- Add **PDM AWACS Audio DMA & Live Sound** (`pkg/macppc/pdm.blood`,
  `app/window.blood`): full AWACS registers (`0x50F14000..1F`), AMIC Sound-Out
  DMA (`0x50F320C0`, DMA IRQ #8), and 16-bit big-endian stereo downsampling to
  22.05 kHz live CoreAudio output for Power Macintosh startup chimes and alerts.
- Add **PDM Am79C940 MACE Ethernet + AMIC DMA + `--eth-nat` / AFP 2.2**
  (`pkg/macppc/mace.blood`, `app/window.blood`, `app/launcher.blood`,
  `app/net.blood`): bit-reversed Ethernet Address PROM (`0x50F08000` with
  XOR-FF checksum), Am79C940 MACE controller (`0x50F0A000`, chip ID `0x0940`),
  AMIC TX DMA (`0x50F31C20`, DMA IRQ #4), and 48 KiB RX ring DMA
  (`0x50F32028..34`, DMA IRQ #5 with 8-byte AMIC header + CRC-32 FCS), wired
  into `--eth-nat`, `--eth-udp`, AFP 2.2 (`10.0.2.2:548`), and the Native
  Launcher, with an end-to-end ARP/DHCP `NatRouter` test.
- Add **PDM SWIM3 Floppy Media Support** (`pkg/macppc/swim3.blood`,
  `pkg/macplus/floppy.blood`, `pkg/macppc/ppc_tests.blood`): full SWIM3
  register set (`0x50F16000` stride `0x200`), Sony SuperDrive sense/strobe,
  async seek/sector completion via VIA2 bit 5 IRQ, and AMIC Floppy DMA
  (`0x50F32060..68`, DMA IRQ #6) supporting both **1.44MB MFM** and **800K GCR**
  (hardware 8-to-6 nibble decode) mounting live onto Finder.
- Add **Universal PowerPC Mac OS 8.1 Support on Power Macintosh 6100, 7100 &
  8100** (`pkg/macppc/cpu.blood`, `pkg/macppc/bus.blood`, `pkg/macppc/mmu.blood`,
  `pkg/macppc/state.blood`, `pkg/macplus/state.blood`, `app/launcher.blood`):
  - Calibrated PowerPC 601 `DEC` clock stepping (`BoxFlag` `0x45` 6100/60,
    `0x6A` 7100/66, `0x3B` 8100/80) so Apple's Universal Mac OS 8.1 CD boots on
    all three PDM models.
  - Implemented true PDM HMC physical RAM bank mapping (8 MiB Bank 0 + 6100
    `0x08000000` / 7100–8100 `0x01000000+` SIMM banks up to **128 MiB**) across
    CPU, MMU, and all 4 AMIC DMA engines.
  - Added full in-flight SCSI bus state serialization (`save_scsi_state` /
    `load_scsi_state`) for bit-exact Power Mac save/load + `--scsi-overlay`
    round-trips.
  - Added `.iso`/`.toast`/`.cdr` CD-ROM discovery (defaulting Power Macs to
    32 MiB RAM) in the Native Launcher, and pinned deterministic **Mac OS 8.1**
    Platinum Finder + 1.44MB/800K SWIM3 floppy mount regressions in
    `tools/pm6100-test.sh`.

## 0.3.0

- Add clean-room **`pkg/macppc` PowerPC 601 CPU, FPU & MMU (`caps: []`)**:
  - Full 32-bit PowerPC integer ISA plus POWER/601 legacy extensions (`MQ`,
    `RTCU`/`RTCL`, SPR 6/22 `DEC`, `PVR = 0x00010001`, `mul`/`div`/`divs`/
    `abs`/`nabs`/`doz`/`dozi`/`maskg`/`maskir`/`rlmi`/`lscbx`/`clcs`/`rrib`,
    `slq`..`sraiq`, `lwarx`/`stwcx.`, `dcbz`), exceptions with `MSR[EP]`, and
    `rfi` (`pkg/macppc/cpu.blood`).
  - Bit-exact IEEE-754 FPU storing exact `u64` bits for single/double ops,
    FMA, compares, `frsp`, `fctiw`/`fctiwz` across all 4 `FPSCR[RN]` rounding
    modes, and `fsel` (`pkg/macppc/fpu.blood`).
  - MPC601 MMU with 4 unified BAT pairs, 16 segment registers (`T=1`
    direct-store & `N=1` no-execute), primary/secondary HTAB walker with `R`/`C`
    updates, read-only host `peek_read8`/`peek_read16`, and O(1)
    generation-tagged software TLB (`pkg/macppc/mmu.blood`).
- Add **Power Macintosh 6100, 7100 & 8100 (PDM)** (`pm6100-play`/`pm6100-probe`,
  `pm7100-play`/`pm7100-probe`, `pm8100-play`/`pm8100-probe`):
  - Clean-room PDM motherboard (`pkg/macppc/pdm.blood`, `pkg/macppc/bus.blood`):
    HMC 35-bit serial configuration, AMIC Mode 1 dual-edge CPU IRQ controller
    (`0x50F2A000`), VIA1 + CUDA, VIA2/Slot IFR with 60 Hz video VBL
    (`JCrsrTask`), Ariel II RAMDAC + DRAM framebuffer at physical `0x00000000`
    (`640×480` & `832×624`, 1/2/4/8/16bpp), SWIM3 floppy controller, NCR 53C96
    ESP SCSI + AMIC SCSI DMA, and Power Mac 8100 dual-SCSI (`esp1` internal
    Fast SCSI-2 on VIA2 IRQ bit 6 / DREQ bit 2).
  - Runs the unmodified 4 MiB Apple PDM ROM (`9FEB69B3`) through PowerPC 601
    POST, Apple's Nanokernel, and Apple's built-in 68LC040 emulator to both
    blinking `?` floppy and full-color **Mac OS 7.5.3** Finder (~80+ PPC MIPS,
    `tools/pm6100-test.sh`).
  - Add `"BMST"` v1 kind=3 save/load state (`pkg/macppc/state.blood`,
    bit-exact round-trip across 600M+400M boot), interactive `PpcGuest` window
    with CUDA/ADB keyboard & smooth 30 Hz `MTemp`-tracked mouse
    (`app/window.blood`), and Native Launcher presets with `9FEB69B3` ROM
    checksum auto-matching across **32 classic Macs** (`app/launcher.blood`).

## 0.2.3

- Add **Macintosh Quadra 900 & Quadra 950** (`q900-*`, `q950-*`): dual-channel
  NCR 53C96 ESP SCSI, SCC/SWIM 65C02 IOPs, Z8530 SCC BRG zero-count interrupts
  (`pkg/macplus/devices.blood`), Egret ADB/PRAM, and DAFB 640×480–1152×870
  video, verified on unmodified `420DBFF3` (Q900) and `3DC27823` (Q950) ROMs
  booting no-disk, Mac OS 7.5.3, and Mac OS 8.1 (`tools/q900-test.sh`).
- Add **Macintosh PowerBook 520c & 540c (Blackbird)** (`pb520c-*`, `pb540c-*`):
  68LC040 (`has_fpu = false`), 2 MiB `B6909089` ROM, clean-room CSC 640×480
  8bpp color LCD (`pkg/mac30/csc.blood`), and PG&E serial PMU fixed/variable
  reply framing + `0x6f` dual-bay EMM smart battery status
  (`pkg/macplus/pmu.blood`, gated to `is_pge` so PowerBook 100/140/170 stay
  bit-exact), verified with full brightness, 100% dual batteries, and AC icon
  on Mac OS 7.5.3 and Mac OS 8.1 (`tools/pb500-test.sh`).
- Upgrade **Launcher & Toolbar**: ROM auto-matching by 4-byte checksum and file
  size across all 29 classic Macs (`app/launcher.blood`) plus a live `Floppy…`
  file picker (`NSOpenPanel`) in the emulator toolbar (`app/window.blood`,
  `app/hostio.m`).
- Add **Two-Way Host ↔ Classic Mac File Sharing (AFP 2.2 over TCP / DSI)**:
  clean-room AFP 2.2 / DSI server (`app/afp.blood`) inside `--eth-nat` at
  `10.0.2.2:548` (`app/net.blood`) backed by `--share-dir DIR` with strictly
  confined host directory ops (`app/hostio.m`: canonical root checks, `lstat`
  symlink refusal, dotfile/`..` rejection), native macOS resource forks
  (`..namedfork/rsrc`), `com.apple.FinderInfo` xattrs, and end-to-end TCP + DSI
  + AFP read/write unit test.
- Accelerate **68040 Execution & Deep Conformance (`vectors30`)**: Quadra 800
  Mac OS 8.1 (360M steps) improved from `6.34s` (`56.8 MIPS`) to **`4.97–5.06s`
  (`72.9 MIPS`, `-18.5%` cycles, bit-exact)** via O(1) generation-tagged TLB
  with 8K dual-slot fills and `ITT0 != DTT0` safety, hot/cold
  `fetch16`/`load`/`store`/`address` split, leaf `store()`, inline opcode fetch,
  and `--lto full` (`scripts/build.sh`). Extended `tools/conformance.py --mac30`
  to run all **127/127** `SingleStepTests/m68000` fixtures (**317,500 cases**)
  through `pkg/mac30` + real 3-level 68040 8K MMU tables, catching and fixing
  4 CPU bugs (`BTST Dn, #imm`, `NEGX` `V` flag with `X=1`, `DIVU`/`DIVS`
  overflow flags) and 5 unaligned register-shift `u64` underflows in
  `pkg/mac30/bus.blood`.

## 0.2.2

- Upgrade workspace toolchain, `package.lock`, and CI to **Blood `0.0.28`**,
  replace custom Objective-C pasteboard FFI (`bloodmac_paste_*`) with native
  `ui.Window.clipboard_read()`, wire `ui.Window.set_title()` live
  `[Paused]`/`[Turbo]` window titles (fixing post-boot manual Turbo toggle),
  and remove unused `macplus.eject_scsi_at` (`0` lint findings, `0` dead
  definitions).
- Add **native macOS Machine Launcher** (`app/launcher.blood`,
  `./target/bloodmac launch`, now also invoked by `play.command`): two-pane
  `pkg/ui` picker across all 25 classic Macs with a native macOS **Choose
  Folder…** (`NSOpenPanel`) ROM/disk folder picker, dynamic `.dsk`/`.img`/
  `.image`/`.hfv`/`.hda` discovery, RAM/monitor/boot-disk/NAT/share-folder/
  snapshot selectors, keyboard navigation, and persistent `launcher.cfg`
  preferences.
- Add **live interactive toolbar** in the emulator window's 36-point top strip
  (`Pause`/`Resume`, `Turbo`, `Save`, `Restore`, `Shot`, `Paste`, `Reset`, and
  live resolution badge) routed via `ui.Window.route_event_with` without
  altering automated `ui-test` screenshot geometry.
- Calibrate **Mac OS 7.5–8.1 ADB cursor tracking** on Quadra 700/650/800,
  IIfx, LC III, and Color Classic II (30 Hz critically damped, non-stacking
  controller with 1px deadband eliminating cursor orbit under Mac OS 8.1
  acceleration).
- Support **64/128 MiB RAM** end-to-end in interactive mode: scale `boot_turbo`
  past the Quadra 128 MiB ROM memory test, raise snapshot read limits to
  160 MiB, and key launcher auto-snapshots by RAM size (`${id}-${ram}m.state`).
- Add end-to-end integration tests for **Quadra 800 SONIC DMA ↔ `NatRouter`**
  DHCP + VIA2 Slot 9 IRQ, **IIci NuBus DP8390 ↔ `NatRouter`** ARP, **Quadra 800
  128 MiB RAM**, and **Quadra 800 EASC stereo FIFO audio** + VIA2 CB1 IRQ.

## 0.2.1

- Add **host folder → Mac desktop sharing (`--share-dir DIR`)**: clean-room
  `caps: []` HFS (Mac OS Standard) volume synthesizer (`pkg/macplus/hfs.blood`)
  with MacBinary II/III (`.bin`) CRC-16 unpacking, AppleDouble (`._`) parsing,
  and macOS native resource fork (`..namedfork/rsrc`) support via bounded host
  scanning (`app/hostio.m`), plus `.BloodSCSI` `dNeedTime` / `accRun` (`diskEvt`)
  auto-mounting so `"Bloodmac Share"` appears directly on System 6, System
  7.5.3, and Mac OS 8.1 Finder desktops.
- Add **interactive UX upgrades** (`app/window.blood`): dynamic runtime display
  resizing when the guest switches monitor resolution, Pause/Resume (`F6` /
  `Cmd+Shift+P`), Turbo speed toggle (`F7` / `Cmd+Shift+T`), and instant
  `.ppm`/`.pbm` screenshot capture (`F8` / `Cmd+Shift+S`).
- Complete **Quadra SONIC DP83932C DMA** (`pkg/mac30/quadra.blood`,
  `pkg/mac30/bus.blood`): full `LCAM` CAM loading, multi-fragment `TXP`
  descriptor-ring gathering, `RRRA`/`RXEN` RX descriptor-ring delivery with EOL
  re-check, loopback, VIA2 Slot 9 Level 2 IRQ, and save/load serialization,
  wired into `--eth-udp` and `--eth-nat`.
- Add **zero-setup user-mode Ethernet NAT bridge (`--eth-nat`)** (`app/net.blood`
  + bounded non-blocking POSIX shims in `app/hostio.m`): ARP, BOOTP/DHCP
  (`10.0.2.15/24`, gateway `10.0.2.2`, DNS `10.0.2.3`), ICMP Echo ping
  responder, UDP/DNS proxy (forwarding to host `/etc/resolv.conf` or `1.1.1.1`),
  and TCP NAT proxy (blocking host loopback/link-local SSRF, `SO_NOSIGPIPE`)
  for both NuBus DP8390 and Quadra SONIC Ethernet with no root or tun/tap.

## 0.2.0

- Add clean-room **Motorola 68040 CPU / MMU / FPU core** (`pkg/mac30`):
  68040 `MOVEC` registers (`TC`, `ITT0/1`, `DTT0/1`, `MMUSR`, `URP`, `SRP`,
  `CACR` mask `0x80008000`, illegal trap on `CAAR`), `CINV`/`CPUSH`,
  `PFLUSH`/`PFLUSHA`/`PTEST`, `MOVE16`, 3-level 4K/8K page tables with indirect
  descriptors and `U`/`M` updates, Format 7 (60-byte) Access Error stack frames
  and `RTE` Format 3/7, 68040 `FS*`/`FD*` single/double FPU opmodes, 4-byte
  `FSAVE`/`FRESTORE` (`0x41000000` Idle) frames, and Line-F FPSP traps for
  unimplemented transcendentals.
- Add clean-room **Quadra hardware devices** (`pkg/mac30/quadra.blood`,
  `caps: []`): Apple **DAFB / DAFB II (djMEMC)** built-in color video (2 MiB
  VRAM ver 1 on Q700, 1 MiB VRAM ver 3 on Q650/Q800; 1/2/4/8bpp CLUT, 16-bit
  Thousands of Colors RGB555, 24-bit Millions of Colors xRGB8888; `--monitor
  12|13|16|21`; Swatch VBL/cursor IRQ), **NCR 53C96 ESP SCSI** + 16/32-bit
  Turbo SCSI Pseudo-DMA (with 32 KiB chunking in our clean-room 68000 SCSI boot
  driver), **DP83932C SONIC** Ethernet + bit-reversed Apple MAC PROM, djMEMC &
  IOSB (`0xA55A2BAD`), and full save/load state serialization.
- Add **Macintosh Quadra 700** (`q700-play` / `q700-probe` / `q700-ui-test`):
  unmodified 1 MiB ROM (`420DBFF3`), 4–128 MiB RAM, DAFB 2 MiB VRAM, verified
  on no-disk prompt, 16 MiB Mac OS 7.5.3 Finder, and **Mac OS 8.1** Finder
  (1bpp & 24-bit Millions of Colors; `tools/q700-test.sh`).
- Add **Macintosh Quadra 650 & Quadra 800** (`q650-play` / `q650-probe` /
  `q650-ui-test`, `q800-play` / `q800-probe` / `q800-ui-test`): unmodified 1 MiB
  ROM (`F1ACAD13`), djMEMC + IOSB + DAFB II 1 MiB VRAM, 4–128 MiB RAM, verified
  on no-disk prompts, 16 MiB Mac OS 7.5.3 save/load round-trip, and **Mac OS
  8.1** Finder with Platinum Appearance Manager (8bpp, 16bpp Thousands of
  Colors, and 16" `832×624`; `tools/q800-test.sh`).

## 0.1.8

- Add clean-room **Apple M50753 PMU v1/v2 HLE** (`pkg/macplus/pmu.blood`,
  `caps: []`): VIA Port A + active-low `PMREQ`/`PMACK` handshake, `VIA1 CB1`
  interrupts, ADB host/autopoll, RTC, classic 20-byte PRAM & 256-byte XPRAM,
  AC charger & battery status, brightness/contrast, M50753 RAM/port reads, and
  save-state serialization.
- Add **Macintosh PowerBook 100** (`--model pb100`): unmodified 256 KiB ROM
  (`96645F9C`), 68000 CPU, 640×400 monochrome LCD, 2–8 MiB RAM, SWIM SuperDrive
  floppy, SCSI, and PMU v1, verified on 1.44MB System 6.0.8 floppy and System
  7.0.1 SCSI Finder (`tools/pb100-test.sh`).
- Add **Macintosh PowerBook 140 & 170** (`pb140-play` / `pb140-probe` /
  `pb140-ui-test`, `pb170-play` / `pb170-probe` / `pb170-ui-test`): unmodified
  1 MiB ROM (`420DBFF3`), JAWS clock/memory controller (16 MHz no-FPU PB140;
  25 MHz + 68882 FPU PB170), 640×400 monochrome LCD, 2–8 MiB RAM, and PMU v2,
  verified on System 7.0.1 and 8 MiB **Mac OS 7.5.3** Finder with PowerBook
  Control Strip, AC charger, and battery indicator (`tools/pb-test.sh`).
- Add **Macintosh IIfx** (`iifx-play` / `iifx-probe` / `iifx-ui-test`):
  unmodified 512 KiB ROM (`4147DD77`), OSS programmable interrupt controller,
  SCSI DMA, 4–128 MiB RAM, Display Card 8•24 NuBus video, and dual clean-room
  **Rockwell 65C02 + Apple 343S1021 PIC IOPs** (`pkg/mac30/iop.blood`,
  executing Apple's ROM-uploaded SCC and SWIM/ADB firmware with PIC DMA and
  1-wire ADB — zero external IOP ROM blobs), verified on 1.44MB System 6.0.8
  floppy, System 7.0.1 save/load round-trip, and 16 MiB **Mac OS 7.5.3** Finder
  (`tools/iifx-test.sh`).

## 0.1.7

- Optimize `pkg/mac30` 68030 interpreter hot paths with a 1-entry instruction
  fetch page cache, inline TLB + direct RAM/ROM fast-paths in `load`/`store`,
  streamlined IRQ gating, and in-package `run_steps`/`run_until_cycle` loops
  (~1.5–2.0× faster, reaching 53.6 MIPS on IIci System 7.0.1 while remaining
  100% bit-exact).
- Expand 68020/68030 ISA, MMU & 68882 FPU conformance tests
  (`pkg/mac30/cpu_tests.blood`), catching and fixing 68882 `FMOVEM.X -(An)`
  register-push ordering, `PMOVEFD TT0/TT1` flush-disable bit masking
  (`0xf8ff`), and `PMOVE TC` ATC/TLB prefetch across `PMOVEFD CRP` + `PMOVE TC`.
- Add **Sonora ASIC** (`0x5FFFFFFC` machine ID register, `0x50F28000` video
  control & monitor sense, 768 KiB VRAM at `0x60000000`, packed 1/2/4/8/16bpp
  Ariel II rendering, up to **36 MiB RAM**) and **Macintosh LC III** (`lc3-play`
  / `lc3-probe` / `lc3-ui-test`, 1 MiB ROM `ECBBC41C`, Egret, `640×480` &
  `512×384` via `--monitor 12|13`, 36 MiB Mac OS 7.5.3 Finder in
  `tools/lc3-test.sh`).
- Add **Macintosh Color Classic II** (`cc2-play` / `cc2-probe` / `cc2-ui-test`,
  1 MiB ROM `EDE66CBD`, CUDA, up to 36 MiB RAM, `512×384` 8/16bpp, 36 MiB
  Mac OS 7.5.3 Finder in `tools/cc2-test.sh`).
- Add **Apple Macintosh Display Card 8•24** (`341-0868.BIN` / JMFB, 1 MiB VRAM,
  24-bit packed RGB mode, `--video-rom PATH` in NuBus Slot 9 on Mac II / IIx /
  IIcx / IIci / IIsi, `--monitor 12|13|16|21`), verified in **24-bit Millions
  of Colors** (`640×480` 24bpp on IIci 32-bit mode on System 7.0.1 & Mac OS
  7.5.3), `16"` (`832×624`), and `21"` (`1152×870` 8bpp Finder on IIcx) in
  `tools/video824-test.sh`.

## 0.1.6

- Wire Z8530 SCC Level 4 interrupts (TX/RX/External-Status, `RR3`/`RR2`, `WR0`
  `0x28`/`0xC0`) and SDLC LocalTalk `Sync/Hunt` + `TX Underrun/EOM` handshaking
  into `pkg/macplus` and `pkg/mac30` so unmodified System 7.1–7.5.5 disks boot
  with AppleTalk active out-of-the-box.
- Auto-wrap raw unpartitioned HFS `.dsk`/`.img` volumes on `--scsi` and
  `--scsi-id` with an in-memory 8-sector Apple Partition Map and 504-byte
  clean-room MIT 68000 SCSI boot driver (preserving `--scsi-overlay` writes),
  verified on Macintosh Plus and Color Classic Mac OS 7.5.3.
- Add pure `caps: []` instant save-states / snapshots (`pkg/macplus/state.blood`,
  `pkg/mac30/state.blood`) with `--state`, `--save-state`, `--load-state` CLI
  flags and `F5` save / `F9` restore interactive hotkeys, verified bit-exact on
  Plus, LC II 13", and Color Classic Mac OS 7.5.3 (`tools/lc2-test.sh`,
  `tools/cc-test.sh`).
- Add `--monitor 12|13` display selector for V8/Ariel Macintosh LC II
  (`512×384` 16bpp vs `640×480` 8bpp), `Cmd+Shift+R` hard-reset hotkey
  (preserving PRAM and mounted disks), and runtime drag-and-drop floppy
  insertion in the macOS window (`app/cursor.m`, `app/window.blood`).

## 0.1.5

- Upgrade workspace toolchain, `package.lock`, and CI to **Blood `0.0.26`**.
- Add **Macintosh IIx** (`iix-play` / `iix-probe` / `iix-ui-test`): VIA1
  `PA6=0` + VIA2 `PB3=0` (`boxMacIIx`), Toby 640×480 color video, System 6.0.5 /
  6.0.8 and 8 MiB System 7.0.1 (1/8bpp) Finder regressions (`tools/iix-test.sh`).
- Add **Macintosh IIsi** (`iisi-play` / `iisi-probe` / `iisi-ui-test`):
  unmodified 512 KiB ROM (`36B7FB6C`), RBV + VDAC 640×480 color video, Egret
  3-wire ADB/RTC/PRAM, RBV `rIFR` bit-7-agnostic clear fix, ASC FIFO half-empty
  and empty edge-triggered interrupts, System 6.0.8 and 8 MiB System 7.0.1
  (1/8bpp) Finder regressions (`tools/iisi-test.sh`).
- Add original **Macintosh II** (`mac2-play` / `mac2-probe` / `mac2-ui-test`):
  unmodified 256 KiB 800K v2 ROM (`9779D2C4`), 68851 PMMU `PMOVE TC, An` /
  `PMOVE PSR, Dn` register support, 800K IWM floppy, Toby 640×480 NuBus color
  video, System 6.0.5 and 8 MiB System 7.0.1 (1/8bpp) Finder regressions
  (`tools/mac2-test.sh`).
- Add V8/Ariel 512×384 color video (512 KiB VRAM at `$50F40000`/`$00F40000`,
  Ariel RAMDAC CLUT with MSB-aligned 1/2/4bpp indexing + **16bpp RGB555
  Thousands of Colors**) and **Macintosh LC II** (`lc2-play` / `lc2-probe` /
  `lc2-ui-test`, unmodified 512 KiB ROM `35C28F5F`, up to 10 MiB RAM, System
  6.0.8 & System 7.0.1 1/8/16bpp Finder, `tools/lc2-test.sh`).
- Add **CUDA** 3-wire ADB/RTC/PRAM controller (`pkg/mac30/egret.blood`) and
  **Macintosh Color Classic** (`cc-play` / `cc-probe` / `cc-ui-test`,
  unmodified 1 MiB ROM `ECD99DC0`, Spice/V8 + Ariel 512×384 color video, up to
  10 MiB RAM, **Mac OS 7.5.3** 8bpp & 16bpp Finder, `tools/cc-test.sh`).

## 0.1.4

- Upgrade NCR 5380 SCSI bus (`pkg/macplus/scsi.blood`) to a multi-ID SCSI-1/2
  bus (target IDs 0–6 with priority arbitration) and add an AppleCD SC / Sony
  CDU-8003A SCSI CD-ROM target (`INQUIRY` type 5, `READ CAPACITY(10)`, `READ TOC`
  LBA/MSF, 2048-byte `READ(10)`, `MODE SELECT(6)` 2048/512 block-size switching,
  `MODE SENSE(6)/(10)`, write-protect sense), exposed via `--scsi-id N:PATH`,
  `--scsi-cd PATH`, and `--scsi-cd-id N:PATH`.
- Add live host serial transport (`--serial-pty`, `--serial-tcp PORT`) bridging
  Z8530 SCC Channel A TX/RX FIFOs to a macOS PTY or `127.0.0.1` TCP socket in
  `app/hostio.m`.
- Add NuBus Slot A DP8390 Ethernet card (`pkg/mac30/ethernet.blood`, `caps: []`)
  with valid NuBus Declaration ROM + Apple CRC, 16 KiB dual-port shared RAM,
  DP8390 register pages 0–2, RX/TX rings, Remote DMA, Slot A IRQ wiring into
  RBV (IIci) and VIA2 (IIcx), and localhost UDP packet bridge (`--ethernet`,
  `--eth-udp LOCAL:REMOTE`).
- Add interactive UX polish: live window title-bar RAM & device status and
  host-to-guest ASCII clipboard paste (`F11` / `Cmd+Shift+V`) with automatic
  Shift handling.
- Add 68030 ISA/MMU/FPU conformance tests (`pkg/mac30/cpu_tests.blood`),
  fixing `TRAPF` condition handling in `pkg/mac30/cpu.blood`.
- Expand `ROADMAP.md` and `BACKLOG.md` with upcoming Blood `0.0.26` upgrade and
  additional 68k Mac models (IIx, IIsi, LC/LC II, Color Classic, Mac II,
  Quadra 700/800/650, IIfx, and PowerBook 100/140/170).

## 0.1.3

- Add full **System 7.0.1** boot support across **Macintosh Plus (`--ram 4m`)**,
  **SE**, **Classic**, **SE/30**, **IIcx**, **IIci**, and **Classic II**,
  verified by `tools/sys7-test.sh` and `BLOODMAC_MODEL=classic2-s7 sh tools/ui-test.sh`.
- Add configurable RAM (`--ram 1m|2m|4m|6m|8m|16m`) with model validation and
  SE/30 / IIcx 8 MiB bank mirroring.
- Add Disk Copy 4.2 (`.image`) header and checksum unwrapping, runtime floppy
  eject/insert and swapping (`--swap-floppy`, F12 / Cmd+Opt+E / guest-eject
  auto-swap), and writable SCSI 512-byte diff overlays (`--scsi-overlay`) with
  a 256 MiB SCSI image cap.
- Upgrade 68030 CPU/MMU for System 7, 32-bit addressing, and Virtual Memory:
  `RTR` (`0x4e77`), `U`/`M` PTE bit updates, indirect descriptors, supervisor-only
  `S` enforcement, `PTEST` `A`-bit descriptor loading with full `MMUSR` bits,
  and Format B bus-error retry frames with `An` rollback.
- Fix System 7 device compatibility: NCR 5380 Pseudo-DMA `/REQ` handshake pulse,
  SE/30 & IIcx NuBus `EmptySlot` probing across `0x90000000..0xFEFFFFFF`, Toby
  20-bit slot VRAM mirroring for 32-Bit QuickDraw (1/8bpp color Finder), Egret
  68HC05 PRAM read/write (`0x02`/`0x08`) for Classic II SCSI boot & persistence,
  and standard non-parity IIci VIA1 Port A ID (`0xEF`) eliminating warm-boot
  parity alerts with `--pram`.
- Add extended ADB mappings for Control and arrow keys (`pkg/macplus/input.blood`)
  and verify 1/2/4/8bpp color depths on IIci (RBV) and IIcx (Toby) plus 16 MiB
  32-bit addressing on IIci.

## 0.1.2

- Add **Macintosh Classic** (`--model classic`) with 512 KiB ROM, 800K GCR and
  1.44MB MFM Finder boot and native ADB UI regression (`tools/classic-test.sh`).
- Add **Macintosh IIcx** (`iicx-play`, `iicx-probe`) with NuBus slot 9 Toby
  color video (`pkg/mac30/nubus.blood`), 640×480 CLUT rendering, and native UI
  regression (`tools/iicx-test.sh`).
- Add **Macintosh IIci** (`iici-play`, `iici-probe`) with RBV + VDAC built-in
  640×480 color video (`pkg/mac30/rbv.blood`), ASC FIFO mode, 68882 FPU
  (`pkg/mac30/fpu.blood`), long-format 68030 MMU descriptors, and native UI
  regression (`tools/iici-test.sh`).
- Add **Macintosh Classic II** (`classic2-play`, `classic2-probe`) with Eagle
  24-bit bus, `$009F9A80` monochrome display, and Apple Egret 3-wire
  ADB/RTC/PRAM controller (`pkg/mac30/egret.blood`), verified by
  `tools/classic2-test.sh` and `BLOODMAC_MODEL=classic2 sh tools/ui-test.sh`.
- Fix Macintosh 128K System 1.0 `$FFFFFE` boot failure while preserving System
  1.1 regressions.
- Expand 68030 instruction, MMU, and FPU coverage (`MOVEC`, `MOVE USP`,
  `MOVES`, `CAS`, `CAS2`, `CHK.L`, `CHK2`/`CMP2`, `TRAPcc`, `TAS`, `PACK`/`UNPK`,
  memory shifts, `TT0`/`TT1`, `PLOAD`/`PFLUSH`/`PTEST`, 68882 FPU) and add
  SE/30 timing, `RESET`, Sony drive, and audio volume unit tests.
- Add live macOS CoreAudio output (`app/audio.m`) respecting compact Mac VIA
  Port A and 68030 ASC hardware volume levels.
- Add non-destructive writable GCR/MFM floppy diff overlays (`--floppy-overlay`),
  persistent 256-byte PRAM (`--pram`), and Z8530 SCC TX/RX FIFOs with WR14
  local loopback (`--serial-loopback`).
- Add NCR 5380 SCSI-1 disk target (`pkg/macplus/scsi.blood`, `--scsi`) with
  Pseudo-DMA and verify unmodified Macintosh Plus and SE/30 Finder boot
  directly from SCSI without a floppy (`tools/scsi-test.sh`).
- Security hardening (bounded host reads, display/pointer validation, `RTE`
  frame loop cap) and performance optimization (event-driven IRQ scheduling,
  68030 TLB, fast-path memory access) preserving all deterministic hashes.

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
