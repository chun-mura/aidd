#!/bin/bash
# Contract test for scripts/redact-local-paths.py (#254, #256): what it masks in place, and that
# --check fails on whatever would be masked and on other users' home paths, printing file:line only.
# Home paths are built from variables so that this file passes scripts/check-local-paths.sh.
# The literal ~ in the expected outputs is what the script writes, not a path to expand.
# shellcheck disable=SC2088
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
script="$repo_root/scripts/redact-local-paths.py"
# An explicit template keeps TMPDIR honored (macOS mktemp -d alone ignores it).
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/aidd-redact-test.XXXXXX")
trap 'rm -rf "$tmp_dir"' EXIT

U=/Users
H=/home
E=-Users
name=alice
fake_home="$U/$name"
redact() { HOME="$fake_home" USER="$name" LOGNAME="$name" python3 -I "$script" "$@"; }
fail() { echo "redact-local-paths-test: $*" >&2; exit 1; }

# #254: the executor mistyped the scratchpad path (-aidd-<session> instead of -aidd/<session>),
# so the exact-match replacement of known paths missed it. The pattern rules must catch it.
typo="/private/tmp/claude-501/$E-$name-workspace-private-dev-aidd-ecosystem-aidd-0f1e2d3c/tasks/a1.output"
typo_tmp="/tmp/claude-501/$E-$name-workspace-private-dev-aidd-ecosystem-aidd-0f1e2d3c/tasks/a1.output"
meta="$tmp_dir/demo-t1.meta.md"
printf '%s\n' '| 項目 | 値 |' '|---|---|' "| Read | $typo |" "| Read | $typo_tmp |" > "$meta"
if redact --check "$meta" 2> "$tmp_dir/check.err"; then
  fail "--check passed the mistyped scratchpad path"
fi
grep -Fx "$meta:3" "$tmp_dir/check.err"
grep -Fx "$meta:4" "$tmp_dir/check.err"
if grep -qF "$name" "$tmp_dir/check.err"; then
  fail "--check printed the matched value"
fi
redact "$meta"
[ "$(grep -cFx '| Read | [tmp] |' "$meta")" -eq 2 ]
redact --check "$meta"

# Each rule on its own line: input, then the expected output.
cases="$tmp_dir/cases.tsv"
{
  printf '%s\t%s\n' "$fake_home/.claude/plugins/cache/x/1.0" '~/.claude/plugins/cache/x/1.0'
  printf '%s\t%s\n' "$fake_home/Library/Application Support/orca/x" '~/Library/Application Support/orca/x'
  # #256: a --plugin-dir under a directory the user named keeps no directory name.
  printf '%s\t%s\n' "pptx 0.1.0 $fake_home/workspace/org/in_house/pptx; next" 'pptx 0.1.0 ~/[path]; next'
  printf '%s\t%s\n' '~/workspace/org/plugin' '~/[path]'
  printf '%s\t%s\n' '~/notes.md and ~/[path]' '~/notes.md and ~/[path]'
  printf '%s\t%s\n' "$U/ALICE/notes.md" '~/notes.md'
  printf '%s\t%s\n' "$fake_home" '~'
  # The directory names joined to the temp dir form of the home are masked too (#256).
  printf '%s\t%s\n' "~/.claude/projects/$E-$name-workspace-org-app/s.jsonl" "~/.claude/projects/$E-<USER>-[path]/s.jsonl"
  printf '%s\t%s\n' "$E-$name/x" "$E-<USER>/x"
  # A backslash ends a path, so JSON and Markdown escapes stay intact.
  printf '%s\t%s\n' '{"p": "cat \"/private/tmp/ab\" now"}' '{"p": "cat \"[tmp]\" now"}'
  printf '%s\t%s\n' '| a \| ~/workspace/org/x\| b |' '| a \| ~/[path]\| b |'
  printf '%s\t%s\n' "/var/folders/ab/cd/T/aidd-eval.X/input" '[tmp]'
  printf '%s\t%s\n' "| cwd | /private/var/folders/ab/T/x |" '| cwd | [tmp] |'
  printf '%s\t%s\n' "by $name on $name.local" 'by <USER> on <USER>.local'
  printf '%s\t%s\n' "malice ${name}2 ${name}_x" "malice ${name}2 <USER>_x"
  printf '%s\t%s\n' '[run]/plugin and [repo]/x and ~/.claude/aidd' '[run]/plugin and [repo]/x and ~/.claude/aidd'
  printf '%s\t%s\n' "$U/<USER>/x $E-<USER>-x $H/runner/x" "$U/<USER>/x $E-<USER>-x $H/runner/x"
} > "$cases"
n=0
while IFS=$'\t' read -r input expected; do
  n=$((n + 1))
  printf '%s\n' "$input" > "$tmp_dir/case-$n.txt"
  redact "$tmp_dir/case-$n.txt"
  got=$(cat "$tmp_dir/case-$n.txt")
  [ "$got" = "$expected" ] || fail "case $n: got '$got', expected '$expected'"
  redact --check "$tmp_dir/case-$n.txt" || fail "case $n: --check failed after masking"
  redact "$tmp_dir/case-$n.txt"
  [ "$(cat "$tmp_dir/case-$n.txt")" = "$expected" ] || fail "case $n: a second pass changed the output"
done < "$cases"

# A home with a dot: the temp dir form turns the dot into - as well.
dotted="$tmp_dir/dotted.txt"
printf '%s\n' "$E-jo-doe-workspace and jo.doe" > "$dotted"
HOME="$U/jo.doe" USER=jo.doe LOGNAME=jo.doe python3 -I "$script" "$dotted"
grep -Fx -- "$E-<USER>-[path] and <USER>" "$dotted"

# A home one level deep (/root) or / is not masked, as in the commit hook.
shallow="$tmp_dir/shallow.txt"
printf '%s\n' '/root/x' > "$shallow"
HOME=/root USER=root LOGNAME=root python3 -I "$script" "$shallow"
grep -Fx '/root/x' "$shallow"

# --check also fails on other users' home paths (the shapes of scripts/check-local-paths.sh),
# without printing them; the placeholder names pass.
other="$tmp_dir/other.txt"
printf '%s\n' 'clean line' "see $H/bob/x" "see $E-bob-x" "see $U/carol/y" "see $U/example/z" > "$other"
if redact --check "$other" 2> "$tmp_dir/other.err"; then
  fail "--check passed another user's home path"
fi
[ "$(grep -c "^$other:" "$tmp_dir/other.err")" -eq 3 ]
grep -Fx "$other:2" "$tmp_dir/other.err"
grep -Fx "$other:3" "$tmp_dir/other.err"
grep -Fx "$other:4" "$tmp_dir/other.err"
if grep -qE 'bob|carol' "$tmp_dir/other.err"; then
  fail "--check printed another user's name"
fi

# Usage errors and unreadable files stop with exit 2, never 0.
set +e
redact > /dev/null 2>&1; rc_none=$?
redact --check > /dev/null 2>&1; rc_check_none=$?
redact --check "$tmp_dir/missing.txt" > /dev/null 2>&1; rc_missing=$?
set -e
[ "$rc_none" -eq 2 ] && [ "$rc_check_none" -eq 2 ] && [ "$rc_missing" -eq 2 ] \
  || fail "usage errors returned $rc_none $rc_check_none $rc_missing, expected 2"

echo "redact-local-paths-test: ok"
