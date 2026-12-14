# Development plan

This is a proposed work breakdown, not a claim that the listed tasks are complete. Prioritize the current Android editing experience before experimental AI work.

| Milestone | Acceptance focus |
| --- | --- |
| M1: Baseline and CI | Clean analysis, repeatable tests, dependency and asset inventory |
| M2: Project and media | Authentication, import, missing-media replacement, autosave and recovery |
| M3: Timeline and canvas | Trim, split, range editing, gestures, undo/redo and keyframe precision |
| M4: Text and captions | English/Urdu timing, caption styling, batch operations and synchronization |
| M5: Audio and visuals | Audio mixing, effects, filters, independent ranges, masks and transitions |
| M6: Export | Preview/export parity, Gallery acceptance, dimensions, duration and audio |
| M7: Performance and usability | Device frame pacing, storage limits, UI consistency and accessibility |
| M8: Release readiness | Regression suite, device acceptance, licensing, signing and documentation |

Use ROADMAP_STATUS.md as the detailed requirements inventory. The imported history comprises 23 baseline commits. The 400-commit goal is a planning target, not an acceptance criterion. Split future real changes into reviewable units; never fabricate past activity or create empty commits to meet a number.

Each completed work item should link to its change, tests, and any remaining limitations.
