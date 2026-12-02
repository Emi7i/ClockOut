# Home scene (`features/clock/screens/home_screen.dart`, `widgets/scene/`)

One `progress` value (0 = Day, 1 = Night) drives every layer from the keyframe
tracks in `scene_timeline.dart`. It plays at a fixed speed
(`AppConstants.sceneDuration`) after a swipe (`SceneSwipe`); dragging never
scrubs it. `HomeScreen` owns one `AnimationController` per concern: scene,
Start Shift intro (once), clock-out lap and the always-running decorative ring.

Art is transparent PNGs in `assets/home/`, one per independently animating
layer; orbit lines are vector paths drawn in code. Tune timing and look in
`AppConstants` and orbit shapes in `OrbitCurves`; see `docs/figma-map.md`.

Tests: the repeating ring ticker means `pumpAndSettle` never settles on
`HomeScreen`; pump by duration instead.

## UFO

After Start Shift it flies in and then rides a ring above Earth. Its position
is **computed from the persisted clock-in time** over 8h (`shiftOrbitFraction`,
`ufo_pose.dart`), never from an in-memory animation, so it survives app
restarts. It stays at the end until the user clocks out, then the clock-out
sequence plays.

## Caption

"Feeding cats ..." curved above the dashed ring (`ShiftCaption`,
`curved_text.dart`: every glyph is placed along the ring's ellipse once, only
the dots are repainted). Dots loop none → . → .. → ... It fades in only once
the UFO has landed (`ShiftTimeline.captionFade`), hides during the clock-out
lap and follows the Day/Night fade.

The caption **changes every full hour of the shift** and is *calculated*, never
stored: `CaptionPool.captionAt(clockedInAt, now)` deals the 10 captions in an
order seeded by the clock-in time (all ten before any repeat, so none repeats
inside an 8h shift; same text after a restart). `HomeScreen` re-reads it on
every bloc tick. Not carried across shifts.

## System bars

The scene fills the whole screen and has **no safe area** of its own (only the
top bar sits inside one). The status and navigation bars are transparent with
light icons (`HomeScreen._systemBars`), and `main()` turns on edge-to-edge so
that also holds on Android 14 and older. Calendar and Settings keep a
`SafeArea`.

## Top bar (`common_widgets/glass_top_bar.dart`, `GlassTopBar`)

Four pieces of smoked glass: Settings, the clock (in the user's 12/24h
format), the **Alarm button** and the Calendar.

- **Everything blue in Figma is the user's accent colour**
  (`Theme.of(context).colorScheme.primary`): icons, their glow, the clock
  digits, the light under each button, the glow around the glass
  (`GlassLook.lit`). Nothing is hard-coded cyan; neutral glass colours are
  `AppColors.glass*` / `graphite*`.
- Art is SVG (`assets/icons/glass_*.svg`, stroke recoloured at run time; the
  Alarm speaker and its waves are two files). The glass itself is painted in
  code (`GlassSurface`) so it can take any accent. Laid out as the Figma frame
  and scaled by the screen's width; height is `AppDimensions.topBarHeight`.
- **The Alarm button is the alarm toggle**: lit = on, graphite with a grey
  speaker = off. Tapping sends `AlarmToggled` (`LiveClockTopBar` reads
  `alarmEnabled` from `ClockBloc`, with or without a shift). With no shift the
  setting lives in the idle state and the next Start Shift uses it; ending a
  shift and coming back to the app (`ClockStarted` on resume) keep it.
  Switching it while an alarm rings silences that ring and the sign goes back
  to "End shift". Same setting as the Settings switch (see `docs/settings.md`).

## Running-shift screen (`ShiftPanel`)

Everything around the landed UFO, picked by `shiftPanelMode(ClockActive)`. It
appears only once the UFO has landed (`ShiftTimeline.panelFade`) and fades with
the Day scene and when the shift ends. It is dumb: it reports taps and
`HomeScreen` decides what they do.

- **running** (time left): "Change start time" (time picker; a future time
  means yesterday: `pickedStartTime`, then `ClockInTimeEdited`), "Shift started
  at ...", the time remaining (`DurationFormatter.remaining`, rounded up to the
  minute) and "End shift early" (asks first, then `ClockOutRequested`). The
  longest countdown is shrunk to fit the width.
