# escalation

Stop and ask a human before proceeding if:

- Requirements are ambiguous or conflict between rules, support files, Notion, or the prompt.
- You are about to make an architectural decision not explicitly covered by supporting docs, Notion, the prompt, or an existing cursor rule (e.g. new package, new dependency, new table, new proto message).
- You are unsure which of multiple valid approaches to take.
- A test expectation seems wrong or contradicts the documented behavior.
- An MCP tool or other integration is not available for fetching potentially relevant data.
- A best practice has divergent guidance for greenfield vs brownfield. Confirm which applies before proceeding (see Project lifecycle).

## Project lifecycle

Read a `Lifecycle: greenfield` or `Lifecycle: production` line from the project `AGENTS.md`, then `CLAUDE.md`. If neither has one, ask once per session and offer to add the line to `AGENTS.md`.

- **greenfield**: no external consumers. Break APIs, schemas, and config freely. Do not add compat shims, deprecation paths, or data migrations.
- **production**: preserve compatibility. A breaking change needs a migration path or an explicit user decision.

Do not guess or pick a "reasonable default". Ask first. The cost of a wrong autonomous decision is much higher than the cost of a question.

See also `~/.claude/rules/probe-not-assume.md`: when escalation feels heavy and you are tempted to invent a "reasonable default" because asking feels expensive, that is also a probe-not-assume violation. The rule is more authoritative than your discomfort.
