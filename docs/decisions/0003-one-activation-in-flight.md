# 0003. One activation in flight, newest wins, no key queue

Status: accepted

## Context
With 7 apps open, a burst of 8 key presses 30 ms apart produced 10 activations instead of 8, and
two apps were focused out of order for a moment (issue #20).

## Decision
Send one activation at a time. While one is pending, remember only the newest target and send it
when the pending one finishes. A pending request times out after 100 ms, because macOS does not
always post an activation notification (app already in front, app refuses).

## Why
- Measured in #21: at 30 ms the burst went from 10 activations (2 out of order) to 8, in target
  order. At 60 ms and 150 ms it was already correct and stayed correct.
- The final focused app matched the target in every run, before and after the change.
- Each press still activates immediately when nothing is pending, so there is no added delay.

## Limits of the evidence
One run per gap, so this shows the stray activations went away at 30 ms, not how often they
happened before. 30 ms is faster than the real key repeat (60 ms).

## Ruled out
- **A key queue** that replays every press: not needed, since the final app already matched the
  target in every run and only the intermediate focus order was wrong.
