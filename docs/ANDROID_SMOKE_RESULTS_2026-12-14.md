# Android smoke test results — 2026-12-14

## Scope and provenance

Developer-reported manual smoke checks on a physical Android 17 (API 37) handset, using a debug APK built locally after the screenshot gallery commit `db2c719`. Flutter 3.47.4; local static analysis reported no issues and the debug build succeeded. The replacement APK was signed with the matching existing debug certificate; the developer subsequently confirmed all seven checklist items worked. This is a developer report, not an independently witnessed test run.

| Check | Reported result |
| --- | --- |
| Existing saved projects remain available | Pass |
| Updated sign-in branding | Pass |
| Recent project ordering | Pass |
| Auto captions | Pass |
| Text editing | Pass |
| Video export | Pass |
| Exported video saved to Gallery | Pass |

## Limitations and follow-up

Detailed media provenance, exact export settings, caption timing accuracy, frame-level comparisons, account-provider tests, recovery cases and full regression coverage were not recorded in this smoke report. The full scenarios in [ANDROID_SMOKE_TEST_PLAN.md](ANDROID_SMOKE_TEST_PLAN.md) remain separate. Automated CI status must be verified before merging. Do not publish signing keys, private media, account details or application-data backups.
