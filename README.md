# TrackEdge

A macOS menu bar app that turns the edges of the trackpad into controls.

| edge | does |
| --- | --- |
| right | volume |
| left | screen brightness |
| top | keyboard light |
| bottom | change track, or scrub the front video |
| double-tap a corner | an action you choose; top right mutes |

Hold ⇧⌥ while sliding for quarter steps.

## Build

```bash
scripts/build-app.sh
```

This writes `dist/TrackEdge.app` (macOS 13 or later). An ad-hoc signature changes on
every build, so macOS forgets the Accessibility grant. Set `SIGN_IDENTITY` to a
certificate name to keep it.

## Test

```bash
swift test
```

`TRACKEDGE_HARDWARE=1 swift test` also nudges this Mac's real volume, brightness and
keyboard light, then puts them back.

## Good to know

- Only media keys need Accessibility access. Volume, brightness and corners do not.
- It uses private system frameworks, so it cannot be sold in the Mac App Store.
- Follow what it recognises: `log stream --info --predicate 'subsystem == "app.trackedge.TrackEdge"'`
