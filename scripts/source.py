"""Check Git index blobs and optionally build a source-only candidate."""
import argparse
import gzip
import hashlib
import io
from pathlib import Path
import re
import subprocess
import tarfile

README_SCREENSHOTS = {
    "docs/launcher.png": "896fd5dc8a74c11c14976c71320a295559646c21c4453e5e2329fd2a8d7b629b",
    "docs/mac128k-system10.png": "43fadc982a2416de276c8b9c680cacb312d52bf77b6fd35bdd77a91026c4d859",
    "docs/pm8500-macos91.png": "1d2ebc62d1dc2fa119d474580333304dd2f0551a31bcbd4cd0fcffc0a6d7698b",
    "docs/se30-finder.png": "96beb687f9e43fc42eaf1d7a43b4134cf1808d2b8d3c0d8688f3aa7a33cb241b",
}

ALLOWED = set("""
.gitattributes .gitignore .githooks/pre-commit .github/workflows/ci.yml .github/workflows/release.yml
AGENTS.md BACKLOG.md CHANGELOG.md LICENSE README.md ROADMAP.md THIRD-PARTY-NOTICES.md
workspace.blood package.lock play.command scripts/build.sh scripts/bundle-macos.sh scripts/make-icon.py scripts/release-macos.sh scripts/source.py
app/afp.blood app/audio.m app/cursor.m app/hostio.m app/launcher.blood app/main.blood app/net.blood app/package.blood app/vectors.blood app/window.blood
tools/boot-test.sh tools/cc-test.sh tools/cc2-test.sh tools/classic-test.sh tools/classic2-test.sh tools/conformance.py tools/early-test.sh tools/extra.sha256 tools/fdhd-test.sh tools/iici-test.sh tools/iicx-test.sh tools/iifx-test.sh tools/iisi-test.sh tools/iix-test.sh tools/lc2-test.sh tools/lc3-test.sh tools/mac2-test.sh tools/model-test.sh tools/pb-test.sh tools/pb100-test.sh tools/pb500-test.sh tools/pm6100-test.sh tools/pm7500-test.sh tools/q700-test.sh tools/q800-test.sh tools/q900-test.sh tools/scsi-test.sh tools/se-test.sh tools/se30-test.sh tools/sys7-test.sh tools/ui-test.sh tools/video824-test.sh
""".split())
ALLOWED.update(README_SCREENSHOTS.keys())
ALLOWED.update(f"pkg/macplus/{name}.blood" for name in """
    adb bus core_tests cpu device_tests devices diagnostic floppy hfs input mfm model package pmu rtc rtc_tests scsi state swim
""".split())
ALLOWED.update(f"pkg/mac30/{name}.blood" for name in "bus bus_tests cpu cpu_tests csc egret ethernet fpu iop nubus package quadra rbv sound state".split())
ALLOWED.update(f"pkg/macppc/{name}.blood" for name in "bus conformance_tests cpu dbdma fpu mace mesh mmu package pdm ppc_tests state swim3 tnt".split())


def git(*args):
    return subprocess.check_output(["git", *args])


def checked_files():
    files = {}
    if git("ls-files", "-u", "-z"):
        raise SystemExit("Unmerged paths in the Git index")
    for entry in git("ls-files", "--stage", "-z").split(b"\0")[:-1]:
        meta, name = entry.decode().split("\t", 1)
        mode, oid, stage = meta.split()
        if name not in ALLOWED or stage != "0" or mode not in ("100644", "100755"):
            raise SystemExit(f"Unreviewed path or mode: {name!r}")
        data = git("cat-file", "blob", oid)
        if name in README_SCREENSHOTS:
            if mode != "100644" or hashlib.sha256(data).hexdigest() != README_SCREENSHOTS[name]:
                raise SystemExit(f"Unreviewed README screenshot: {name}")
            files[name] = (0o644, data)
            continue
        if (len(data) >= 100_000 or re.search(rb"[^\t\n\r\x20-\x7e\x80-\xff]", data)
                or re.search(rb"[A-Za-z0-9+/]{256}", data)):
            raise SystemExit(f"Binary, oversized or encoded content: {name}")
        try:
            data.decode("utf-8")
        except UnicodeDecodeError as exc:
            raise SystemExit(f"Non-UTF-8 content: {name}") from exc
        files[name] = (int(mode, 8) & 0o777, data)
    return files


def app_version(files):
    text = files["app/package.blood"][1].decode("utf-8")
    m = re.search(r'^\s*version:\s*"([^"]+)"', text, re.MULTILINE)
    if not m:
        raise SystemExit("Could not parse version from app/package.blood")
    return m.group(1)


def archive(files):
    if ALLOWED != files.keys():
        raise SystemExit(f"Missing source: {sorted(ALLOWED - files.keys())}")
    root = f"bloodmac-{app_version(files)}"
    path = Path("target") / f"{root}-source.tar.gz"
    path.parent.mkdir(exist_ok=True)
    with path.open("wb") as output:
        with gzip.GzipFile(fileobj=output, mode="wb", filename="", mtime=0) as compressed:
            with tarfile.open(fileobj=compressed, mode="w") as tar:
                for name, (mode, data) in sorted(files.items()):
                    info = tarfile.TarInfo(f"{root}/{name}")
                    info.size, info.mode = len(data), mode
                    tar.addfile(info, io.BytesIO(data))
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    path.with_suffix(".gz.sha256").write_text(f"{digest}  {path.name}\n")
    print(path, digest)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--archive", action="store_true")
    args = parser.parse_args()
    files = checked_files()
    if ALLOWED != files.keys():
        raise SystemExit(f"Missing reviewed source: {sorted(ALLOWED - files.keys())}")
    print(f"Checked {len(files)} staged source files")
    if args.archive:
        archive(files)
