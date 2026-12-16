# escalation

Stop and ask a human before proceeding if:

- Requirements are ambiguous or conflict between rules, support files, Notion, or the prompt.
- You are about to make an architectural decision not explicitly covered by supporting docs, Notion, the prompt, or an existing cursor rule (e.g. new package, new dependency, new table, new proto message).
- You are unsure which of multiple valid approaches to take.
- A test expectation seems wrong or contradicts the documented behavior.
- An MCP tool or other integration is not available for fetching potentially relevant data.

Do not guess or pick a "reasonable default". Ask first. The cost of a wrong autonomous decision is much higher than the cost of a question.

## Project lifecycle

Read a `Lifecycle: greenfield` or `Lifecycle: production` line from the project `AGENTS.md`, then `CLAUDE.md`. If neither has one, assume `production` and do not ask. This is the one default this rule allows.

- **greenfield**: no external consumers. Break APIs, schemas, and config freely. Do not add compat shims, deprecation paths, or data migrations.
- **production**: preserve compatibility. A breaking change needs a migration path or an explicit user decision.

## See also

- `probe-not-assume`: when escalation feels heavy and you are tempted to invent a "reasonable default" because asking feels expensive, that is also a probe-not-assume violation. The rule is more authoritative than your discomfort.
- `stop-runaway-loops`: stop and ask after the second identical failure.
