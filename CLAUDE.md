# ClockOut

Flutter app (Android-first) for clocking in/out of an 8-hour shift, with
repeating end-of-shift alerts, a log history, and a calendar view of logs.

## Commands

```
flutter pub get
flutter analyze          # must stay clean
flutter test             # unit, widget, integration and architecture tests
flutter run -d <device>  # `flutter devices` lists them
```

Widget tests load real fonts (Roboto from the Flutter SDK cache, Iceland from
`assets/fonts`). Without that, flutter_test's wide placeholder font causes
false RenderFlex overflow errors.

## Architecture

Clean architecture under `lib/`, state via `flutter_bloc`, storage via
`sqflite`. Layer rules are **enforced by `test/architecture/`** — run the
tests after moving imports around.

| Layer | Path | May import |
|---|---|---|
| Core | `core/` (constants, utils, services) | nothing app-specific |
| Domain | `domain/` (entities, repositories, use cases) | core |
| Data | `data/` (DB, DTOs, mappers, repo impls) | domain, core |
| Common widgets | `common_widgets/` | core only — **not** domain, data or features |
| Features | `features/<name>/{bloc,screens,widgets}` | domain, core, common_widgets |

- Features must not import data, other features' blocs, or repositories from
  `screens/` / `widgets/` (blocs may use repositories).
- `lib/app_shell.dart` owns navigation: tab 0 Clock, tab 1 Logs, Settings as an
  overlay, Calendar as a pushed route (calendar icon in `AppTopBar`).
- DI happens in `lib/main.dart`; `GetLogsUseCase` and `LogRepository` are
  provided through `RepositoryProvider`.
- UI uses `package:material_ui/material_ui.dart`, not `material.dart`.
- Tokens live in `core/constants` (`AppColors`, `AppTextStyles`,
  `AppDimensions`). Add new colors/styles there rather than inline.
- **Cat colours** are the colours in the cat SVGs, one per kind of day:
  `AppColors.bonusGreen`, `vacationPink`, `remotePurple`, `workerBlue`,
  `lateRed`. Reuse them for anything that marks that kind of day (agenda,
  bank ring, Night stats) instead of adding a new shade.
- The live accent color is the user's pick:
  `Theme.of(context).colorScheme.primary` (never hard-code the default).

## Docs: read before changing an area

Business rules and behaviour live in `docs/`, not in code comments.

| Working on | Read |
|---|---|
| Logs, bonus time, time bank, counters, clock lifecycle, alerts, DB schema | `docs/business-rules.md` |
| Calendar, agenda, add/edit popup | `docs/calendar.md` |
| Home scene, UFO, Night, top bar, swipe hints, running-shift screen | `docs/home-scene.md` |
| Settings screen and each setting | `docs/settings.md` |
| Figma frames and where to tune visual values | `docs/figma-map.md` |

When you change a rule or behaviour, update the doc in the same change.

## Comments

Default is **no comment**: names say what something is. Write a comment only
for what the code can't say.

- **Why** it is this way (a trap, workaround, non-obvious constraint).
- **Where** it is used or who must call it (entry points, init order).
- A **contract** the signature hides (units, what null means, side effects).

Rules:
- One line, two at most. Longer means it is a business rule: put it in `docs/`.
- Don't explain business rules in code; say what the function returns.
- No Figma numbers (px, sizes, durations). The constant is the source of truth.
  A Figma node id or frame name is fine, once per file at the class level.
- No banners (`// ── X ──`, boxed headers), no comments on obvious fields, enum
  values or private helpers, no history ("was 16 now 18", "unused now") — git
  has that, and dead code is deleted.
- `TODO(name):` for open work.

```dart
// Bad: restates the name and the rule.
/// Makes the bank equal [wantedBalance]. Returns how much the bank changed
/// (positive = added, negative = taken off, zero = already right).
// Good
/// Returns how much the bank changed.

// Good: where and why.
/// Must be initialized in main() and background entry points.
static late ActiveSessionRepository Function() build;
```

## Design

The Calendar and Settings screens follow the Figma redesign; the Clock tab is
the animated Day/Night home scene; Logs still uses the old layout until it is
redone. Cats and icons are SVG (`flutter_svg`). Everything the user's accent
colour drives is `Theme.of(context).colorScheme.primary`. Frames and tuning
points: `docs/figma-map.md`.

## TODO / known gaps

- **Logs** screen: bring to the new Figma style; add the new nav bar
  (`AppNavBar` is used by Logs only).
- **Unused:** `AlarmToggle` in `common_widgets` and `AlarmRingingScreen` can
  go.
- More in `docs/business-rules.md` and `docs/calendar.md`.
