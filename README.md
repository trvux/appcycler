# AppCycler

Switch between Mac apps with one key press. No Cmd+Tab switcher to hold open, just a small Liquid Glass bar that shows where you are.

Press `⌃⌥⌘→` to jump to the next app, `⌃⌥⌘←` to go back (both shortcuts can be changed). Apps are ordered by most recently used, like Cmd+Tab. Keep the modifiers held and press the arrow again to go deeper; hold the arrow to keep moving.

## Features

- one-press app switching, most recently used first
- a compact Liquid Glass bar above the Dock, with a sliding highlight on the selected app
- hold the arrow key to keep cycling
- optional filter: only list apps that have a window on screen, so menu bar and background apps stay out of the way
- no Accessibility permission needed

## Requirements

- macOS 26 (Tahoe) or later, because the bar uses Liquid Glass
- Xcode 26 or later to build from source

## Build

```sh
./scripts/build-app.sh
open build/AppCycler.app
```

The app lives in the menu bar (the stacked-squares icon). The build is ad-hoc signed, so macOS may ask you to confirm it the first time: right-click the app and choose Open.

Prebuilt downloads are not published yet. See the open issues for what is planned.

## Settings

Click the menu bar icon and choose **Settings…** (⌘,).

- **Only show apps with windows on screen** (on by default): hides apps that are running without a visible window
- **Glass, Darkness, Icon size**: choose clear or frosted glass, add a dark tint behind the bar for bright backgrounds, and resize the icons (28 to 64 pt). Changes show right away as a short preview of the bar
- **Next app / Previous app**: click a shortcut and press the new keys (at least one modifier required). Esc cancels, Reset to defaults restores `⌃⌥⌘→` and `⌃⌥⌘←`
- **Launch at login**: starts AppCycler when you log in. Move the app to `/Applications` first so the login item keeps pointing at it

## Contributing

Pick an open issue, or open one first for anything bigger than a small fix. One issue, one short-lived branch (`fix/N-short-name` or `feat/N-short-name`), one small pull request that says `Closes #N`. `main` should always build.

## License

MIT, see [LICENSE](LICENSE).
