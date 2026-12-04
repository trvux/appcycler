# 0004. Keep the spring animation

Status: accepted

## Context
Drawing the bar is about 85% of CPU per session, and about half of that is the spring animation
of the lens. Skipping it while a key is held halves the CPU but makes the lens jump.

## Decision
Keep the spring animation.

## Why
- Smooth movement is part of the product feel. The saving is small (about 25 seconds of CPU a day).
- Cheaper animations (faster spring, short ease) saved only 3 to 6% CPU.
- Removing the icon scale or the hide fade changed CPU by nothing measurable.

## Ruled out / open
- Moving the lens to Core Animation was not tried. Revisit only if CPU while holding the key
  becomes a real complaint.
