# AppCycler behavior spec

This is the contract every implementation (Swift on macOS, Rust on Windows) follows. Behavior here is
normative. Lines tagged **[macOS]** describe how the Swift version achieves it and may be done
differently elsewhere, as long as the visible behavior stays the same.

Reference implementation: `Sources/AppCycler/`. If the code and this file disagree, open an issue.

## 1. What the app is

A background app (menu bar / tray icon, no Dock or taskbar presence) that switches between running
applications with one global shortcut and shows a small bar with the app icons.

## 2. Terms

- **App**: a running program that can own windows, identified by its process id.
- **MRU list**: apps ordered by most recent use, most recent first.
- **Candidates**: the apps a session can cycle through (section 4).
- **Session**: from the first shortcut press until the modifiers are released.
- **Selection**: the app at the current index of the session list.

## 3. MRU list

- At launch it is seeded from the on-screen windows ordered front to back (normal windows only,
  see "Normal window" below), one entry per app. Then the frontmost app is moved to the front.
- Outside a session, whenever any app becomes active (by any means), it moves to the front.
- During a session activations do not touch the list. At session end the final selection moves to
  the front.

## 4. Candidates

Computed once, at the first press of a session.

**Filter on (default).** Only apps that own at least one *normal window* on screen:

- Normal window: ordinary window layer (not menu bar, Dock, overlays), not fully transparent,
  at least 50 x 50 points, currently on screen. Minimized windows and apps with no window do not count.
- Order: MRU order first, then any remaining visible apps by ascending process id, then the frontmost app
  if it is still missing.

**Filter off.** Every regular app (not a background, menu-bar-only or agent app), skipping apps that
are terminating. Order: MRU first, then the rest in system order.

If there are 1 or fewer candidates, the press does nothing.

## 5. Session

1. First press: freeze the candidate list, move the current frontmost app to index 0, set index 0,
   remember the modifiers of the shortcut that was pressed (the **session modifiers**).
2. Every press (including the first): index = (index + step) mod count, with step +1 for Next and
   -1 for Previous (wraps both ways). The selected app is activated **immediately**, not on release.
3. The session ends as soon as any session modifier is no longer held. Held state is polled every
   30 ms. On end: the selection moves to the front of the MRU list, the bar fades out (80 ms),
   cached icons of quit apps are dropped.
4. The list is frozen: apps that start, quit or change windows mid-session do not change it.

### Key repeat

While the shortcut key is held: after 220 ms, step again every 60 ms, as long as the key is still
down and the session is active. Releasing the key stops repeating. **[macOS]** the global hotkey API
does not repeat, so repeat is done with timers and a key-state query.

### Activation

- At most one activation request is in flight. While one is pending, only the newest requested
  target is remembered and sent when the pending one completes (newest wins).
- A request completes when the target app becomes active, or after 100 ms, whichever comes first,
  because some activations never report (app already in front, app refuses).
- Activation brings the app forward and gives it focus. **[macOS]** an app with a bundle is opened
  with "activate" set, otherwise it is activated directly.

## 6. Shortcuts

- A shortcut is one key plus at least one modifier from Control, Option, Shift, Command (Windows:
  Ctrl, Alt, Shift, Win).
- There are two pairs, one per bar orientation (see section 7), each stored separately and
  user-configurable. The pair for the current position is the active one; changing the position
  switches pairs and keeps the other pair as the user left it.
  - Horizontal bar (top, bottom, center): Next = Ctrl+Opt+Cmd+Right, Previous = Ctrl+Opt+Cmd+Left.
  - Vertical bar (left, right): Next = Ctrl+Opt+Cmd+Down, Previous = Ctrl+Opt+Cmd+Up.
- Next and Previous must differ. If registering a new shortcut fails (already taken), the old pair
  stays active and the user gets an error message.
- While the user is recording a shortcut in Settings, the global shortcuts are suspended so the key
  press reaches the recorder. Esc cancels recording. "Reset to defaults" restores the defaults.
- No special permission (accessibility, input monitoring) may be required to use the shortcuts.

## 7. The bar

### Placement

The user picks a position (default **bottom**). The bar sits inside the usable area of the display
the mouse pointer is on (main display if none): the area without the menu bar and the Dock or
taskbar. Edge positions keep a 10 point gap to the edge of that area.

| Position | Where | Layout |
|---|---|---|
| bottom | bottom edge, centered horizontally | row |
| top | top edge, centered horizontally | row |
| left | left edge, centered vertically | column |
| right | right edge, centered vertically | column |
| center | middle of the area | row |

With a Dock on the left, for example, "bottom" is centered to the right of the Dock, not on the
full display.

- Appears on every Space/desktop and over full-screen apps, never takes focus, ignores mouse input,
  and is not part of any window-cycling order.

### Content and layout

- A row (or, for left and right, a column) of app icons in candidate list order, the selected one
  highlighted by a glass "lens" that slides to it, and the selected app's name (11 pt medium, one
  line) under the row or column.
- Metrics (points): icon = 38 default (user range 28 to 64); cell = icon + 8; gap = 4; padding = 10;
  label height = 14; bar height = 2 x padding + cell + 2 + label; bar width = max(row width,
  3 cells + 2 gaps) + 2 x padding; bar corner radius 20; lens corner radius 13.
- Column (left, right): same cell, gap and padding; the icons are stacked, width = cell + 2 x
  padding (same padding on every side), height = 2 x padding + column length + 2 + label height.
  A name that does not fit is scaled down (to 70%) and then cut with an ellipsis.
- The selected icon is scaled to 1.06. Lens and scale move with a spring (response 0.2 s,
  damping 0.85).
- Capacity: for a row, n = floor((screen width - 60 - 2 x padding + gap) / (cell + gap)); for a
  column, n = floor((usable height - 60 - 2 x padding - 2 - label height + gap) / (cell + gap));
  at least 1. If there
  are more apps than n, show a window of n apps centered on the selection, clamped to the list ends.
  When the window start or size changes the row is rebuilt; otherwise only the selection moves
  (no flicker).

### Look

- Material is a translucent glass: **clear** (default) or **regular/frosted**, plus an optional dark
  tint behind it (0 to 0.6) for bright backgrounds. **[macOS]** Liquid Glass. Other platforms use
  the closest native blur/acrylic; exact pixels are not part of the contract.

## 8. Settings

Opened from the menu bar / tray icon (Cmd/Ctrl+comma). Defaults in brackets.

| Setting | Values |
|---|---|
| Only show apps with windows on screen | on / off [on] |
| Bar position | bottom / top / left / right / center [bottom] |
| Glass style | clear / regular [clear] |
| Darkness | 0 to 0.6 [0] |
| Icon size | 28 to 64 pt [38] |
| Next / Previous shortcut | section 6, one pair per bar orientation |
| Launch at login | on / off [off] |

Appearance changes show right away: the bar appears for 1.5 s with the first 6 candidates and the
second one selected (or the only one). Settings persist between launches.

## 9. Performance targets (informative)

Measured on macOS, not a hard contract, but regressions should be noticed:

- Press to activation request: about 2.5 ms median with 2 apps; under 45 ms with 7 apps.
- Idle CPU about 0 and a few MB of memory on top of the process baseline.
- Cost that can be paid at launch (first window query, icons of the top 8 apps, first bar render)
  must be paid at launch, not on the first press.

## 10. Out of scope

Window switching inside an app, window previews, app groups, pinning, quit/hide actions from the
switcher, and voice commands were considered and rejected. See `docs/decisions/` once it exists.
