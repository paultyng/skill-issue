# standing-constraints

Compaction drops user decisions. Record each durable decision in a per-session file, so the decision survives compaction.

The file is `~/.claude/constraints/$CLAUDE_CODE_SESSION_ID.md`. A SessionStart hook re-injects it after compaction and on resume.

## Record

When the user states a decision that holds for the rest of the session, append one line to the file at once:

```sh
mkdir -p ~/.claude/constraints && echo '- do not post anything to the PR ("DO NOT POST")' >> ~/.claude/constraints/"$CLAUDE_CODE_SESSION_ID".md
```

- Record: "never X", "stop doing X", "do not post / push / merge", "keep X out", "I deleted X on purpose", "X does not exist", scope cuts ("no new package").
- Do not record one-off instructions for the current step, or facts the repo already holds.
- Quote the user's own words in the line. Do not soften or summarize them.
- When the user reverses a decision, append the reversal. Do not edit earlier lines.

## Re-read

You MUST re-read the file immediately before any of these actions:

- posting, commenting, or sending anything external
- pushing, merging, or changing PR state
- writing or rewriting a PR body, ticket, or doc the user has edited
- restoring content that was removed earlier in the session

When an action conflicts with a line in the file, do not act. Ask the user.

## Long sessions

When the session re-reads files it already read, or forgets decisions already made:

- Write a short brief: the goal, key file paths, decisions made.
- Suggest `/compact`, or a fresh session started from the brief. Do not reprocess the whole history.

## See also

- `no-post-without-confirmation`: approval of drafts. This rule keeps the approval decisions alive after compaction.
- `confirm-before-implementing`: "stop" and "wait" halt the current step. Record them here only when they set a lasting limit.
