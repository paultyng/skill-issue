#!/usr/bin/env bash
# Extracts interactive Claude Code sessions into small text files and bins them by size.
# Usage: extract-sessions.sh <out-dir> [days] [batch-bytes]
# Writes <out-dir>/ex/<uuid>.txt (one per session or chunk) and <out-dir>/batches.tsv (bin<TAB>path).
set -euo pipefail

[ $# -ge 1 ] || { echo "usage: $0 <out-dir> [days] [batch-bytes]" >&2; exit 2; }
out=$1
days=${2:-30}
batch=${3:-100000} # ~100KB of extract fits one Haiku extractor with room for the schema output
min_turns=2        # single-prompt sessions are automated (headless runs, tool-generated prompts)
root=${CLAUDE_PROJECTS_DIR:-$HOME/.claude/projects}

mkdir -p "$out/ex"
rm -f "$out"/ex/*.txt "$out/batches.tsv"

human='select(.type == "user" and (.isMeta | not) and (.isSidechain | not))
  | .message.content
  | if type == "string" then . else (map(select(.type == "text") | .text) | join(" ")) end
  | select(length > 0)'

scanned=0 kept=0
# maxdepth 2: subagent transcripts live one level deeper and are skipped.
while IFS= read -r -d '' f; do
  scanned=$((scanned + 1))
  n=$( (jq -r "$human | 1" "$f" 2>/dev/null || true) | wc -l | tr -d ' ')
  [ "$n" -ge "$min_turns" ] || continue
  kept=$((kept + 1))
  id=$(basename "$f" .jsonl)
  {
    echo "PROJECT: $(basename "$(dirname "$f")")"
    echo "UUID: $id"
    echo "HUMAN_MSGS: $n"
    echo "TOOLS:"
    jq -r 'select(.type == "assistant" and (.isSidechain | not)) | .message.content[]?
      | select(.type == "tool_use") | .name' "$f" 2>/dev/null | sort | uniq -c | sort -rn | head -12 || true
    echo "--- HUMAN TURNS (truncated) ---"
    jq -r "$human"' | gsub("\\s+"; " ") | .[0:700] | "> " + .' "$f" 2>/dev/null || true
    echo "--- TOOL ERRORS (sample) ---"
    jq -r 'select(.type == "user") | .message.content | arrays | .[]
      | select(.type == "tool_result" and .is_error == true)
      | .content | tostring | gsub("\\s+"; " ") | .[0:200]' "$f" 2>/dev/null | head -15 || true
  } >"$out/ex/$id.txt"
done < <(find "$root" -mindepth 2 -maxdepth 2 -name '*.jsonl' -mtime "-$days" -print0)

# Split any extract larger than one batch into line-bounded chunks.
for f in "$out"/ex/*.txt; do
  [ -e "$f" ] || continue
  size=$(wc -c <"$f" | tr -d ' ')
  [ "$size" -gt "$batch" ] || continue
  lines=$(wc -l <"$f" | tr -d ' ')
  per=$(( lines * batch / size ))
  [ "$per" -gt 0 ] || per=1
  split -l "$per" "$f" "${f%.txt}.part-"
  for p in "${f%.txt}".part-*; do mv "$p" "$p.txt"; done
  rm "$f"
done

# Greedy bin-packing: largest first, into the emptiest of ceil(total/batch) bins.
total=$(cat "$out"/ex/*.txt 2>/dev/null | wc -c | tr -d ' ')
bins=$(( (total + batch - 1) / batch ))
[ "$bins" -gt 0 ] || bins=1
wc -c "$out"/ex/*.txt 2>/dev/null | grep -v ' total$' | sort -rn \
  | awk -v n="$bins" '{b=1; for (i = 2; i <= n; i++) if (s[i] < s[b]) b = i; s[b] += $1; print b "\t" $2}' \
  >"$out/batches.tsv"

echo "scanned=$scanned interactive=$kept extract_bytes=$total bins=$bins"
