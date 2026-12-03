# fix: skill issue

Personal user-level agent skills, rules, and settings. Available across all projects.

## Install

`~/.claude/` is a managed install target. The canonical clone lives elsewhere (e.g. `~/src/github.com/paultyng/skill-issue`); `install.sh` copies `skills/`, `rules/`, `scripts/`, and `CLAUDE.md` into `~/.claude/`, and jq-merges a curated set of `settings.json` keys.

### Prerequisites

- `bash`
- `rsync` (the macOS 2.x system rsync is fine)
- `jq`

### Setup

```sh
git clone git@github.com:paultyng/skill-issue ~/src/github.com/paultyng/skill-issue
cd ~/src/github.com/paultyng/skill-issue
./install.sh
```

If `~/.claude/` previously existed as a git clone, remove its `.git` and `.gitignore` first:

```sh
tar -czf ~/.claude.backup-$(date +%s).tar.gz -C ~ .claude
rm -rf ~/.claude/.git ~/.claude/.gitignore
```

### Normal use

After pulling new changes in the canonical clone:

```sh
./install.sh
```

The script is **additive** — no `--delete`, no `rsync --delete`. Your personal skills, rules, and scripts dropped anywhere under `~/.claude/skills/`, `~/.claude/rules/`, or `~/.claude/scripts/` are never touched.

A manifest of every file the script writes lands at `~/.claude/.skill-issue-manifest.json`.

### Pruning files canonical no longer ships

```sh
./install.sh --prune
```

`--prune` reads the manifest and removes only files that this script previously installed and that the canonical clone no longer contains. Personal files (anything not in a prior manifest) are preserved.

### Backups before destructive ops

```sh
./install.sh --backup
./install.sh --backup --prune
```

`--backup` tars `~/.claude/` to `~/.claude.backup-<epoch>.tar.gz` before any changes. Useful before `--prune` or any install that overwrites shared `settings.json` keys.

### Dry runs

Every mode supports `--dry-run`:

```sh
./install.sh --dry-run
./install.sh --prune --dry-run
./install.sh --backup --dry-run
```

### Settings merge

`settings.merge.json` in the canonical clone is jq-merged into `~/.claude/settings.json`. Keys `model`, `effortLevel`, `statusLine` replace user values. `enabledPlugins` and `extraKnownMarketplaces` merge per entry: canonical entries win, and plugins or marketplaces enabled only locally are kept. `permissions.allow` is unioned and deduped. `hooks` merge per-event, per-matcher: canonical entries replace user entries with matching matchers; user entries with non-overlapping matchers (and entirely user-only events) pass through.

## Skills

| Skill | Description |
|-------|-------------|
| [analyze-knowledge](skills/analyze-knowledge/SKILL.md) | Analyze git history to surface code expertise, suggest reviewers, and assess knowledge concentration risk. |
| [audit-history](skills/audit-history/SKILL.md) | Audit past agent sessions and memory health — surface friction, stale memories, and gaps; optionally clean up. |
| [ci-debug-loop](skills/ci-debug-loop/SKILL.md) | Watch a CI run, diagnose failures, apply fixes, and re-trigger until green or escalate. |
| [create-decision-document](skills/create-decision-document/SKILL.md) | Create or update a Notion decision doc with a terse options/pros/cons/recommendation template. |
| [create-jira-item](skills/create-jira-item/SKILL.md) | Create Jira issues (stories, epics, initiatives) with custom field introspection. |
| [create-rule](skills/create-rule/SKILL.md) | Create or update Claude Code rule files with proper format and path scoping. |
| [create-skill](skills/create-skill/SKILL.md) | Create well-structured Cursor agent skills following best practices. |
| [discover-patterns](skills/discover-patterns/SKILL.md) | Explore a codebase's architecture, audit consistency, and generate a patterns document for conformance checking. |
| [fix-pr-conflict](skills/fix-pr-conflict/SKILL.md) | Resolve merge conflicts on a pull request by rebasing onto the base branch. |
| [push-and-watch](skills/push-and-watch/SKILL.md) | Push local commits to the remote, ensure a draft PR exists, and monitor the GitHub Actions run until completion. |
| [rebase-pr-chain](skills/rebase-pr-chain/SKILL.md) | Rebase a chain of dependent PRs sequentially, fixing conflicts along the way. |
| [review-all](skills/review-all/SKILL.md) | Comprehensive review orchestrator — launches review-security, review-reliability, review-code, review-database, and review-documentation as parallel subagents and consolidates results. |
| [review-code](skills/review-code/SKILL.md) | Review code architecture (SOLID, design patterns, package design), Go best practices, and protobuf/API design using manual analysis and static analysis tools. |
| [review-database](skills/review-database/SKILL.md) | Review database usage for migration safety, query performance, connection/transaction management, and schema design (PostgreSQL and MySQL). |
| [review-documentation](skills/review-documentation/SKILL.md) | Review documentation quality and sync with implementation across Go doc comments, proto comments, OpenAPI specs, markdown files, and example tests. |
| [review-reliability](skills/review-reliability/SKILL.md) | Review reliability covering graceful shutdown, gRPC production patterns, and stability patterns/anti-patterns. |
| [review-security](skills/review-security/SKILL.md) | Security review using STRIDE threat modeling, OWASP Top 10 analysis, and automated scanning (gosec, govulncheck). |
| [set-session-context](skills/set-session-context/SKILL.md) | Set session name and color based on the current branch context. Auto-invoked on branch switches. |
| [ship-it](skills/ship-it/SKILL.md) | End-to-end shipping workflow: fmt, lint, test, changelog, commit (conventional commits), push, update PR, and suggest reviewers. |
| [verify-when-complete](skills/verify-when-complete/SKILL.md) | Run format, lint, build, and test verification before claiming work is complete. Detects project toolchain automatically. |

