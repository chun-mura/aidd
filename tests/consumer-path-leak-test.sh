#!/bin/bash
# Completion test for #255: in a throwaway consumer-like repository, aidd docs and run records
# under .aidd/ holding a local absolute path are denied before the commit; masked forms (<USER>, ~)
# pass; the CI template catches what is committed anyway. Exercises the pre-commit checks of
# hooks/scripts/tool-reminder.sh (#254, #255 item 3); it fails, never skips, without them.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
dispatcher="$repo_root/hooks/scripts/tool-reminder.sh"
check_paths="$repo_root/templates/check-local-paths.sh"
# An explicit template keeps TMPDIR honored (macOS mktemp -d alone ignores it).
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/aidd-consumer-leak-test.XXXXXX")
tmp_dir=$(cd "$tmp_dir" && pwd -P)  # git reports physical paths (/tmp is a symlink on macOS)
trap 'rm -rf "$tmp_dir"' EXIT

# The hook user's home holds the username "alice"; Claude Code's temp dir name encodes it.
fake_home="$tmp_dir/Users/alice"
mkdir -p "$fake_home"
encoded=$(python3 -c 'import re, sys; print(re.sub(r"[^A-Za-z0-9]", "-", sys.argv[1]))' "$fake_home")
claude_tmp="/private/tmp/claude-501/${encoded}-workspace-app/0f3c/scratchpad"
mac_tmp="/var/folders/zz/abc123/T/aidd-snap.Xy12"
export HOME="$fake_home" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
unset CLAUDE_PROJECT_DIR GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE

hook() { # <cwd> <command>: the PreToolUse reply of the Bash dispatcher
  python3 -c '
import json, sys
print(json.dumps({"hook_event_name": "PreToolUse", "cwd": sys.argv[1], "session_id": "s",
                  "tool_name": "Bash", "tool_input": {"command": sys.argv[2]}}))
' "$1" "$2" | AIDD_TEST_STATE_DIR="$tmp_dir/aidd" bash "$dispatcher"
}
decision() { # <cwd> <command>: deny, or none for any other reply
  local out
  out=$(hook "$1" "$2")
  if [ -n "$out" ] && printf '%s\n' "$out" | python3 -c 'import json,sys; sys.exit(json.load(sys.stdin)["hookSpecificOutput"].get("permissionDecision") != "deny")'; then
    echo deny
  else
    echo none
  fi
}
leaks() { # <repo>: every blob in every commit, grepped for this machine's paths and username
  local repo=$1 rev rc
  for rev in $(git -C "$repo" rev-list --all); do
    rc=0
    git -C "$repo" grep -I -n -i -E -e 'alice' -e '/private/tmp/' -e '/var/folders/' "$rev" -- . || rc=$?
    [ "$rc" -le 1 ] || { echo "git grep failed with exit $rc" >&2; exit 1; }
  done
}

repo="$tmp_dir/consumer"
git init -q --template= -b main "$repo"
git -C "$repo" config user.name test
git -C "$repo" config user.email test@example.invalid
echo base > "$repo/app.sh"
git -C "$repo" add app.sh
git -C "$repo" commit -qm 'chore: base'

# --- 1. Run records holding a local path are denied before the commit --------------------------
run="$repo/.aidd/issue-implement/20261130T020000Z-0011aabb"
mkdir -p "$run"
for leak in "$fake_home/work/app" "$claude_tmp" "$mac_tmp"; do
  printf 'cwd %s\n' "$leak" > "$run/outcome.json"
  git -C "$repo" add -A
  [ "$(decision "$repo" 'git commit -m x')" = deny ] \
    || { echo "a run record with a local path was not denied: $leak" >&2; exit 1; }
  git -C "$repo" reset -q
done
rm -r "$run"

# --- 2. aidd docs with an absolute path are denied; masked forms pass --------------------------
for dir in docs/design docs/adr docs/test-perspectives; do
  mkdir -p "$repo/$dir"
  for leak in "$fake_home/work/app/x.py" "$claude_tmp/plan.md" "$mac_tmp/x"; do
    printf '# x\n\nsee %s\n' "$leak" > "$repo/$dir/2026-11-30-x.md"
    git -C "$repo" add -- "$dir/2026-11-30-x.md"
    [ "$(decision "$repo" "git commit -m x -- $dir/2026-11-30-x.md")" = deny ] \
      || { echo "not denied: $dir with $leak" >&2; exit 1; }
    git -C "$repo" reset -q
  done
  printf '# x\n\nsee ~/work/app/x.py, /Users/<USER>/x, -Users-<USER>-x and src/app.py\n' > "$repo/$dir/2026-11-30-x.md"
  git -C "$repo" add -- "$dir/2026-11-30-x.md"
  [ "$(decision "$repo" "git commit -m x -- $dir/2026-11-30-x.md")" = none ] \
    || { echo "a masked form was denied in $dir: $(hook "$repo" 'git commit -m x')" >&2; exit 1; }
  git -C "$repo" commit -qm "docs: $dir"
done
out=$(leaks "$repo")
[ -z "$out" ] || { echo "a local path reached history: $out" >&2; exit 1; }

# --- 3. The CI template catches a committed home path, printing file:line only -----------------
printf 'see /Users/%s/work/app\n' alice > "$repo/notes.md"  # built at run time: this file is checked too
git -C "$repo" add notes.md
git -C "$repo" commit -qm 'docs: notes'
if out=$(cd "$repo" && bash "$check_paths" 2>&1); then
  echo "check-local-paths.sh passed a committed home path" >&2
  exit 1
fi
printf '%s\n' "$out" | grep -Fq 'notes.md:1' || { echo "check-local-paths.sh did not name notes.md:1: $out" >&2; exit 1; }
if printf '%s\n' "$out" | grep -Fq alice; then echo "check-local-paths.sh echoed the username" >&2; exit 1; fi

echo "consumer path leak test: ok"
