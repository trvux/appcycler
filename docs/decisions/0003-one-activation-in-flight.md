# 0003. One activation in flight, newest wins, no key queue

Status: accepted

## Context
During a fast burst of key presses, overlapping activation requests made the system focus apps out
of order for a moment, and stray apps stayed activated (issue #20).

## Decision
Send one activation at a time. While one is pending, remember only the newest target and send it
when the pending one finishes. A pending request times out after 100 ms.

## Why
- The final focused app matched the target in every measured run.
- Stray activations only appeared in 30 ms bursts, and this rule removed them.

## Ruled out
- **A key queue** that replays every press: it adds delay and does not fix out-of-order focus.
- Note: some switchers coalesce repaints and focus on release. That is a different technique and
  was not adopted, because AppCycler activates on each press.
