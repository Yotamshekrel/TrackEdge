# Architecture

| layer | choice | why |
| --- | --- | --- |
| app | Swift, SwiftUI + AppKit, macOS 13+ | the job is native APIs, no web layer needed |
| build | Swift Package + one shell script | no Xcode project to maintain |
| storage | one JSON value in UserDefaults | a dozen preferences, no database |

## Two targets

- `TrackEdgeCore`: pure value types. Touch frames in, gesture events out. No AppKit, fully unit tested.
- `TrackEdge`: the app. Reads touches, applies levels, draws UI.

```
trackpad → TouchSource → GestureEngine → SlideSession → SystemControls → HUD + haptic
                          (TrackEdgeCore)       (TrackEdgeCore)
```

## Decisions

- **No event tap.** Levels are set directly, not by faking keys. Only skipping
  tracks, seeking and play/pause post keys, so only they need Accessibility.
- **Private frameworks** (`MultitouchSupport`, `DisplayServices`, `CoreBrightness`)
  have no public equivalent. They are loaded at run time and every symbol is
  optional: a missing one disables one control, not the app. It also means no
  Mac App Store.
- **Pointer hold always lets go**: on lift, on a watchdog timeout, on pause and on quit.

## Build order

S04 with the core loop, S01, S03, S02.
