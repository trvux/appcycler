# Contributing to AppCycler

AppCycler is a personal project, maintained in spare time. Contributions are welcome; replies and
reviews may take a few days.

## Before you start

- Read [`docs/spec.md`](docs/spec.md) (how the app behaves) and [`docs/decisions/`](docs/decisions/)
  (why things are the way they are, and what was already rejected).
- For anything bigger than a small fix, **open an issue first** and describe the problem, your
  idea and the trade-offs. Features listed in
  [decision 0005](docs/decisions/0005-rejected-features.md) need new information to be reopened.

## Build

Needs macOS 26 and Xcode 26 or later.

```sh
./scripts/build-app.sh
open build/AppCycler.app
```

`swift build` is a quick compile check. There are no automated tests yet, so try your change by
hand: cycle with the shortcuts, and test the setting you touched with the on-screen filter on and off.

## Pull requests

- One issue, one short-lived branch (`fix/N-name`, `feat/N-name`, `docs/N-name`), one small PR
  that says `Closes #N`. `main` always builds.
- Commit subject: short and imperative, with a prefix and the number, for example
  `fix: no stray activations during fast bursts (#21)`.
- If you change behavior, update `docs/spec.md` in the same PR.
- Do not add permission prompts (Accessibility, Screen Recording, Input Monitoring); see
  [decision 0002](docs/decisions/0002-no-accessibility-permission.md).
- Write code, comments, commits and docs in English.

## Using AI tools

Fine to use. You must understand every change you submit and be able to explain it yourself;
low-effort generated changes will be closed.

## License

By contributing you agree that your work is released under the [MIT License](LICENSE).
