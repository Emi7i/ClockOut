<div align="center">

<img src="assets/branding/icon.png" alt="ClockOut app icon" width="128" />
<h1> ClockOut </h1>

<p><strong>A shift timer to keep track of work and bonus hours.</strong></p>

[![Analyze and test](https://github.com/Emi7i/ClockOut/actions/workflows/analyze-and-test.yml/badge.svg)](https://github.com/Emi7i/ClockOut/actions/workflows/analyze-and-test.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.3+-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)](#getting-started)
</div>
ClockOut tracks an 8-hour shift. 
Made specifically for my boyfriend whose job doesn't let them see their current time balance or bonus hours they acquired.
<hr/>
Check out the app and enjoy pretty animations along with reliable alarms.

<div align="center">
<br/>
<img src="docs/media/cat_icons_included.png" alt="cat icons included" />
</div>

> [!NOTE]
> This project was built using AI (Claude Code). The architecture, database, style and business rules 
were designed by a human. All icons and art are made by me using Figma. All code was reviewed and tested by a human.

## Track your hours with style
For people who want a fun styled app and don't want to rely on company systems.

<video src="https://github.com/user-attachments/assets/04981a32-4e7a-4c41-82a7-896b8ac40e26" width="300" height="600" controls muted loop>
  <a href="https://github.com/user-attachments/assets/04981a32-4e7a-4c41-82a7-896b8ac40e26">Watch the demo (video.mp4)</a>
</video>

<br>
<p>
  <img src="docs/media/home_screen.jpg" alt="Home screen" width="200" />
  <img src="docs/media/home_shift_started.jpg" alt="Shift started screen" width="200" />
  <img src="docs/media/night_screen.jpg" alt="Night screen" width="200" />
  <img src="docs/media/calendar_dark.jpg" alt="Calendar, dark theme" width="200" />

</p>

> [!NOTE]
> More screenshots at [docs/media](docs/media)

## What it does

- **Clock in/out** with a live countdown, an animated Day/Night home scene and an editable start time.
- **Alerts that actually work:** Specifically designed for Samsung phones and other phones where setting up a notification that persists is a grueling task. Most of my time went on this!
- **Calendar of logs with cats:** One cat per kind of day all drawn by me, a daily agenda, and a popup to add, edit or delete any day. A month/year picker and a range delete are built in.
- **Time bank:** The database uses an initial balance, but the result is a sum of all the changes. This means easier maintenance and a log of every change!
- **Vacation and remote days** with yearly and weekly allowances.
- **Settings:** accent colour, 12/24-hour clock, Light/Dark theme, alarm delay and sound, work rules.
<hr>

### Rules

| Rule | How it works |
|---|---|
| Shift | 8 hours. Clocking out *after* the end rounds **down** to 30-minute steps, so 15 minutes over adds nothing. |
| Leaving early | The exact deficit is taken from the bank. |
| One log per day | Starting a shift on a day that already has a log asks before replacing it. |
| Time bank | Starting balance + the bonus of every log. Deleting a log gives its time back. |

|Cat icon |Night cat icon| Day types | Descripton| Bank hours change |
|:-:|:-:|--|--|--|
|![worker_cat.svg](assets/cats/worker_cat.svg)|![worker_cat_dark.svg](assets/cats/worker_cat_dark.svg)| Normal | A shift of exactly 8 hours| No change |
|![remote_work_cat.svg](assets/cats/remote_work_cat.svg)|![remote_work_cat_dark.svg](assets/cats/remote_work_cat_dark.svg)| Remote | Added trough the calendar, 8 hours| No change|
|![bonus_time_cat.svg](assets/cats/bonus_time_cat.svg)|![bonus_time_cat_dark.svg](assets/cats/bonus_time_cat_dark.svg)| Bonus | When user stays at least 30 more minutes| Adds balance in steps of 30mins|
|![early_leave_cat.svg](assets/cats/early_leave_cat.svg)|![early_leave_cat_dark.svg](assets/cats/early_leave_cat_dark.svg)| Leave early | When user leaves before the 8 hours mark| Subtracts that amount from bank|
|![vacation_cat.svg](assets/cats/vacation_cat.svg)|![vacation_cat_dark.svg](assets/cats/vacation_cat_dark.svg)| Vacation | A free day | If the user selects "use time from bank", subtracts 8 hours from the balance|

The full version, with the reasons, is in [`docs/business-rules.md`](docs/business-rules.md).

## Future development

> [!IMPORTANT]
> This is probably going to be my final version and release of this app. Feel free to clone the repo or request small changes, but I don't plan to work on this anymore.

## Getting started

```bash
flutter pub get
flutter run            # an Android device or emulator
```

Needs Flutter (stable) and an Android device or emulator.

## Tests

```bash
flutter analyze        # must stay clean
flutter test           # unit, widget, integration and architecture tests
```

CI runs the same two commands on every pull request
([`analyze-and-test.yml`](.github/workflows/analyze-and-test.yml)).

## Under the hood

- **Flutter** with `flutter_bloc` for state and `sqflite` for storage.
- **Clean architecture:** `core` → `domain` → `data`, with `features/` on top.
  The layer rules are enforced by tests in `test/architecture/`.
- **Alarms** use the `alarm` package plus local notifications, scheduled ahead
  so they still ring when the app is dead.
- **Art:** cats and icons are SVG, the home scene is layered transparent PNGs.

More in [`CLAUDE.md`](CLAUDE.md) and [`docs/`](docs/):
[business rules](docs/business-rules.md) ·
[calendar](docs/calendar.md) ·
[home scene](docs/home-scene.md) ·
[settings](docs/settings.md) ·
[Figma map](docs/figma-map.md)

## Releasing

Merging a pull request titled `Release vX.Y.Z` into `main` builds the signed
app and publishes a GitHub Release with the PR description as notes
([`release.yml`](.github/workflows/release.yml)).

## License

- **Code:** [PolyForm Noncommercial 1.0.0](LICENSE). You can read, run and modify it for
  noncommercial use. Selling it or using it commercially requires my permission.
- **Artwork** (cats, icons, branding, home scene): [CC BY-NC 4.0](assets/LICENSE), with credit and
  noncommercial use only.
- Fonts and audio under `assets/` are not covered by the artwork license.
