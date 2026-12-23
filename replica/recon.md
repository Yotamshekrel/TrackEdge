# Recon map: Brink (macOS)

Clean room. Built from watching the public reel and reading public pages only.
The original was not installed, unpacked or inspected.

- **Slice:** the whole 1.0 app, minus Magic Mouse mode and self-updating.
- **Core loop:** finger on a trackpad edge → slide → level changes, HUD shows it, a tick is felt.

## Sources

| source | what it gave |
| --- | --- |
| https://www.instagram.com/reels/DhPg9tER_t-/ | gestures, the coloured pill HUD, layout of the main panel |
| https://zerowing.in/brink/ | feature list, settings, FAQ, changelog |
| https://www.producthunt.com/products/brink-2 | requests and bug reports |

## Screens

| ID | screen | how you get there | key components | states |
| --- | --- | --- | --- | --- |
| S01 | Main panel | click the menu bar icon | status pill, live pad, 4 tiles, 2 sliders | ready, paused, needs access, no trackpad, control unavailable |
| S02 | Settings | button in S01 | switches, segmented pickers | login item error |
| S03 | Corners | tile in S01 | pad map, 4 action menus | default, all off |
| S04 | HUD | slide an edge or double-tap a corner | icon, bar, value | level, muted, skip, seek, unavailable |

## Flows

1. Slide right edge → volume. Left → brightness. Top → keyboard light.
2. Slide bottom edge → next or previous. The reel shows video scrubbing, the site says tracks. We do both, as a mode.
3. Double-tap a corner → chosen action (top right mutes by default).
4. Open panel → change a setting → it applies to the next touch.

## Complaints worth beating

- A user reports the Mac stopped taking clicks and keys. We install no event
  tap, so the app never sits between the user and their input.
- A user reports the keyboard light does not respond while sliding. We talk to
  the backlight directly and say so in the HUD when there is none.
