"""Pure-Python regression checks for safe CutPro ZIP comparison."""
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile, ZipInfo
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audit_source_archive as archive_audit
from audit_source_archive import audit, classify_path, git_blob_hash


class ArchiveAuditTests(unittest.TestCase):
    def test_git_blob_hash(self):
        self.assertEqual(
            git_blob_hash(b"hello\n"),
            "ce013625030ba8dba906f756967f9e9ca394464a",
        )

    def test_sensitive_and_generated_paths(self):
        for name in (
            "android/app/google-services.json",
            "ios/Flutter/ephemeral/flutter_native_integration.env",
            "android/.kotlin/sessions/state",
            "android/build/generated/file",
            "ios/Runner/GeneratedPluginRegistrant.m",
            "android/cutpro_android.iml",
        ):
            self.assertNotEqual(classify_path(name)[1], "source", name)
        for name in (
            "../private.txt", "/outside.txt", "project/../../secret",
            "C:\\Users\\Home\\token.txt",
        ):
            self.assertEqual(classify_path(name)[1], "unsafe", name)
        self.assertEqual(classify_path("lib\\main.dart"), ("lib/main.dart", "source"))

    def test_matches_crlf_missing_and_changed_without_extracting(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "project.zip"
            with ZipFile(archive, "w") as dst:
                dst.writestr("lib\\main.dart", b"void main() {}\n")
                dst.writestr("docs\\README.md", b"Line one\r\nLine two\r\n")
                dst.writestr("assets\\icon.png", b"PNG")
                dst.writestr("lib\\changed.dart", b"unexpected")
                dst.writestr("lib\\missing.dart", b"new file")
                dst.writestr("android\\.kotlin\\sessions\\state", b"cache")
                dst.writestr("android\\app\\google-services.json", b"private")
                dst.writestr("lib\\main.dart", b"duplicate")
            tree = {
                "sha": "tree-ref",
                "truncated": False,
                "tree": [
                    {"type": "blob", "path": "lib/main.dart",
                     "sha": git_blob_hash(b"void main() {}\n")},
                    {"type": "blob", "path": "docs/README.md",
                     "sha": git_blob_hash(b"Line one\nLine two\n")},
                    {"type": "blob", "path": "assets/icon.png",
                     "sha": git_blob_hash(b"PNG")},
                    {"type": "blob", "path": "lib/changed.dart",
                     "sha": git_blob_hash(b"different")},
                ],
            }
            report = audit(archive, tree)
            self.assertEqual(report["counts"], {
                "different": 1,
                "duplicate": 1,
                "exact": 2,
                "generated": 1,
                "line_ending_only": 1,
                "missing": 1,
                "private": 1,
            })
            self.assertEqual(report["github_tree_sha"], "tree-ref")

    def test_control_characters_are_unsafe(self):
        for value in ("lib/invalid\nname.dart", "lib/tab\tname.dart"):
            self.assertEqual(classify_path(value)[1], "unsafe")

    def test_case_insensitive_collisions_are_not_silently_overwritten(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "duplicate-casing.zip"
            with ZipFile(archive, "w") as dst:
                dst.writestr("lib/Clip.dart", b"one")
                dst.writestr("lib/clip.dart", b"two")
            tree = {"sha": "tree", "truncated": False, "tree": [
                {"type": "blob", "path": "lib/Clip.dart",
                 "sha": git_blob_hash(b"one")},
            ]}
            report = audit(archive, tree)
            self.assertEqual(report["counts"], {"duplicate": 1, "exact": 1})

    def test_symbolic_link_is_rejected_without_reading_target(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "symlink.zip"
            member = ZipInfo("lib/link.dart")
            member.create_system = 3
            member.external_attr = (0o120777 << 16)
            with ZipFile(archive, "w") as dst:
                dst.writestr(member, b"../../credentials")
            report = audit(archive, {
                "sha": "tree", "truncated": False, "tree": [],
            })
            self.assertEqual(report["counts"], {"unsafe": 1})

    def test_decompression_limits_do_not_read_large_entries(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "large.zip"
            with ZipFile(archive, "w") as dst:
                dst.writestr("lib/a.dart", b"sample")
            tree = {"sha": "tree", "truncated": False, "tree": []}
            with patch.object(archive_audit, "MAX_MEMBER_BYTES", 2):
                report = audit(archive, tree)
            self.assertEqual(report["counts"], {"oversized": 1})
            with patch.object(archive_audit, "MAX_ARCHIVE_SOURCE_BYTES", 3):
                report = audit(archive, tree)
            self.assertEqual(report["counts"], {"oversized": 1})

    def test_rejects_archives_with_excessive_entries(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "many.zip"
            with ZipFile(archive, "w") as dst:
                dst.writestr("lib/safe.dart", b"ok")
                dst.writestr("lib/other.dart", b"ok")
            with patch.object(archive_audit, "MAX_MEMBERS", 1):
                with self.assertRaisesRegex(ValueError, "too many entries"):
                    audit(archive, {"sha": "tree", "truncated": False, "tree": []})

    def test_rejects_partial_tree(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "empty.zip"
            with ZipFile(archive, "w"):
                pass
            with self.assertRaises(ValueError):
                audit(archive, {"sha": "x", "truncated": True, "tree": []})


if __name__ == "__main__":
    unittest.main()
