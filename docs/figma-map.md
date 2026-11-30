# Figma map

The app is redesigned from Figma "Orbit App – Earth Day Night" (file
`XPIeLgaUoCSYFzCVQ5coOY`). Don't cling to Figma: tune values in code, in the
constants noted below. The code is the source of truth for sizes.

| Screen | Figma node | Code |
|---|---|---|
| Calendar | `55:4335` | `features/calendar/` |
| Calendar add/edit popup | `64:5813` | `LogEditorPopup` |
| Settings mock | `118:646` | `features/settings/` |
| Top bar "Liquid glass" | `36:4521` | `common_widgets/glass_top_bar.dart` |
| Running / over / ringing shift screens | `36:4521`, `90:777`, `94:2730` | `shift_panel.dart` |
| Caption | `90:990` | `shift_caption.dart` |
| Swipe hints, Day | `94:2730` | `sliding_arrows.dart` |
| Swipe hints, Night | `3:3` | `sliding_arrows.dart` |
| Orbit "Paths" frame | `6:581` | `orbit_paths.dart` |
| Night text | "Home – Night" | `night_readout.dart` |

Calendar and Settings follow the Figma look with Roboto, near-black surfaces and
the user's accent colour where Figma uses blue. The Clock tab is the animated
Day/Night home scene.

## Where to tune

- Timing and look: `AppConstants` (`sceneDuration`, `shiftIntroDuration`,
  `ringTurnsPerSecond`, `ringOpacity`, `clockOutLoopDuration`, `debugTimeScale`,
  `sceneSwipeMinDistance`).
- Orbit shapes: `OrbitCurves`.
- Scene frame and reference phone: `SceneLayout`.
- Caption distance and size: `ShiftCaption.gap`, `ShiftCaption.fontSize`.
- Arrows position: `SlidingArrows.liftUp`.
- Stars are ONE image exported at 3x; if re-exported at another size, change the
  box height in `scene_backdrop.dart`.

## Assets

Cats and icons are SVG (`flutter_svg`). Light cat variants exist in
`assets/cats/` (`*_cat.svg`), picked by `CatAssets.themed`.
