"""Pure-Python regression checks for safe CutPro ZIP comparison."""
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parent))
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

    def test_rejects_partial_tree(self):
        with tempfile.TemporaryDirectory() as folder:
            archive = Path(folder) / "empty.zip"
            with ZipFile(archive, "w"):
                pass
            with self.assertRaises(ValueError):
                audit(archive, {"sha": "x", "truncated": True, "tree": []})


if __name__ == "__main__":
    unittest.main()
