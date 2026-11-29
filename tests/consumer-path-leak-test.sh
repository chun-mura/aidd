#!/bin/bash
# Completion test for #255: in a throwaway consumer-like repository, an autonomous-review-like run
# directory written as skills/autonomous-review/SKILL.md prescribes can go through `git add -A` and
# `git commit` without putting a local absolute path in history; aidd docs and unredacted run records
# holding one are denied before the commit; masked forms (<USER>, ~) pass; the CI template catches
# what is committed anyway. Exercises scripts/redact-local-paths.py (#254) and the pre-commit checks
# of hooks/scripts/tool-reminder.sh (#254, #255 item 3); it fails, never skips, without them.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
dispatcher="$repo_root/hooks/scripts/tool-reminder.sh"
redact="$repo_root/scripts/redact-local-paths.py"
check_paths="$repo_root/templates/check-local-paths.sh"
# An explicit template keeps TMPDIR honored (macOS mktemp -d alone ignores it).
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/aidd-consumer-leak-test.XXXXXX")
tmp_dir=$(cd "$tmp_dir" && pwd -P)  # git reports physical paths (/tmp is a symlink on macOS)
trap 'rm -rf "$tmp_dir"' EXIT

[ -f "$redact" ] || { echo "missing scripts/redact-local-paths.py (#254); this test needs it" >&2; exit 1; }

# The hook user's home holds the username "alice"; Claude Code's temp dir name encodes it.
fake_home="$tmp_dir/Users/alice"
mkdir -p "$fake_home"
encoded=$(python3 -c 'import re, sys; print(re.sub(r"[^A-Za-z0-9]", "-", sys.argv[1]))' "$fake_home")
claude_tmp="/private/tmp/claude-501/${encoded}-workspace-app/0f3c/scratchpad"
mac_tmp="/var/folders/zz/abc123/T/aidd-ar-snap.Xy12"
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

# --- 1. A finished run, no recommended .gitignore in the consumer (the worst case) --------------
run="$repo/.aidd/autonomous-review/20261130T000000Z-ab12cd34"
mkdir -p "$run"
# Written first, in this order (SKILL.md "状態と証跡").
printf '%s\n' temp-assets.json temp-assets.json.tmp > "$run/.gitignore"
git -C "$repo" check-ignore -q --no-index -- "$run/temp-assets.json" \
  || { echo "the run directory's .gitignore does not ignore temp-assets.json" >&2; exit 1; }
printf '{"worktree": "%s/wt", "snapshots": {"1": "%s"}}\n' "$mac_tmp" "$claude_tmp/snap-r1" > "$run/temp-assets.json"
# state.json and report.md carry repo-relative paths and placeholders only.
cat > "$run/state.json" <<'JSON'
{"schema_version": 8, "status": "human_required", "reviewer_command": "codex exec --sandbox read-only --skip-git-repo-check -C <snapshot> -o .aidd/autonomous-review/20261130T000000Z-ab12cd34/reviewer-round1.txt", "worktree": {"isolated": true, "created": true, "removed": true}, "rounds": [{"round": 1, "snapshot": {"commit": "0000000000000000000000000000000000000000", "diff_applied": false, "created": true, "removed": true}}], "redaction": null}
JSON
# shellcheck disable=SC2016 # literal backquotes in Markdown
printf '# report\n\nsnapshot: `<snapshot>`, evidence: `.aidd/autonomous-review/20261130T000000Z-ab12cd34/reviewer-round1.txt`\n' > "$run/report.md"
# Raw tool output holds absolute paths, as observed in #255.
printf 'workdir: %s\nsession: %s/snap-r1\ncache: %s/x\nhome: ~/notes and /Users/<USER>/x stay\n' \
  "$fake_home/work/app" "$claude_tmp" "$mac_tmp" > "$run/reviewer-round1-stderr.txt"
printf 'cwd %s\n' "$fake_home/work/app" > "$run/gate-tests.txt"
chmod 0444 "$run/gate-tests.txt"
# Cleanup removed every recorded asset, so temp-assets.json is deleted (SKILL.md "後片付け").
rm "$run/temp-assets.json"
# End-of-run redaction (SKILL.md "run の終わりの伏せ字"): regular files directly in the run dir,
# except the temp-asset files and .gitignore; read-only files are made writable and restored.
files=()
for f in "$run"/* "$run"/.[!.]*; do
  case "$(basename "$f")" in temp-assets.json|temp-assets.json.tmp|.gitignore) continue ;; esac
  [ -f "$f" ] && [ ! -L "$f" ] && files+=("$f")
done
chmod u+w "$run/gate-tests.txt"
python3 -I "$redact" "${files[@]}"
chmod 0444 "$run/gate-tests.txt"
python3 -I "$redact" --check "${files[@]}" || { echo "redact-local-paths.py --check found leftovers after redaction" >&2; exit 1; }
# shellcheck disable=SC2088 # a literal tilde is the masked form being checked
grep -Fq '~/notes' "$run/reviewer-round1-stderr.txt" || { echo "redaction removed a masked form" >&2; exit 1; }
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["redaction"]="clean"; json.dump(d, open(sys.argv[1], "w"))' "$run/state.json"

# An interrupted run of another worktree session: temp-assets.json is still present (ignored).
run2="$repo/.aidd/autonomous-review/20261130T010000Z-ef56ab78"
mkdir -p "$run2"
printf '%s\n' temp-assets.json temp-assets.json.tmp > "$run2/.gitignore"
printf '{"worktree": null, "snapshots": {"1": "%s"}}\n' "$claude_tmp/snap-r1" > "$run2/temp-assets.json"
printf '{"schema_version": 8, "status": "reviewing", "redaction": null}\n' > "$run2/state.json"

git -C "$repo" add -A
if git -C "$repo" diff --cached --name-only | grep -F temp-assets.json; then
  echo "git add -A staged temp-assets.json" >&2
  exit 1
fi
[ "$(decision "$repo" 'git commit -m "chore: review records"')" = none ] \
  || { echo "the pre-commit hook denied a redacted run directory: $(hook "$repo" 'git commit -m x')" >&2; exit 1; }
git -C "$repo" commit -qm 'chore: review records'
out=$(leaks "$repo")
[ -z "$out" ] || { echo "a local path reached history: $out" >&2; exit 1; }
(cd "$repo" && bash "$check_paths") >/dev/null || { echo "check-local-paths.sh failed on the redacted history" >&2; exit 1; }

# --- 2. Unredacted records of an interrupted run are denied before the commit -------------------
run3="$repo/.aidd/autonomous-review/20261130T020000Z-0011aabb"
mkdir -p "$run3"
for leak in "$fake_home/work/app" "$claude_tmp" "$mac_tmp"; do
  printf 'cwd %s\n' "$leak" > "$run3/reviewer-round1-stderr.txt"
  git -C "$repo" add -A
  [ "$(decision "$repo" 'git commit -m x')" = deny ] \
    || { echo "an unredacted run record was not denied: $leak" >&2; exit 1; }
  git -C "$repo" reset -q
done
rm -r "$run3"

# --- 3. aidd docs with an absolute path are denied; masked forms pass --------------------------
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

# --- 4. The CI template catches a committed home path, printing file:line only -----------------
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
