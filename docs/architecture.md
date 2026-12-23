# Torrent Studio 0.1 — Deep Ocean

Windows x64 portable client, Italian UI. Approved Deep Ocean design, Jost font. No unapproved visual changes.

## Architecture
- Python 3.12, PySide6 Qt Quick/QML, libtorrent 2.x (Windows wheel availability to be tested).
- Engine separate from UI; local session data beside executable; no registry dependency or telemetry added by application.
- Torrent and magnet import, pause/resume, progress, transfer rates and ETA.
- Save resume data asynchronously and restore on launch.
- Windows CI: dependency installation, smoke tests, portable directory packaging and artifact upload.

## Acceptance
Test legal Linux distribution torrents, restart/resume, paths with spaces, operation without administrator privileges, and moving portable directory. Verify third-party licenses and notices before distribution. No release until Windows tests pass.
