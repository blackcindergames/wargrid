"""Installs the release export templates CI needs, after checking the pinned SHA-256.

usage: install_export_templates.py EXPECTED_SHA256 VERSION   (VERSION like 4.8-stable)
"""

import hashlib
import json
import os
import sys
import tempfile
import zipfile
from pathlib import Path

import install_godot

WANTED = (
    "version.txt",
    "linux_release.x86_64",
    "windows_release_x86_64.exe",
    "windows_release_x86_64_console.exe",
    "macos.zip",
    "web_nothreads_release.zip",
    "web_release.zip",
)
STAMP = ".installed.json"  # archive pin plus the SHA-256 of each installed file


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def templates_dir(version: str) -> Path:
    base = Path(os.environ["APPDATA"]) / "Godot" if os.name == "nt" else Path.home() / ".local" / "share" / "godot"
    return base / "export_templates" / version.replace("-", ".")


def intact(target: Path, expected: str) -> bool:
    try:
        stamp = json.loads((target / STAMP).read_text())
        return stamp["archive"] == expected and all(
            sha256((target / name).read_bytes()) == stamp["files"][name] for name in WANTED
        )
    except (OSError, ValueError, KeyError):
        return False


def main() -> None:
    expected, version = sys.argv[1], sys.argv[2]
    target = templates_dir(version)
    if intact(target, expected):
        print("templates already installed:", target)
        return
    with tempfile.TemporaryDirectory() as scratch:
        archive = Path(scratch) / f"Godot_v{version}_export_templates.tpz"
        install_godot.download(version, archive)
        digest = hashlib.sha256()
        with archive.open("rb") as handle:
            for chunk in iter(lambda: handle.read(1 << 20), b""):
                digest.update(chunk)
        if digest.hexdigest() != expected:
            raise SystemExit(f"export template checksum mismatch: {digest.hexdigest()}")
        target.mkdir(parents=True, exist_ok=True)
        files = {}
        with zipfile.ZipFile(archive) as bundle:
            for name in WANTED:
                data = bundle.read(f"templates/{name}")
                (target / name).write_bytes(data)
                files[name] = sha256(data)
        (target / STAMP).write_text(json.dumps({"archive": expected, "files": files}))
    print("templates installed:", target)


if __name__ == "__main__":
    main()