- **over** (8h done, nothing ringing): the glass "End shift" sign and "Next
  alarm in ...", with the same "Change start time" button above the sign (it
  fades away while an alarm rings and back when stopped; the bloc clears its
  ringing flag and old next alarm when the start is edited, since that stops
  every alarm). The countdown is `ClockActive.nextAlarmIn` or, when the bloc
  does not know it yet (after a restart), `nextAlarmAfter(...)` from the clock.
  Tapping the sign clocks out (guarded against a double tap) and the existing
  clock-out sequence brings the UFO home.
- **ringing**: the same sign says "Stop alarm" (`AlarmStopRequested`); once
  stopped it becomes "End shift" and the countdown fades in.

A ringing alarm sends the scene back to Day, and `AppShell` brings the Clock
tab to the front (closes the calendar and Settings).

### Placement on different phones

Each screen must look the same on every phone. Positions are design-pixel
coordinates as they look on the **reference phone** (Samsung Galaxy A55,
`SceneLayout.referencePhoneWidth/Height`), constants at the top of
`_RunningScreen` and `_SignScreen`.

- Each screen is ONE BLOCK: its top edge sits at the same **share of the
  screen's height** as on the reference phone
  (`SceneLayout.followingHeight(designTop:)`, placed with
  `bottomAnchored: true`); its things keep their places relative to each other,
  scaled only by the width.
- It **never rises above the top bar**: `SceneLayout.keepBelow(floor,
  designTop:)`, the floor being status bar + `AppDimensions.topBarHeight`
  (scaled) + `ShiftPanel.topBarGap`. A test checks the height against the real
  bar.
- No offset formulas: to move something, change its coordinate. Earth, Night
  text and caption stay anchored to the bottom, the Start Shift card to the
  top; the caption is tied to the ring.
- If a screen looks off on another phone, tune `referencePhoneHeight` or the
  coordinates.

## Swipe hints (`SwipeHints`, `SlidingArrows`)

Three chevrons above the Earth whose brightness slides in a loop, with a word
under them. Decoration is `IgnorePointer` and hidden from screen readers, but
the arrows and word are ONE tap area (`SlidingArrows.onTap`, a button "Show
statistics" / "Show shift" for screen readers). A tap does exactly what swiping
that way does, because both call `playScene` (`scene_swipe.dart`, the one place
that moves the scene: constant speed, turns around from where it is; a ringing
alarm uses it too). A hint can be tapped only while mostly visible
(`SwipeHints.tappableAbove`).

- **Day:** arrows up, "statistics"; shown only while the UFO is PARKED (idle
  screen, and landed on the running-shift screens). Hidden from Start Shift
  until the UFO has landed, and from End shift (lap, then UFO flying home)
  until the Start Shift card is back (`ShiftTimeline.dayHintFade` plus a lap
  flag); also goes with the Day scene.
- **Night:** the same arrow turned over, "shift"; Day's animation turned a half
  turn so the light travels DOWN where on Day it travels UP. Shown with the
  Night bodies, also with no shift.
- One art file, `assets/icons/sliding_arrow.svg`. Both sets use
  `SlidingArrows.liftUp` and are anchored to the bottom like the Earth, so they
  keep their distance from it on every phone. On a very short 16:9 phone there
  is no room between the Start Shift card or End shift countdown and the Earth.

## Night

Three bodies on vector orbits (`orbit_paths.dart`): Vacation (comet), Remote
(comet) and Bonus (moon). Solid line behind a body, dashed ahead. Tapping a
body selects it: selection ring and its text (`NightReadout`), one block per
body, cross-fading on selection, number in the cat colour. Wording lives in
`night_readout_text.dart`:

- "Vacation days: 14/22" and "Remote: 1/1 left this week" (left/total of the
  user's allowances).
- "Bonus earned: 2 hours 3 minutes": the **time-bank balance** (minus sign when
  overdrawn), not `totalBonusEarned`.

Track math is pure Dart in `domain/tracks/`: vacation progress = share used;
remote 0 = available / 1 = used (week Sunday–Saturday); bonus = (bank mod 8h)
/ 8h, an exact multiple stays full, ≤0 is empty.

**Data:** every Night number is real. `NightStatsCubit` (injectable `now`)
calculates bank, vacation left and remote left from the logs, the starting
balance and both allowances. It refreshes on open, when the scene moves to
Night, after every clock-out, when the app resumes (`WidgetsBindingObserver` in
`HomeScreen`) and at the next midnight (a timer), so year and week roll over.
`NightTrackValues.fromStats` turns its state into the bodies.

## Previewing the shift-over state

Use "Change start time" ≥ 8h ago.
