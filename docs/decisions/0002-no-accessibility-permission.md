# 0002. Global shortcuts without Accessibility permission

Status: accepted

## Context
Switching apps needs a global shortcut. macOS offers a Carbon hotkey API that needs no permission,
and event taps that need Accessibility or Input Monitoring.

## Decision
Use the Carbon hotkey API. The app must work without asking for Accessibility or Input Monitoring.

## Why
- No permission prompt means a smoother first run and more user trust.
- Other apps in this space ask for broad permissions; not asking is a selling point.

## Consequences
- Carbon does not repeat a held key, so repeat is done with timers (see spec, "Key repeat").
- Features that need to read other apps' windows or intercept keys are out of reach (see 0005).
