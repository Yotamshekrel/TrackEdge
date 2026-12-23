# Build log

| screen | date | state | missing | harder than expected |
| --- | --- | --- | --- | --- |
| S04 HUD and core loop | 2026-12-23 | done | timecode while scrubbing | macOS accepts keyboard light levels in a bright room, reports success and does nothing. The HUD now says so. |
| S01 Main panel | 2026-12-23 | done | | A new menu bar icon needs a moment before a panel can open from it. |
| S03 Corners | 2026-12-23 | done | | With tap to click on, corner taps also click. Blocking that takes an event tap, which we chose not to install. |
| S02 Settings | 2026-12-23 | done | | |

## Checked

Unit and flow tests, the three real controls, and the running app's own panel
driven through accessibility (open, settings, corners, back, pause, resume).

## Not judged yet: needs a hand on the trackpad

Haptic strength, pointer hold, default speed and edge depth, palm mistakes.
- 2026-12-23 renamed from the working name to TrackEdge, version 1.0.0, new icon (four edge bars).
