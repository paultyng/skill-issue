# stop-runaway-loops

A loop that repeats without progress burns tokens and time. Stop it at the second identical failure, not the fifth.

## Stop when

- The same command fails twice with no change in approach between the attempts.
- The same tool call repeats with near-identical arguments and the result does not move toward the goal.

Frequently missed: a third identical attempt. It MUST NOT happen. Retrying unchanged is hoping, not debugging.

## Then

1. State what was tried and what each attempt returned.
2. State the next hypothesis (`probe-not-assume`).
3. Change the approach, or ask the user (`escalation`).

## Exempt

- Status polling where the status is expected to change: `gh run watch`, a Monitor until-loop, a deploy check.
- A skill's own retry cap wins over this rule (e.g. `implement-plan`, `ci-debug-loop`).

## Long sessions

When the session re-reads files it already read, or forgets decisions already made:

- Write a short brief: the goal, key file paths, decisions made.
- Suggest `/compact`, or a fresh session started from the brief. Do not reprocess the whole history.

## See also

- `escalation`: when to stop and ask.
- `probe-not-assume`: each retry needs a new hypothesis.
