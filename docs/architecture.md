# Architecture overview

A map of the code, and which parts are platform-specific. Read [`spec.md`](spec.md) first for what
the app does; this file is about where it lives. Current implementation: Swift, macOS 26,
about 800 lines in `Sources/AppCycler/`.

## Flow of one key press

```
global shortcut  ->  Hotkeys  ->  Cycler  ->  activate app  (OS)
                                     |
                                     +-->  Bar (shows icons, moves selection)
```

1. The OS delivers a global shortcut press to `Hotkeys`.
2. `Hotkeys` asks `Cycler` to step (`+1` next, `-1` previous) and starts the key-repeat timer.
3. `Cycler` builds the candidate list on the first press, picks the next app, and asks the OS
   to activate it (one request in flight, newest wins).
4. `Cycler` tells `Bar` what to show. A 30 ms poll ends the session when the modifiers are released.

## Modules

| File | Role | Platform-specific? |
|---|---|---|
| `main.swift` | Starts the app as a menu bar app, wires everything, warms up | yes (entry point) |
| `Cycler.swift` | The session: MRU list, candidates, stepping, activation queue, bar updates | logic is portable, calls to list/activate apps are not |
| `Hotkeys.swift` | Registers global shortcuts, repeat timer | yes |
| `Shortcut.swift` | Shortcut value type (key, modifiers, label) and its persistence format | key codes and modifier flags are platform-specific |
| `ShortcutRecorder.swift` | Settings control that records a new shortcut | yes (UI) |
| `BarView.swift` | The bar: layout metrics, glass look, lens animation, panel placement | yes (UI), layout numbers are in the spec |
| `Screens.swift` | Finds the display under the mouse | yes |
| `Settings.swift` | Stored settings, plus the on-screen window query | storage and window query are platform-specific |
| `SettingsView.swift` | The Settings window | yes (UI) |
| `MenuController.swift` | Menu bar icon with Settings and Quit | yes (tray) |
| `LoginItem.swift` | Launch at login | yes |

## What is shared across platforms

Not code, but behavior, written in [`spec.md`](spec.md):

- MRU ordering and how it is seeded
- the candidate filter and its order
- session rules, key repeat timing, activation rules
- bar layout numbers and settings with their defaults

A new platform implements these against its own system API. The Swift code is the reference when
the spec is unclear.

## What each platform must provide

| Need | macOS today |
|---|---|
| Register global shortcuts | Carbon hotkeys (no extra permission) |
| List apps and their windows | on-screen window list, running applications |
| Know when an app becomes active | workspace activation notification |
| Activate an app | open or activate the running application |
| Check which modifiers are held | modifier state, polled every 30 ms |
| Draw an overlay that takes no focus | borderless non-activating panel |
| Menu bar or tray icon | status item |
| Store settings | user defaults |
| Launch at login | login items service |

## Where decisions are recorded

See [`decisions/`](decisions/) for why the code looks like this, for example no Accessibility
permission (0002) and one activation in flight (0003).
