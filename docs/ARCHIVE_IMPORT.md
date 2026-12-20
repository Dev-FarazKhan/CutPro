# Archive import provenance

This repository imports existing source snapshots on 14 December 2026. The earliest provided archive is already a developed application. No original Git history or initial one-line snapshot was supplied. Commit dates are import dates; module commits are an organizational decomposition of the final snapshot, not evidence of historical chronology. Intermediate states were not built or tested here. The implementation and acceptance reports are supplied project records, not independent verification by the importer.

## Input archives

| Archive | SHA-256 | Imported source files |
|---|---|---:|
| CutPro_Consolidated_Source(1).zip | `4fdce47489ebfb93222c391937ee13e223f8a44c75581a0fcaf7b73fc79d385e` | 35 |
| CutPro_Cumulative_Update_2(1).zip | `8343ed57fb668bbdfd637de2c32cccf65bf9a2f07153d709f08493fd71bb93a1` | 35 |
| CutPro_Cumulative_Update_3(1).zip | `cc67e177168f48c12f302aaecca47dc3f3d5d26e927e41641879d59673cbd7bb` | 36 |
| CutPro_GitHub_Safe_20261214_190745.zip | `ecd05ccee2d1cca47af3fd3ccf48c89cabee99777fb819741af5ac4bdab45ba3` | 1909 |

## Import scope

Root README and .gitignore are managed in the destination repository. Installer wrappers outside Source/ in the early archives, IDE metadata, generated plugin files and machine-specific generated configuration are excluded. The supplied Gradle wrapper, native runtime and dependency notices are retained. Do not publish an APK or redistribute third-party binaries until applicable licenses and asset rights are verified. The supplied dependency evidence records license claims but is not a legal clearance. Firebase configuration is intentionally absent; configure a separate Firebase project locally.

## Reconstructed commits

| Import message | Changed files |
|---|---:|
| chore(import): import earliest available CutPro source snapshot | 35 |
| fix(import): restore cumulative update 2 editor and export changes | 3 |
| fix(import): restore cumulative update 3 text overlay rendering | 4 |
| chore(import): update Flutter dependencies and Android build configuration | 4 |
| feat(import): integrate application shell and authentication workflows | 5 |
| feat(import): restore media library and project recovery workflows | 31 |
| feat(import): restore editor state and timeline operations | 10 |
| feat(import): restore clip motion, keyframes and speed controls | 15 |
| feat(import): restore visual layers and rendering filters | 13 |
| feat(import): restore caption styling and subtitle workflows | 14 |
| feat(import): restore audio mixing and noise reduction | 8 |
| build(import): restore pinned whisper.cpp native runtime and MIT notice | 1631 |
| feat(import): restore Android offline speech and image processing integration | 23 |
| feat(import): restore video render, playback and gallery export verification | 11 |
| feat(import): restore Android launcher branding and manifest resources | 13 |
| chore(import): restore auxiliary Flutter platform scaffolding | 103 |
| test(import): restore remaining workflow and regression tests | 5 |
| chore(import): restore Windows verification tooling | 1 |
| docs(import): restore implementation reports and acceptance evidence | 6 |

## Excluded paths from latest snapshot

- `.gitignore`
- `README.md`
- `android/app/src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java`
- `ios/Flutter/flutter_export_environment.sh`
- `ios/Flutter/Generated.xcconfig`
- `ios/Runner/GeneratedPluginRegistrant.h`
- `ios/Runner/GeneratedPluginRegistrant.m`

## Subsequent archive comparison (20 December 2026)

The later file `CutPro_Latest_20261220_111438.zip` (SHA-256 `2a928b84e4ad2afa33583a00b9905078907398f295ba3963d85444546a2ee325`) is a **post-import comparison source**, not a second baseline import. The compared tracked-platform snapshots match `main` by Git blob hashes: 1,676 Android files (including 1,631 vendored Whisper/ggml files), 40 iOS, 28 macOS, 18 Windows, 10 Linux, 7 web, and 28 assets. Generated local files were excluded; 17 project documentation files match after normalizing Windows line endings. Reviewed feature ports #20–#22 are preserved instead of overwriting them with older ZIP code.

See [latest ZIP synchronization evidence](ZIP_SYNC_VERIFICATION_2026-12-20.md) and the read-only `tool/audit_source_archive.py` utility. This does not certify the full native/platform snapshot, release licenses or physical-device behavior.

### Final 1,993-file ZIP reconciliation

The definitive [December 20 manifest reconciliation](FINAL_ARCHIVE_RECONCILIATION_2026-12-20.md) compares all original ZIP file entries with the then-current GitHub `main` tree. It confirms that all 1,973 non-generated ZIP paths are represented (1,883 raw matches, 49 newline-normalized matches and 41 post-import content differences); 20 generated/machine-local files are excluded. The comparison does not replace code-review judgment, Android device testing or independent license clearance.
