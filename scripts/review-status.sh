#!/usr/bin/env bash
# Prints whether review-all has reviewed the current branch head.
# Usage: review-status.sh [branch] [head-sha]   (defaults: current branch and HEAD)
# Output: one line, "Review: current | stale | none ...". Always exits 0.
set -uo pipefail

root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "Review: none (not a git repo)"; exit 0; }
branch=${1:-$(git rev-parse --abbrev-ref HEAD)}
head=$(git rev-parse "${2:-HEAD}" 2>/dev/null) || { echo "Review: none (unknown head ${2:-HEAD})"; exit 0; }

# review-all writes "> **Branch:** <branch> @ <short> (`<full-sha>`)" at the top of each SUMMARY.md.
latest="" latest_sha=""
for s in "$root"/.reviews/*/SUMMARY.md; do
  [ -e "$s" ] || continue
  line=$(grep -m1 -F "**Branch:** $branch @" "$s") || continue
  # shellcheck disable=SC2016 # literal backticks
  sha=$(sed -n 's/.*(`\([0-9a-f]\{40\}\)`).*/\1/p' <<<"$line")
  [ -n "$sha" ] || continue
  if [ "$sha" = "$head" ]; then
    echo "Review: current @ ${head:0:7} (${s#"$root"/})"
    exit 0
  fi
  # Directories sort by date, so the last match is the newest review of this branch.
  latest=$s latest_sha=$sha
done

if [ -z "$latest" ]; then
  echo "Review: none"
  exit 0
fi
since=$(git rev-list --count "$latest_sha..$head" 2>/dev/null || echo "?")
echo "Review: stale (reviewed ${latest_sha:0:7}, head ${head:0:7}, $since commits since; ${latest#"$root"/})"
