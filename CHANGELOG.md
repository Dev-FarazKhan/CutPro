# Changelog

## Unreleased

- Reconcile the complete latest project ZIP inventory (1,993 file entries): 1,883 exact matches, 49 line-ending-only matches, 41 intentionally divergent tracked files and 20 generated exclusions, with no missing shareable source paths.
- Add a reproducible, read-only latest-ZIP vs GitHub tree audit with private/generated-file exclusions, line-ending-aware Git blob comparison, and regression checks in CI.
- Verify content-addressed parity for the tracked Android (1,676 files), iOS (40), macOS (28), Windows (18), Linux (10), web (7) and asset (28) snapshots; preserve later GitHub improvements instead of blindly replacing them from an earlier ZIP.
- Protect overlapping audio tracks from clipping using a delay-compensated mix limiter without automatic amplification.
- Preserve complete phrases when native word timings overlap or exceed their phrase; order recognized cues before timeline assembly.
- Validate caption window parameters and keep seam context bounded to the timeline.
- Verify the final AAC soundtrack count, duration, channel count and sample rate when reported by the media probe.

- Keep trim and move operations within valid timeline boundaries, even with malformed blocked ranges.
- Step to the next or previous frame from off-grid playhead positions, and cache cut boundaries and unchanged video timelines.
- Keep discrete edits separate from pending slider gestures in undo history; verify range drag undo and redo.
- Report preview readiness only after a successful seek and prevent retired player cleanup failures from blocking subsequent seeks.

- Reject invalid subtitle timestamps and ranges, normalize subtitle line endings, and retain deterministic cue order.
- Keep empty speed curves at normal playback during rendering; validate stepped ramps and clip speed limits.
- Safely parse silence detection timestamps; handle invalid ranges without exceptions.
- Bound pending preview work, cache only successful previews, and allow transient failures to retry.
- Saturate export storage reservations and report final progress and cancellation-state changes reliably.
- Refresh repository URLs and the default-branch CI badge following the GitHub account rename.

- Added repository contribution and review processes.
- Previous development imported as a traceable baseline; see [archive provenance](docs/ARCHIVE_IMPORT.md).

## 1.0.0+1 — Imported baseline (2026-12-14)

This is the version in pubspec.yaml, not a published or production-ready release.

- Restored application shell, media library, timeline editing, captions, visual layers, audio and export services from available archives.
- Restored native AI integration, tests and existing implementation and acceptance reports.
- Private Firebase and signing configuration excluded.

Open work includes handset acceptance, caption alignment, effect/filter intervals, gallery export coverage and dependency/asset redistribution verification. Consult ROADMAP_STATUS.md and EDITOR_VERIFICATION_MATRIX.md for detailed evidence.
