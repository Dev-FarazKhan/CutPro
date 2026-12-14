# Contributing to CutPro

## Branches

Use `develop` for integration, a short-lived `feature/<topic>` or `fix/<topic>` branch for each change, and a pull request for reviewed updates to `main`. Do not force-push shared history.

## Before committing

1. Fetch the latest changes and check the working tree.
2. Make one coherent change and add or update tests when appropriate.
3. Inspect `git diff` and stage only the intended files.
4. Run `flutter analyze` and relevant `flutter test` commands. FFmpeg fixtures require a compatible executable; see `tool/verify_windows.ps1`.
5. Review staged changes for secrets, private media and third-party notices. Keep Firebase settings and signing material local.
6. Use a descriptive commit message such as `fix(editor): preserve caption range when trimming`.

## Evidence

For device behavior, record device/OS, test inputs (non-private fixtures), expected and actual output, and limitations. Do not mark a roadmap item verified without evidence. Update ROADMAP_STATUS.md or EDITOR_VERIFICATION_MATRIX.md when the evidence changes.

Historical archive imports are documented in docs/ARCHIVE_IMPORT.md; future commits should record actual new work.
