#!/usr/bin/env python3
"""Read-only comparison of a CutPro ZIP with a GitHub recursive Git tree.

Run with:
  gh api 'repos/Dev-FarazKhan/CutPro/git/trees/main?recursive=1' > tree.json
  python tool/audit_source_archive.py --archive latest.zip --tree-json tree.json

This utility never extracts files, runs archive code, or uploads archive content.
It does not claim that equal hashes prove licensing, security, or device quality.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from collections import Counter
from pathlib import Path
from stat import S_IFMT, S_IFLNK
from zipfile import ZipFile

# Explicit decompression limits keep the read-only check safe on untrusted ZIPs.
MAX_MEMBERS = 20_000
MAX_MEMBER_BYTES = 64 * 1024 * 1024
MAX_ARCHIVE_SOURCE_BYTES = 512 * 1024 * 1024

PRIVATE_BASENAMES = {
    ".env", "google-services.json", "googleservice-info.plist",
    "firebase_options.dart", "key.properties", "local.properties",
}
PRIVATE_SUFFIXES = (".jks", ".keystore", ".p12", ".pfx", ".pem", ".key")
GENERATED_PARTS = {
    ".git", ".gradle", ".kotlin", ".dart_tool", "build", "coverage",
    "ephemeral", ".idea", ".vscode", ".cxx", "deriveddata",
}
GENERATED_BASENAMES = {
    ".flutter-plugins", ".flutter-plugins-dependencies", ".packages",
    "generatedpluginregistrant.java", "generatedpluginregistrant.h",
    "generatedpluginregistrant.m", "generated.xcconfig",
    "flutter_export_environment.sh",
}
TEXT_SUFFIXES = {
    ".md", ".yaml", ".yml", ".json", ".svg", ".xml", ".dart",
    ".kt", ".java", ".swift", ".kts", ".gradle", ".properties",
    ".txt", ".sh", ".bat", ".ps1", ".c", ".cc", ".cpp", ".h",
    ".hpp", ".html", ".css", ".js", ".plist", ".pbxproj",
    ".xcconfig", ".cmake",
}


def classify_path(raw: str) -> tuple[str, str]:
    """Return normalized repository path and policy category."""
    name = raw.replace("\\", "/")
    components = name.split("/")
    if not name or name.startswith("/") or any(
        part in ("", ".", "..") for part in components
    ) or any(ord(char) < 32 or ord(char) == 127 for char in name) or ":" in components[0]:
        return name, "unsafe"
    lowercase = [part.lower() for part in components]
    base = lowercase[-1]
    if (
        base in PRIVATE_BASENAMES
        or base.startswith(".env.")
        or base.endswith(PRIVATE_SUFFIXES)
        or "service-account" in base
        or "credential" in base
        or "secret" in base
    ):
        return name, "private"
    if (
        any(part in GENERATED_PARTS for part in lowercase)
        or base in GENERATED_BASENAMES
        or base.endswith((".iml", ".ipr", ".iws", ".apk", ".aab", ".zip", ".log"))
        or (len(lowercase) > 1 and lowercase[0] == "android"
            and lowercase[1] == ".kotlin")
    ):
        return name, "generated"
    return name, "source"


def git_blob_hash(data: bytes) -> str:
    return hashlib.sha1(
        b"blob " + str(len(data)).encode("ascii") + b"\x00" + data
    ).hexdigest()


def file_sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def audit(archive: Path, tree: dict) -> dict:
    if tree.get("truncated") is not False or not isinstance(tree.get("tree"), list):
        raise ValueError("A complete (non-truncated) GitHub recursive tree is required")
    remote = {
        entry["path"]: entry["sha"]
        for entry in tree["tree"]
        if entry.get("type") == "blob"
        and isinstance(entry.get("path"), str)
        and isinstance(entry.get("sha"), str)
    }
    findings = []
    seen = set()
    source_bytes = 0
    with ZipFile(archive) as source:
        if len(source.infolist()) > MAX_MEMBERS:
            raise ValueError("ZIP contains too many entries to audit safely")
        for entry in source.infolist():
            if entry.is_dir() or entry.filename.endswith(("/", "\\")):
                continue
            name, policy = classify_path(entry.filename)
            identity = name.casefold()
            if identity in seen:
                findings.append({"path": name, "status": "duplicate"})
                continue
            seen.add(identity)
            if entry.create_system == 3 and S_IFMT(entry.external_attr >> 16) == S_IFLNK:
                findings.append({"path": name, "status": "unsafe"})
                continue
            if policy != "source":
                findings.append({"path": name, "status": policy})
                continue
            if (entry.file_size > MAX_MEMBER_BYTES or
                    source_bytes + entry.file_size > MAX_ARCHIVE_SOURCE_BYTES):
                findings.append({"path": name, "status": "oversized"})
                continue
            # Bound decompression even if the ZIP metadata reports a wrong size.
            with source.open(entry) as handle:
                payload = handle.read(MAX_MEMBER_BYTES + 1)
            if len(payload) > MAX_MEMBER_BYTES or (
                    source_bytes + len(payload) > MAX_ARCHIVE_SOURCE_BYTES):
                findings.append({"path": name, "status": "oversized"})
                continue
            source_bytes += len(payload)
            own = git_blob_hash(payload)
            target = remote.get(name)
            if target is None:
                status = "missing"
            elif target == own:
                status = "exact"
            elif (
                Path(name).suffix.lower() in TEXT_SUFFIXES
                and b"\r\n" in payload
                and git_blob_hash(payload.replace(b"\r\n", b"\n")) == target
            ):
                status = "line_ending_only"
            else:
                status = "different"
            findings.append({"path": name, "status": status})
    counts = dict(sorted(Counter(entry["status"] for entry in findings).items()))
    return {
        "archive_name": archive.name,
        "archive_sha256": file_sha256(archive),
        "github_tree_sha": tree.get("sha"),
        "counts": counts,
        "findings": findings,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, required=True)
    parser.add_argument("--tree-json", type=Path, required=True)
    parser.add_argument("--report-json", type=Path)
    args = parser.parse_args()
    tree = json.loads(args.tree_json.read_text(encoding="utf-8"))
    report = audit(args.archive, tree)
    if args.report_json:
        args.report_json.write_text(
            json.dumps(report, indent=2) + "\n", encoding="utf-8"
        )
    print("Archive SHA-256:", report["archive_sha256"])
    print("GitHub tree SHA:", report["github_tree_sha"])
    print("Files:", report["counts"])
    attention = {
        "missing", "different", "unsafe", "duplicate", "private", "oversized"
    }
    for item in report["findings"]:
        if item["status"] in attention:
            print(item["status"] + ":", item["path"])
    return 2 if any(
        report["counts"].get(key, 0)
        for key in ("missing", "different", "unsafe", "duplicate", "oversized")
    ) else 0


if __name__ == "__main__":
    raise SystemExit(main())