## Rules

Rules load automatically every session (or on file-path match) and shape agent behavior.

| Rule | Description |
|------|-------------|
| [auto-verify-after-rebase](rules/auto-verify-after-rebase.md) | Run fmt/lint/build automatically after rebase, merge, or cherry-pick. |
| [confirm-before-implementing](rules/confirm-before-implementing.md) | Confirm the plan before writing code. Halt on "wait"/"stop"/"actually". |
| [draft-prs](rules/draft-prs.md) | Always create draft PRs unless explicitly told otherwise. |
| [escalation](rules/escalation.md) | Stop and ask a human before making ambiguous or architectural decisions. |
| [git-no-amend](rules/git-no-amend.md) | No `--amend` unless asked. Conventional Commits format. |
| [go-defaults](rules/go-defaults.md) | Universal Go conventions: context, error wrapping, testing. |
| [minimal-changes](rules/minimal-changes.md) | Only make the changes that were requested. |
| [no-generated-file-edits](rules/no-generated-file-edits.md) | Never modify generated files — fix generator inputs instead. |
| [parallelize-subagents](rules/parallelize-subagents.md) | Launch independent subagents in parallel, not sequentially. |
| [prefer-jq](rules/prefer-jq.md) | Prefer jq over Python for JSON/JSONL processing in shell commands. |
| [reduce-output-scope](rules/reduce-output-scope.md) | Include only what was asked for in output, plans, and recommendations. |
| [research-tools](rules/research-tools.md) | Pick the right tool: Sourcegraph, web search, or Notion. |
| [session-context](rules/session-context.md) | Auto-invoke `/set-session-context` on branch switches or hook prompts. |
| [standing-constraints](rules/standing-constraints.md) | Record durable user decisions in a per-session file. Re-read it before posts, pushes, and PR-body writes. |
| [taskfile-not-make](rules/taskfile-not-make.md) | Use go-task (`Taskfile.yaml`), not Makefiles. |
| [terse-output](rules/terse-output.md) | Concise, direct output. No filler. |
| [testing-philosophy](rules/testing-philosophy.md) | Real code over mocks. Tests may use a real database. |
| [walk-open-questions](rules/walk-open-questions.md) | Ask open questions one at a time, each self-contained with a recommendation. |

## Statusline

Custom status line scripts (`scripts/statusline.sh` / `scripts/statusline.ps1`) that display live session info below the prompt. No API calls — all data comes from stdin JSON and local git/gh commands.

**Segments displayed:**

- **Model** — current model name (context size suffix stripped)
- **Git** — `repo@branch` with Jira ticket (extracted from branch name), worktree indicator, and diff stats (`+N -M`) vs default branch. Default branch renders dim; feature branches render orange.
- **Context usage** — tokens used / total with percentage, color-coded green → yellow → orange → red
- **Effort level** — current reasoning effort setting
- **Rate limits** — 5-hour and 7-day usage percentages with reset times

Inspired by [ClaudeCodeStatusLine](https://github.com/daniel3303/ClaudeCodeStatusLine).

## Verify on stop

A `Stop` hook (`scripts/verify-on-stop.sh`) builds and tests the repo before the agent ends its turn, when code changed since the last stop. If the build or tests fail, the hook blocks the stop and sends the failure output back to the agent.

- It uses the repo's Taskfile `build` and `test` tasks. Without them, it uses `go build ./...` and `go test ./...`. Other repos are skipped.
- If a full run takes longer than 2 minutes, later runs in that repo test only the Go packages with changed files.
- It does not run again on an unchanged tree, and it reports a given failure only once.
- To turn it off for a session, set `CLAUDE_VERIFY_ON_STOP=0`.

## Standing constraints

A `SessionStart` hook (`scripts/standing-constraints.sh`) runs after compaction and on resume. It prints `~/.claude/constraints/<session-id>.md` back into context, so user decisions survive compaction. The agent writes that file per the `standing-constraints` rule.

## Suggested MCP Servers

Some skills expect these MCP servers to be available. All are optional -- skills degrade gracefully without them.

| MCP Server | Used by | Docs |
|------------|---------|------|
| [Atlassian](https://github.com/atlassian/atlassian-mcp-server) | create-jira-item | [Getting started](https://support.atlassian.com/rovo/docs/getting-started-with-the-atlassian-remote-mcp-server) |
| [Notion](https://github.com/makenotion/notion-mcp-server) | create-decision-document | [Setup](https://developers.notion.com/docs/get-started-with-mcp) |
| [Sourcegraph](https://sourcegraph.com/docs/api/mcp) | review-*, create-decision-document | [Setup](https://sourcegraph.com/docs/api/mcp) |

Inspired and influenced by [Superpowers](https://github.com/obra/superpowers).

## License

[MIT](LICENSE)