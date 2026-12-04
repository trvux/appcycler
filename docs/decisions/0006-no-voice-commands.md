# 0006. No voice commands

Status: accepted (2026-12-04)

## Context
Idea: hold a shortcut, say "quit everything except X", and the app quits the other windowed apps
(issue #22, spike).

## Decision
Dropped.

## Why
- A spike with an off-the-shelf local speech model got only 4 of 11 short commands fully right.
  Real errors: "quit" heard as "with", app names heard as other words ("Rex" as "rest").
- Rules or a language model cannot fix text that is already wrong at the transcription step.
- macOS Voice Control and assistants already offer basic open and quit by voice, so the advantage
  would be small.
- It depends on macOS-only pieces, which conflicts with the Windows plan (0001).

## Ruled out
- Calling a shell from transcribed text: never. If voice ever returns, parse to a fixed schema
  and call platform APIs directly.
