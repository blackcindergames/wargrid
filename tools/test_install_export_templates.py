import hashlib
import io
import os
import sys
import tempfile
import unittest
import zipfile
from pathlib import Path
from unittest import mock

import install_export_templates
import install_godot


class InstallExportTemplates(unittest.TestCase):
    def test_downloads_through_install_godot(self) -> None:
        with (
            tempfile.TemporaryDirectory() as home,
            mock.patch.dict(os.environ, {"HOME": home, "APPDATA": home}),
            mock.patch.object(sys, "argv", ["install_export_templates.py", "0" * 64, "4.7.2-stable"]),
            mock.patch.object(install_godot, "download", side_effect=lambda _v, p: Path(p).write_bytes(b"x")) as fetch,
            self.assertRaises(SystemExit),  # the fake archive fails the checksum
        ):
            install_export_templates.main()
        version, archive = fetch.call_args.args
        self.assertEqual((version, archive.name), ("4.7.2-stable", "Godot_v4.7.2-stable_export_templates.tpz"))


def fake_templates() -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as bundle:
        for name in install_export_templates.WANTED:
            entry = zipfile.ZipInfo(f"templates/{name}", date_time=(1980, 1, 1, 0, 0, 0))
            bundle.writestr(entry, f"content of {name}".encode())
    return buffer.getvalue()


class InstalledTemplates(unittest.TestCase):
    def install(self, home: str) -> mock.Mock:
        archive = fake_templates()
        expected = hashlib.sha256(archive).hexdigest()
        with (
            mock.patch.dict(os.environ, {"HOME": home, "APPDATA": home}),
            mock.patch.object(sys, "argv", ["install_export_templates.py", expected, "4.7.2-stable"]),
            mock.patch.object(
                install_godot, "download", side_effect=lambda _v, p: Path(p).write_bytes(archive)
            ) as fetch,
        ):
            install_export_templates.main()
        return fetch

    def installed_file(self, home: str) -> Path:
        with mock.patch.dict(os.environ, {"HOME": home, "APPDATA": home}):
            return install_export_templates.templates_dir("4.7.2-stable") / "linux_release.x86_64"

    def test_the_threaded_web_template_is_installed(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            self.install(home)
            threaded = self.installed_file(home).parent / "web_release.zip"
            self.assertEqual(threaded.read_bytes(), b"content of web_release.zip")

    def test_intact_templates_are_not_downloaded_again(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            self.install(home)
            self.assertEqual(self.install(home).call_count, 0)

    def test_a_truncated_template_is_installed_again(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            self.install(home)
            broken = self.installed_file(home)
            broken.write_bytes(b"con")
            self.assertEqual(self.install(home).call_count, 1)
            self.assertEqual(broken.read_bytes(), b"content of linux_release.x86_64")

    def test_templates_of_another_pin_are_installed_again(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            self.install(home)
            stamp = self.installed_file(home).parent / install_export_templates.STAMP
            stamp.write_text(stamp.read_text().replace(hashlib.sha256(fake_templates()).hexdigest(), "0" * 64))
            self.assertEqual(self.install(home).call_count, 1)


if __name__ == "__main__":
    unittest.main()
