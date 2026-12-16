---
name: ship-it
description: End-to-end shipping workflow. Formats, lints, tests, creates a changelog entry, commits with conventional commits, pushes, updates PR description, and suggests reviewers. Use when the user says "ship it", "commit and push", "fmt lint test commit push", or similar shipping commands.
---

# Ship It

Run the full pre-commit pipeline, commit, push, and handle PR housekeeping.

## 1. Verify

Run verification per [verify-when-complete](../verify-when-complete/SKILL.md). Stop if any step fails.

**Review-status check (informational, non-blocking).** If a `.reviews/<date>/SUMMARY.md` exists whose `GIT_COMMIT_FULL` metadata header matches the current HEAD SHA, count the rows under `## Findings — untracked` and inside the `<details>` block for `Findings — tracked`, then print a single line:

```
Review status: <N> untracked / <M> tracked findings @ <short-sha> (<.reviews/path>)
```

Do **not** block on `N > 0` — `/ship-it` runs because the user said so. The line is a sanity check, not a gate. If no matching SUMMARY.md exists, skip the line silently (don't run `/review-all` from here).

## 2. Changelog

Check if the project has a changelog convention:

1. If `Taskfile.yaml` has a `changelog` task, run `task changelog` and follow its output.
2. Otherwise, look for existing changelog entries:
   - Per-PR fragment directories like `.changeset/` (JS/TS via `@changesets/cli`), `.changes/` (Python via `towncrier`), or similar project-defined conventions
   - `CHANGELOG.md` at the repo root
3. If a convention is found, create a terse entry following the existing format and patterns.
4. If no changelog convention exists, skip this step.

## 3. Commit

Stage all changes and commit using [Conventional Commits](https://www.conventionalcommits.org/) format:

```
<type>[optional scope]: <description>
```

Common types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `ci`, `build`.

Always create a new commit. Never amend.

Apply `terse-output` commit-message tone: imperative subject ≤72 chars, body explains *why* (the diff shows what), no "this commit does X" / "I" / "we" / "now". Keep the `Co-Authored-By: Claude…` attribution.

## 4. Push and PR

Push the current branch:

```bash
git push -u origin HEAD
```

Run [create-pr](../create-pr/SKILL.md) for the PR title and body. It opens a draft PR if none exists. If one exists, it rewrites the title and body to match the current state, using the repo's template and contributing docs, runs the repo's check script, and prints the PR URL. Do not call `gh pr edit --body-file` with a free-form body.

For PRs with diffs over ~20 files or ~500 lines, **delegate the change summary to a subagent** (`model: sonnet`, `effort: medium` per `subagent-model-routing`; PR-body authoring from a non-trivial diff requires real synthesis reasoning) per `parallelize-subagents` and `subagent-prompt-contract`: paste the commit list and `git diff --stat` inline, ask for a summary section + bullet list of notable changes capped at ~200 words, and have the subagent return with the four-state Status line. Main fills the template's sections from that summary in create-pr step 4. Small PRs stay inline.

## 5. Suggest Reviewers

If a PR exists, query reviewer state and present suggestions:

```bash
gh api graphql -f query='
{ repository(owner:"OWNER", name:"REPO") { pullRequest(number:NUM) {
  reviewRequests(first:10) { nodes { requestedReviewer { ... on User { login } ... on Team { slug } } } }
  latestReviews(first:10) { nodes { author { login } state } }
  suggestedReviewers { reviewer { login } isAuthor isCommenter }
} } }'
```

Logic:
- If someone already reviewed, suggest re-requesting the same reviewer.
- If a review is already requested, note who.
- If no reviewer yet, present GitHub's `suggestedReviewers` list.
- For deeper git-history-based suggestions, use `/analyze-knowledge`. It fans out per-area analysis to subagents for PRs with >20 files, so keep the parent context clean.
- Do **not** auto-assign. Present suggestions and let the user decide.
