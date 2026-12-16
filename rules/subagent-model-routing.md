# subagent-model-routing

When delegating to a subagent (per `parallelize-subagents`), pick a model tier and a reasoning effort matched to the task. Default Sonnet at `medium`. Drop to Haiku for mechanical work. Reach for Opus only when the task needs deep reasoning Sonnet won't deliver. When torn between two tiers, start with the lower one.

## Decision table

| Task | Model | Effort | Why |
|---|---|---|---|
| Mechanical: 1-2 file edits, well-defined transforms, format/lint/regen, exact-match lookups, schema-driven extraction | Haiku | `low` | Output bounded; no architectural reasoning |
| Summarization: condense raw output (logs, blame, transcripts) into a tight summary | Haiku | `low` | Compress in, compress out; no new insight required |
| Scoring against an explicit rubric (HIGH/MEDIUM/LOW with clear criteria) | Haiku | `low` | Rule application, not judgment |
| Investigation: multi-file pattern survey, "where is X" | Haiku or Sonnet | `low` (Haiku) / `medium` (Sonnet) | Haiku for "find and list"; Sonnet for "interpret what we found" |
| Analysis: code review with structured findings, log interpretation, multi-file integration where intent matters | Sonnet | `high` | Default tier; review hunts subtle bugs, so effort is high |
| Synthesis: dedup + prioritize across many sources, semantic conflict resolution, PR-body authoring from a non-trivial diff | Sonnet | `medium` | Combining pieces requires real reasoning |
| Design: architecture review, ambiguous trade-offs, novel debugging, multi-step refactors | Opus | `high` | Reserve for actually-hard problems |
| Adversarial or open-ended judgment where a miss is costly: invariant adversary, threat modeling, refactor tipping points, plan gates, per-task plan review | Fable | `high` | Most capable tier at 2.5x Opus cost. Give it goals and invariants, not checklists. A model different from the parent weakens self-agreement |
| Unsure | Sonnet | `medium` | Default; don't pick Opus "to be safe", it overpays on bounded tasks |

## How to specify

The Agent tool accepts a `model` parameter (`haiku` / `sonnet` / `opus` / `fable` / a full model ID / `inherit`). Set it explicitly when invoking from a skill:

```
Agent(subagent_type="general-purpose", model="haiku", effort="low", prompt="...")
```

`inherit` (or omitted) uses the parent's model. Override when:
- The task is bounded and Haiku will do (saves cost and latency).
- The task needs Opus and the parent is on Sonnet (bumps reasoning quality where needed).

Effort is a separate dial (`low` / `medium` / `high` / `xhigh` / `max`; available levels depend on the model). Set it in one of three places:

- The Agent tool `effort` parameter, per call (non-fork subagents). It overrides agent frontmatter.
- `effort:` in an agent definition's frontmatter (`.claude/agents/*.md`).
- `effort:` in a skill's frontmatter, for the turn or a `context: fork` skill.

When a line names a model but no table row fits, use the by-model default: Haiku `low`, Sonnet `medium`, Opus `high`, Fable `high`. A struggling task goes up one effort level before it moves up a tier. Use `xhigh` or `max` only after measuring a quality gain. Keep one model and effort per subagent role across a run; a raised effort stays raised for that role.

Sources: <https://code.claude.com/docs/en/sub-agents>, <https://code.claude.com/docs/en/skills>.

## Two-stage pattern (recommended for voluminous input)

When the work has two phases (extract structured data from raw input, then interpret it), split:

1. **Haiku stage**: extract relevant data into a structured form (e.g. "first failing assertion plus 10 lines of context").
2. **Sonnet stage**: interpret the structured data (e.g. "what likely broke").

Examples:
- `ci-debug-loop` log analysis: Haiku extracts the first failing line and nearby context; Sonnet interprets the cause.
- `audit-history`: Haiku extracts per-session friction and checks memory structure; one Fable subagent aggregates and ranks across all batches (open-ended judgment, so Fable rather than Sonnet).

## Anti-patterns

- Defaulting everything to Opus "to be safe". You pay for reasoning the task doesn't use.
- Defaulting everything to Haiku for cost. Synthesis-heavy tasks degrade visibly.
- Setting `model:` once and never revisiting. Tier choices age as the skill evolves.
- Maxing effort by default. More effort is not always better output, and it scales every output token.
- Skipping the model param entirely for high-volume fan-out (e.g. per-file blame across 50 files). At scale, the default tier is the biggest cost lever.

See `subagent-prompt-contract` for prompt structure regardless of model, and `parallelize-subagents` for when to delegate at all.
