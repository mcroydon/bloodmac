"""Verify and run every case in each pinned SingleStepTests fixture."""
import hashlib
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
PIN = "64b253116a3de04aaac4346c43680960dc9b67e5"
BASE = f"https://raw.githubusercontent.com/SingleStepTests/m68000/{PIN}/v1"
MAX_FIXTURE_BYTES = 64 * 1024 * 1024
NAME_RE = re.compile(r"^[A-Za-z0-9._-]+$")
DIGESTS = {
    "AND.b": "dcc72a8ecf74ca6efc61a743ffdc475c448d8c0b517ae44b72044f6fc62246e4",
    "CMP.w": "628adb87b4aa54c8f050ceb5be543139204461eb56502c15abaaa68560785d38",
    "CMP.b": "577ea026c89e6f8c722d343cc42eb524c43d6861d205ce45abe65d9bfbb86ce5",
    "MOVE.w": "11c25e839789cb3902d12c0901b707fc5d039008424013375a03d6216efdf653",
    "MOVE.b": "b4400d361e6ef1f6dada70c613e95039161ad8142dfcb64b5cfa27bd5ee24959",
    "TST.b": "289681ae49b0a58b412663488c288bade03748638399aeeb4ed8fdd64d17dc2d",
    "TST.w": "0d16c2cfd8112aa82fbdda4883635ba31dba5810e14288762e0744429c2c7a78",
    "ADD.w": "bd596a3d2ed49b0e9619643dd1d85b07b05993465fde440ab011221561e629a2",
    "AND.w": "72f0e3ff75f1fff5f2ad221d5dcae703d7aff3256e77338a1a1594174a415e43",
    "SUB.w": "544902833ff09af419295b4a2bba70b5e55c2380b5444fe0107b89aa03fcb181",
    "SUBA.l": "788a2d5fac9563260f7771456425f484e812887a45a77b82d33cea1e70df4022",
    "MOVEA.l": "3329a76915e9b78dbf8ef0db4260339ab0458c9b4bfb22aabddfcf0f534c344c",
    "RTE": "6f2de0d6abc51528ff62498af4e61b311102300f9f4d5fb825681116b3a0249c",
    "RTS": "772f0bde0b6c82227edbcd374364f6ae07da6c5fa01ca469a368a053d57c5b63",
    "RTR": "05f83705c724ca94f9af80b9afab3800fee92c94c9a398a8fd774c9604727f6c",
    "BSR": "5e071f3914e0495a22e7e7d61848c3193e9c3b8f27a70bfa35d083f1e66b458f",
    "MOVEtoSR": "cf7ce17aacfc6be5a9db9456bd7d7d70206c13e456691245011064e6c0a43d75",
    "MOVEtoUSP": "f43a627e07e59c5bfc83f11ef756b1c743d0249186beb7b3f12ea16b66ea7a19",
    "MOVEfromUSP": "7dcd639e8f8619b78581940397ba5f07ad4378d879ae3b4fa90e5e2979379947",
    "ILLEGAL_LINEA": "83cff2cf6c8f39b849d17f1e4bcf4c9ad5de1349d91599b25ff19a2c08619353",
    "ILLEGAL_LINEF": "315e707ae69aedd927611d8467755b7ac5c9edb1623bad477f13e3bbe4d7f153",
    "TRAP": "fead4435111103b49ccdef17f60852c438d81f21f1fd9a5ffcac0c2548ad7a85",
    "ANDItoSR": "6636de1c0521d818ab34683b5278e60f6b89607557da631e887960ad8b3cc487",
    "ORItoSR": "783008bbc9e27ac0be3e5928ce7353dce4eb2a44e52a2d7eed660921f44796a6",
    "EORItoSR": "e0eb3039e3d117e5c52e94133cb0a7594a3a7251e378db5e5a8385822afa7117",
    "JMP": "2d64918cd078fcb174a5bdb60a24141cecc982b89304dc8b3af68b4055feb5b4",
    "NOP": "9cebf91f85b38304e2496c87613621cbb983d0274a083295492ca25e2331c2b2",
    "MOVE.q": "bfbe824891e79b72b7163cf40f2c338a40ce50510926cee2981ecc55fb687c13",
    "SWAP": "c68b48eca1bbfc9c43d9fd671a5b4bff2ca85b6c4a30415271da54317608205e",
    "EXT.l": "8aa149103720d7cdfd17ce1646ab381e0bf0baa41039c20e153851ff8d46b4af",
    "EXT.w": "d7210993a82ca83ba10d34171558f6f3fa2539f02b7a6a3886b1f61d716c35e9",
    "Bcc": "1f3df93507e9be800d8cced3d7f9f59d2b562e3f23b46badc23b5bb459383ed9",
    "DBcc": "69464a7cfc6bfdff0edb7ef4a0c8e49baa15d9809913c3261de29e76c263ca0a",
    "LEA": "4f30ade96e6cf65c0628b940858899f1e0db2b40b014207509c9881c4b72be29",
    "CMP.l": "fa6c930fc6ac273308a29d1a3e535dc3be4632071299a572b7da934e5cb743d8",
    "MOVEM.l": "b89ca3a4acbdd0e303a41d9fccfb67184dc7706d50cbab48c116e19a5f592bdd",
    "MOVEM.w": "0856263b984602dd2ca55fa8eac7f99fd8b48862facb917813692665d68201f9",
    "MOVE.l": "5b3c5b8de96ca76bfc2b12033541f31048d12a17172f6f286f59314450e8cc15",
}
for line in (ROOT / "tools/extra.sha256").read_text().splitlines():
    digest, name = line.split()
    if not NAME_RE.fullmatch(name):
        raise ValueError(f"Unsafe fixture name: {name!r}")
    DIGESTS[name] = digest


def main():
    cmd = "vectors30" if "--mac30" in sys.argv[1:] else "vectors"
    cache = Path.home() / ".cache" / "bloodmac" / PIN
    cache.mkdir(parents=True, exist_ok=True)
    total = 0
    for name, digest in DIGESTS.items():
        if not NAME_RE.fullmatch(name):
            raise ValueError(f"Unsafe fixture name: {name!r}")
        path = cache / f"{name}.json.bin"
        if path.exists():
            data = path.read_bytes()
        else:
            with urllib.request.urlopen(f"{BASE}/{path.name}", timeout=30) as response:
                data = response.read(MAX_FIXTURE_BYTES + 1)
            if len(data) > MAX_FIXTURE_BYTES:
                raise ValueError(f"Oversized fixture download: {path.name}")
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Fixture hash mismatch: {path}")
        if not path.exists():
            fd, tmp = tempfile.mkstemp(dir=cache, prefix=f".{name}.", suffix=".tmp")
            try:
                with os.fdopen(fd, "wb") as handle:
                    handle.write(data)
                os.replace(tmp, path)
            except BaseException:
                os.unlink(tmp)
                raise
        total += struct.unpack_from("<I", data, 4)[0]
        print(name, end=" ", flush=True)
        subprocess.run([ROOT / "target/bloodmac", cmd, path], check=True)
    print(f"Passed {total} cases across {len(DIGESTS)} complete fixture files ({cmd})")


if __name__ == "__main__":
    main()
