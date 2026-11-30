#!/usr/bin/env bash
# Claude Code SessionStart hook (compact|resume): re-injects the session's
# standing-constraints file, which compaction would otherwise drop.
# The file is written by the agent per the standing-constraints rule.
set -uo pipefail

dir=${CLAUDE_CONSTRAINTS_DIR:-$HOME/.claude/constraints}
sid=$(jq -r '.session_id // empty' 2>/dev/null)
sid=${sid:-${CLAUDE_CODE_SESSION_ID:-}}
[ -n "$sid" ] || exit 0
case $sid in */* | *..*) exit 0 ;; esac # the id becomes a filename

f="$dir/$sid.md"
[ -s "$f" ] || exit 0

echo "Standing constraints for this session (from $f). They still apply:"
head -c 9000 "$f" # hook output over 10,000 chars is not shown to the model
