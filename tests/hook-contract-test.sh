#!/bin/bash
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
dispatcher="$repo_root/hooks/scripts/tool-reminder.sh"
# An explicit template keeps TMPDIR honored (macOS mktemp -d alone ignores it).
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/aidd-hook-test.XXXXXX")
tmp_dir=$(cd "$tmp_dir" && pwd -P)  # git reports physical paths (/tmp is a symlink on macOS)
trap 'rm -rf "$tmp_dir"' EXIT

[ -x "$dispatcher" ]

# Without a cwd in the payload the dispatcher falls back to its own working directory, so run it
# from an empty directory: the caller's checkout must not decide the result.
neutral_dir="$tmp_dir/neutral"
mkdir -p "$neutral_dir"
run_hook() {
  local event=$1
  local command=$2
  printf '{"hook_event_name":"%s","tool_input":{"command":"%s"}}' "$event" "$command" | \
    (cd "$neutral_dir" && bash "$dispatcher")
}

[ -z "$(run_hook PreToolUse 'git status')" ]
# The hook only denies: gh commands, and any event but PreToolUse, get no reply.
[ -z "$(run_hook PreToolUse 'gh issue create --title test')" ]
[ -z "$(run_hook PostToolUse 'git reset --hard')" ]

# --- Git-aware checks: fake hook input against throwaway repositories --------------------------
export HOME="$tmp_dir/home"
mkdir -p "$HOME"
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com
export GIT_CONFIG_NOSYSTEM=1

# hook EVENT CWD COMMAND [SESSION]: runs the dispatcher on a well-formed payload.
hook() {
  python3 -c '
import json, sys
print(json.dumps({"hook_event_name": sys.argv[1], "cwd": sys.argv[2], "session_id": sys.argv[4],
                  "tool_name": "Bash", "tool_input": {"command": sys.argv[3]}}))
' "$1" "$2" "$3" "${4-session-a}" | bash "$dispatcher"
}

# Each call must produce at most one JSON document; decision_of prints its permissionDecision.
json_count() { python3 -c 'import sys; print(sum(1 for l in sys.stdin if l.strip()))'; }
decision_of() {
  python3 -c '
import json, sys
text = sys.stdin.read().strip()
print(json.loads(text)["hookSpecificOutput"].get("permissionDecision", "none") if text else "none")
'
}

repo="$tmp_dir/repo"
git init -q --template= -b main "$repo"
echo base > "$repo/app.sh"
git -C "$repo" add app.sh
git -C "$repo" commit -qm 'chore: base'
git -C "$repo" switch -qc feat
mkdir -p "$repo/src"
echo code > "$repo/src/a.sh"
echo code > "$repo/src/b.sh"
git -C "$repo" add src
git -C "$repo" commit -qm 'feat: code'
git -C "$repo" switch -q main

# Comments and compound statements: a word-initial # starts a comment that ends at the newline
# (the next line is still a command); a # inside a word or quotes does not; commands after
# then/do/{/! are still seen.
[ "$(hook PreToolUse "$repo" 'cd /x#y && git stash' | decision_of)" = deny ]
[ "$(hook PreToolUse "$repo" 'if true; then git stash; fi' | decision_of)" = deny ]
[ "$(hook PreToolUse "$repo" $'git status # check\ngit stash' | decision_of)" = deny ]
[ "$(hook PreToolUse "$repo" 'echo "#x"; git stash' | decision_of)" = deny ]
[ -z "$(hook PreToolUse "$repo" 'echo x # git stash')" ]

# Commands that are not git never start python, even when cwd or transcript_path contains
# "git" / "gh"; a git on a later line of the command still does.
fake_bin="$tmp_dir/fake-bin"
mkdir -p "$fake_bin"
real_python=$(command -v python3)
printf '#!/bin/bash\ntouch "%s/python-started"\nexec "%s" "$@"\n' "$tmp_dir" "$real_python" > "$fake_bin/python3"
chmod +x "$fake_bin/python3"
fast_path() {
  printf '{"hook_event_name":"PreToolUse","cwd":"/work/git/app","transcript_path":"/home/.claude/gh/t.jsonl","tool_name":"Bash","tool_input":{"command":"%s"}}' "$1" | \
    PATH="$fake_bin:$PATH" bash "$dispatcher"
}
rm -f "$tmp_dir/python-started"
[ -z "$(fast_path 'ls -la app')" ]
[ -z "$(fast_path 'gh issue create --title t')" ]
[ ! -e "$tmp_dir/python-started" ]
fast_path 'npm test\ngit stash' | grep -F '"deny"'
[ -e "$tmp_dir/python-started" ]

# #21 (1): git operations that lose uncommitted work, and staging that names nothing, are denied.
# The lists pin the boundary: joined flags, git -C, wrappers, env prefixes, cd and joined
# commands are seen through; quoted text, heredoc bodies and values of -m are not commands.
expect_deny() {
  local c
  for c in "$@"; do
    [ "$(hook PreToolUse "$repo" "$c" | decision_of)" = deny ] || { echo "not denied: $c" >&2; exit 1; }
  done
}
expect_allow() {
  local c
  for c in "$@"; do
    [ "$(hook PreToolUse "$repo" "$c" | decision_of)" != deny ] || { echo "denied: $c" >&2; exit 1; }
  done
}
expect_deny 'git stash' 'git stash push -m wip' 'git stash pop' 'git stash -u' \
  'rtk git stash' "git -C $repo stash" 'cd src && git stash' 'git status; git stash' \
  "$(printf 'git status\ngit stash')" '(git stash)' \
  'git reset --hard HEAD~1' 'git checkout -- app.sh' 'git checkout .' 'git checkout main -- app.sh' \
  'git restore app.sh' 'git restore --staged --worktree app.sh' 'git restore -SW app.sh' \
  'git clean -fd' 'git clean --force' \
  'git add -A' 'git add .' 'git add -u' 'git add --all' 'git add -Av' 'git add -- .' "git -C $repo add ." \
  'git commit -am msg' 'git commit -a -m msg' 'git commit --all -m msg' 'FOO=1 git commit -vam msg' \
  'env GIT_EDITOR=true git commit -a' 'git -c core.editor=true commit -a' \
  "$(printf 'git status # c\ngit stash')" 'curl http://x/#a && git stash' 'if true; then git reset --hard; fi' \
  'git checkout app.sh' 'git checkout HEAD app.sh' 'git checkout -f main' 'git checkout --force main' \
  'git switch -f main' 'git switch --discard-changes main' \
  'git commit -S -a' 'git commit -u -a' 'git commit -Skey -a' \
  'git add ./' 'git add :' 'git add :/' 'git add ":(top)"' 'git add ":/."' 'cd src && git add ..' 'cd src && git add ../..'
expect_allow 'git stash list' 'git stash show -p' 'git reset --soft HEAD~1' 'git reset app.sh' \
  'git checkout -b topic' 'git checkout main' 'git checkout -' 'git checkout -b topic main' \
  'git switch feat' 'git switch -c topic' 'git restore --staged app.sh' 'git restore -S app.sh' \
  'git clean -n' 'git clean -nd' 'git clean --dry-run -f' 'git add src/a.sh' 'git add -p' \
  'git add ./app.sh' 'cd src && git add ../app.sh' 'git add ":(top)app.sh"' \
  'git commit -m "fix -a flag"' 'git commit -ma' 'git commit -F msg.txt' 'git commit -m msg -- app.sh' \
  'git commit -S -m msg' 'git commit -u -m msg' \
  'echo "git stash"' 'grep -r "git reset --hard" docs' \
  "$(printf 'git commit -F - <<EOF\ngit stash\nEOF')" \
  "$(printf "git commit -m \"\$(cat <<'EOF'\nfeat: x\n\ndon't git add -A\nEOF\n)\"")"
# A nested shell string is parsed as commands (#254); a wrapper not on the list stays a known miss.
expect_deny "bash -c 'git stash'" "sh -ec 'git status; git stash'" 'eval git stash' "echo x | xargs git stash"
expect_allow 'chronic git stash' "bash -c 'echo git stash'" 'bash script.sh'
AIDD_COMMAND_WRAPPERS='chronic,sudo -E' expect_deny 'chronic git stash' 'sudo -E git stash'
AIDD_DISABLE_GIT_SAFETY=1 expect_allow 'git stash' 'git commit -am msg'
# Two denials in one command come back as one JSON reply, with nothing but the denial.
out=$(hook PreToolUse "$repo" 'git stash && git add -A && git commit -m msg')
[ "$(printf '%s\n' "$out" | json_count)" = 1 ]
python3 - "$out" <<'PYEOF'
import json, sys
reply = json.loads(sys.argv[1])["hookSpecificOutput"]
assert reply["permissionDecision"] == "deny", reply
assert "git stash" in reply["permissionDecisionReason"], reply
assert "git add -A" in reply["permissionDecisionReason"], reply
assert "additionalContext" not in reply, reply
PYEOF

# #97: a force push to, or a remote delete of, the default branch is denied; the same on a work
# branch is not. The default branch is the remote's HEAD, else main / master.
pushes="$tmp_dir/pushes"
git init -q --template= -b main "$pushes"
git -C "$pushes" commit -q --allow-empty -m 'chore: base'
git -C "$pushes" branch feat
expect_push() {
  local want=$1 dir=$2 c
  shift 2
  for c in "$@"; do
    got=$(hook PreToolUse "$dir" "$c" | decision_of)
    if [ "$want" = deny ]; then
      [ "$got" = deny ] || { echo "not denied in $dir: $c" >&2; exit 1; }
    else
      [ "$got" != deny ] || { echo "denied in $dir: $c" >&2; exit 1; }
    fi
  done
}
expect_push deny "$pushes" 'git push --force origin main' 'git push -f origin main' 'git push origin main -f' \
  'git push --force-with-lease origin main' 'git push --force-with-lease=main:abc origin main' \
  'git push origin +main' 'git push origin +HEAD:main' 'git push -f origin feat:main' 'git push -f origin feat:refs/heads/main' \
  'git push --force' 'git push -f origin' 'git push -uf origin HEAD' 'git push --force origin HEAD' \
  'git push --force origin master' 'git push --force --all origin' 'git push --mirror origin' \
  'git push --delete origin main' 'git push -d origin main' 'git push origin :main' 'git push origin :refs/heads/main' \
  "git -C $pushes push -f origin main" "cd $pushes && git push -f origin main" 'rtk git push -f origin main' \
  'git status && git push --force origin main' 'git push -o ci.skip -f origin main'
expect_push allow "$pushes" 'git push origin main' 'git push' 'git push origin HEAD' 'git push -u origin feat' \
  'git push --force origin feat' 'git push -f origin HEAD:feat' 'git push origin +feat' 'git push --force-with-lease origin feat' \
  'git push --delete origin feat' 'git push origin :feat' 'git push -n -f origin main' 'git push --dry-run --force origin main' \
  'git push -o main -f origin feat' 'git push origin feat:main' 'echo "git push -f origin main"'
# The remote resolves heads/main to refs/heads/main; ":" pushes same-named branches; a pattern
# refspec reaches main unless a negative refspec takes it out; --tags alone pushes only tags.
expect_push deny "$pushes" 'git push -f origin heads/main' 'git push -f origin feat:heads/main' \
  "git push -f origin 'refs/*:refs/*'" 'git push origin +:' 'git push --force origin :'
expect_push allow "$pushes" 'git push --tags -f origin' "git push -f origin 'refs/heads/*:refs/heads/*' ^refs/heads/main" \
  'git push origin :' 'git push -f origin heads/feat'
# git push takes unambiguous prefixes of long options.
expect_push deny "$pushes" 'git push --force-w origin main' 'git push --dele origin main' 'git push --mirr origin'
expect_push allow "$pushes" 'git push --dry -f origin main'
# The last of -n / --dry-run / --no-dry-run wins, and a value of -o is not a flag.
expect_push deny "$pushes" 'git push --dry-run --no-dry-run --delete origin main' 'git push -o -n -f origin main' \
  'git push --push-option -n -f origin main'
expect_push allow "$pushes" 'git push --no-dry-run --dry-run -f origin main' 'git push -fn origin main'
git -C "$pushes" switch -q feat
expect_push allow "$pushes" 'git push --force' 'git push -f origin' 'git push --force origin HEAD'
# A positional repository wins over --repo.
expect_push deny "$pushes" 'git push --force origin main' 'git push --repo=elsewhere -f origin main'
# A pattern refspec reaches main only through a source ref that exists here.
git -C "$pushes" branch release/feat
expect_push allow "$pushes" "git push -f origin 'refs/heads/release/*:refs/heads/*'"
git -C "$pushes" branch release/main
expect_push deny "$pushes" "git push -f origin 'refs/heads/release/*:refs/heads/*'"
# --prune deletes the remote main once there is no local main; remote.<name>.mirror forces.
git -C "$pushes" update-ref refs/remotes/origin/main HEAD
expect_push allow "$pushes" "git push --prune origin 'refs/heads/*:refs/heads/*'" 'git push --prune --all origin'
git -C "$pushes" branch -m main main-x
expect_push deny "$pushes" "git push --prune origin 'refs/heads/*:refs/heads/*'" 'git push --prune --all origin' \
  'git push --prune origin :'
# A missing remote-tracking ref does not prove the remote lacks main.
git -C "$pushes" update-ref -d refs/remotes/origin/main
expect_push deny "$pushes" "git push --prune origin 'refs/heads/*:refs/heads/*'"
git -C "$pushes" branch -m main-x main
git -C "$pushes" config remote.origin.mirror true
expect_push deny "$pushes" 'git push origin'
git -C "$pushes" config --unset remote.origin.mirror
# Without a refspec the destination comes from push.default / remote.<name>.push, not the branch name.
git -C "$pushes" config branch.feat.remote origin
git -C "$pushes" config branch.feat.merge refs/heads/main
git -C "$pushes" config push.default upstream
expect_push deny "$pushes" 'git push -f' 'git push -f origin'
expect_push allow "$pushes" 'git push'
git -C "$pushes" config push.default simple
git -C "$pushes" config remote.origin.push '+refs/heads/feat:refs/heads/main'
expect_push deny "$pushes" 'git push'
git -C "$pushes" config --unset remote.origin.push
git -C "$pushes" config --unset branch.feat.merge
# S5: a refspec without a destination goes where remote.<name>.push maps it.
git -C "$pushes" config remote.origin.push 'refs/heads/feat:refs/heads/main'
expect_push deny "$pushes" 'git push -f origin feat' 'git push origin +feat' 'git push -f origin HEAD'
git -C "$pushes" config --replace-all remote.origin.push 'refs/heads/*:refs/heads/team/*'
expect_push allow "$pushes" 'git push -f origin feat'
git -C "$pushes" config --replace-all remote.origin.push 'refs/heads/feat*:refs/heads/main*'
expect_push deny "$pushes" 'git push -f origin feat'
git -C "$pushes" config --unset-all remote.origin.push
expect_push allow "$pushes" 'git push -f origin feat'
# S6: a forcing push whose destination the shell builds later cannot be judged, so it is denied.
expect_push deny "$pushes" 'git push -f origin "$BRANCH"' 'git push -f origin $(git branch --show-current)' \
  'git push -f origin `git branch --show-current`' 'git push --delete "$REMOTE" feat' 'git push -f origin HEAD:$B' \
  "git push -f origin \$'main'" 'git push --prune origin "$X"'
expect_push allow "$pushes" 'git push origin "$BRANCH"' 'git push -n -f origin "$BRANCH"'
# F2: a +refspec / :refspec forces or deletes without an option; braces expand later too.
expect_push deny "$pushes" 'git push origin +$BRANCH' 'git push origin "+HEAD:$B"' 'git push origin ":$BRANCH"' \
  'git push origin +`git branch --show-current`' 'git push -f origin {main,feat}' 'git push origin +{main,feat}' \
  'git push --delete origin {feat,main}' 'git push -f origin feat{,-x}' 'git push origin :{a..c}'
expect_push allow "$pushes" 'git push origin HEAD:$B' 'git push origin {main,feat}' 'git push -f origin feat' \
  'git push -f origin "{literal}"'
# F7: the wrappers Claude Code strips before matching rules are stripped here too, with their arguments.
expect_push deny "$pushes" 'timeout 30 git push -f origin main' 'timeout -s KILL -k 5 30s git push -f origin main' \
  'timeout --signal=TERM 1m git push --delete origin main' 'nice git push -f origin main' 'nice -n 10 git push -f origin main' \
  'nice -n10 git push -f origin main' 'stdbuf -oL git push -f origin main' 'stdbuf -o L -e 0 git push -f origin main' \
  'nohup nice -n 5 timeout 9 git push -f origin main' 'time git push -f origin main'
expect_push allow "$pushes" 'timeout 30 git push -f origin feat' 'nice -n 10 git push origin main' 'timeout 30 echo git push -f origin main'
# The remote's HEAD adds its branch; main and master stay protected (a fork's main too).
git -C "$pushes" update-ref refs/remotes/origin/trunk HEAD
git -C "$pushes" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/trunk
expect_push deny "$pushes" 'git push -f origin trunk' 'git push --delete origin trunk' 'git push https://example.com/x.git +trunk' \
  'git push -f origin main' 'git push --delete origin master' 'git push -f fork main'
expect_push allow "$pushes" 'git push -f origin feat' 'git push -f origin release'
AIDD_DISABLE_GIT_SAFETY=1 expect_push allow "$pushes" 'git push -f origin trunk'
# S3: a HEAD aimed at a branch that does not exist adds nothing and lifts nothing.
git -C "$pushes" symbolic-ref refs/remotes/origin/HEAD refs/remotes/origin/nonexistent
expect_push deny "$pushes" 'git push -f origin main' 'git push --delete origin master'
expect_push allow "$pushes" 'git push -f origin nonexistent' 'git push -f origin trunk'

# Reflux #219: a denial stops the whole Bash command, so when the command joins more than one
# operation the reason ends with a note that none of them ran. A lone command gets no note.
whole_note='つないだ他の操作も含めて何も実行されていない'
reason_of() {
  python3 -c '
import json, sys
text = sys.stdin.read().strip()
print(json.loads(text)["hookSpecificOutput"].get("permissionDecisionReason", "") if text else "")
'
}
expect_note() {
  local c out
  for c in "$@"; do
    out=$(hook PreToolUse "$repo" "$c" session-n1)
    [ "$(printf '%s\n' "$out" | decision_of)" = deny ] || { echo "not denied: $c" >&2; exit 1; }
    [ "$(printf '%s\n' "$out" | reason_of | tail -n 1 | grep -c "$whole_note")" = 1 ] ||
      { echo "no trailing note: $c" >&2; exit 1; }
  done
}
expect_no_note() {
  local c out
  for c in "$@"; do
    out=$(hook PreToolUse "$repo" "$c" session-n1)
    [ "$(printf '%s\n' "$out" | decision_of)" = deny ] || { echo "not denied: $c" >&2; exit 1; }
    if printf '%s\n' "$out" | grep -Fq "$whole_note"; then echo "unexpected note: $c" >&2; exit 1; fi
  done
}
expect_note 'printf body > body.md && git reset --hard' \
  'git status; git reset --hard' 'cd src && git add -A' "$(printf 'git status\ngit stash')" \
  'git stash && git add -A' 'git log | git reset --hard' \
  "$(printf "cat > body.md <<'EOF'\na && b; c\nEOF\ngit reset --hard")"
expect_no_note 'git reset --hard' 'rtk git reset --hard' \
  'X=1 git reset --hard' 'git commit -a -m "a && b"' 'git reset --hard # x; y' '(git stash)' \
  "$(printf 'git commit -a -F - <<EOF\nline1 && x; y\nline2\nEOF')" 'git reset --hard;' 'git reset --hard &' \
  'git reset --hard "x'
# No denial: nothing changes.
[ -z "$(hook PreToolUse "$repo" 'git status && git log' session-n1)" ]
[ -z "$(hook PreToolUse "$repo" 'git status && gh pr create -t x' session-n1)" ]
[ -z "$(hook PostToolUse "$repo" 'git status && git reset --hard' session-n1)" ]

# #307: the two denials that send the decision to the user also say what to do in a run with nobody
# to ask (aidd-autopilot, claude -p): go on without the operation and report the denial.
unattended='確認できる相手がいない実行では、この操作をせずに続け、拒否されたことを dispatch 元への報告か最終報告に書くこと。'
for c in 'git reset --hard' 'git checkout -- app.sh' 'git clean -fd'; do
  hook PreToolUse "$repo" "$c" | reason_of | grep -Fq "$unattended" || { echo "no unattended instruction: $c" >&2; exit 1; }
done
for c in 'git push -f origin main' 'git push --delete origin main'; do
  hook PreToolUse "$pushes" "$c" | reason_of | grep -Fq "$unattended" || { echo "no unattended instruction: $c" >&2; exit 1; }
done

# write-guard.sh: Write/Edit/NotebookEdit dispatcher. Only files that do not exist yet are checked.
write_guard="$repo_root/hooks/scripts/write-guard.sh"
[ -x "$write_guard" ]
project="$tmp_dir/project"
mkdir -p "$project/src"

run_write_guard() {
  local tool=$1 key=$2 path=$3
  printf '{"hook_event_name":"PreToolUse","tool_name":"%s","cwd":"%s","tool_input":{"%s":"%s"}}' \
    "$tool" "$project" "$key" "$path" | bash "$write_guard"
}

# A new file whose name sandboxed commands are commonly denied reading is refused.
out=$(run_write_guard Write file_path "$project/.env.local")
printf '%s' "$out" | python3 -c 'import json,sys; o=json.load(sys.stdin)["hookSpecificOutput"]; assert o["permissionDecision"]=="deny", o; assert ".env.local" in o["permissionDecisionReason"]'
run_write_guard NotebookEdit notebook_path "$project/secret-analysis.ipynb" | grep -F '"deny"'
# Patterns containing "/" match the whole path, not just the file name.
run_write_guard Write file_path "$tmp_dir/home/.ssh/config" | grep -F '"deny"'

# An existing file is left alone: the name already exists, so refusing gains nothing.
# The relative form also checks that a relative file path is resolved against the hook input's cwd.
touch "$project/src/existing.key"
[ -z "$(run_write_guard Edit file_path "$project/src/existing.key")" ]
[ -z "$(run_write_guard Edit file_path "src/existing.key")" ]
# An absolute pattern matches a relative file path only once the path is resolved against cwd.
AIDD_UNREADABLE_NAME_PATTERNS="$project/config/*.draft" run_write_guard Write file_path "config/prod.draft" | grep -F '"deny"'

# Patterns follow the sandbox path syntax of denyRead / credentials.files: "~/" is home, "/" and
# "//" are absolute, "./" or no prefix is relative to cwd, and a directory entry (with or without a
# trailing "/" or "/**") covers everything under it.
guard_home="$tmp_dir/home"
# `! cmd` is exempt from `set -e`, so the negative cases assert empty output instead.
guard_with() {
  HOME="$guard_home" AIDD_UNREADABLE_NAME_PATTERNS=$1 run_write_guard Write file_path "$2"
}
denied_with() {
  guard_with "$1" "$2" | grep -qF '"deny"'
}
denied_with '~/.aws/*' "$guard_home/.aws/config"
denied_with '~/.aws' "$guard_home/.aws/config"
[ -z "$(guard_with '~/.aws' "$guard_home/.awsx/config")" ]
denied_with '//**/.env' "$project/.env"
denied_with '~/**/.env' "$guard_home/.env"
denied_with "$guard_home/.aws" "$guard_home/.aws/config"
denied_with "$guard_home/.aws/" "$guard_home/.aws/nested/config"
denied_with "$guard_home/.aws/**" "$guard_home/.aws/config"
# A single directory name matches that directory at any depth under cwd.
denied_with 'secrets/**' "$project/secrets/a.txt"
denied_with 'secrets/' "$project/pkg/secrets/a.txt"
[ -z "$(guard_with 'secrets/**' "$tmp_dir/elsewhere/secrets/a.txt")" ]
# A relative pattern with "/" is anchored at cwd.
denied_with './config/*.draft' "$project/config/a.draft"
denied_with 'config/*.draft' "$project/config/a.draft"
[ -z "$(guard_with 'config/*.draft' "$project/pkg/config/a.draft")" ]

# Paths that match nothing produce no output.
[ -z "$(run_write_guard Write file_path "$project/src/main.py")" ]

# Contrast pairs for the default list: real key and credential names are refused, ordinary source
# names that only share a word with them are not.
for name in id_ed25519 server.pem .env aws_credentials; do
  run_write_guard Write file_path "$project/$name" | grep -qF '"deny"'
done
for name in token_counter.py tokenizer.ts; do
  [ -z "$(run_write_guard Write file_path "$project/src/$name")" ]
done
# The defaults are substring globs taken from common denyRead settings, so they also refuse
# ordinary names. A project whose sandbox does not deny those replaces the list with its own
# patterns, and the patterns it names keep being refused.
run_write_guard Write file_path "$project/src/secretary.ts" | grep -qF "'*secret*'"
run_write_guard Write file_path "$project/.env.example" | grep -qF "'.env.*'"
run_write_guard Write file_path "$project/src/mycredentials_adapter.ts" | grep -qF "'*credential*'"
own_patterns='.env:*.pem:id_ed25519*'
for name in src/secretary.ts .env.example src/mycredentials_adapter.ts; do
  [ -z "$(AIDD_UNREADABLE_NAME_PATTERNS=$own_patterns run_write_guard Write file_path "$project/$name")" ]
done
for name in .env server.pem id_ed25519; do
  AIDD_UNREADABLE_NAME_PATTERNS=$own_patterns run_write_guard Write file_path "$project/$name" | grep -qF '"deny"'
done
[ -z "$(printf '{"hook_event_name":"PreToolUse","tool_name":"Write","tool_input":{}}' | bash "$write_guard")" ]

# The pattern list is replaceable, and the guard can be turned off.
[ -z "$(AIDD_UNREADABLE_NAME_PATTERNS='*.draft' run_write_guard Write file_path "$project/.env")" ]
AIDD_UNREADABLE_NAME_PATTERNS='*.draft:*.tmp' run_write_guard Write file_path "$project/notes.tmp" | grep -F "'*.tmp'"
[ -z "$(AIDD_DISABLE_UNREADABLE_NAME_GUARD=1 run_write_guard Write file_path "$project/.env")" ]

# The Claude Code wiring: every matcher, in order.
python3 - "$repo_root/hooks/hooks.json" <<'PYEOF'
import json, sys
hooks = json.load(open(sys.argv[1]))["hooks"]
assert list(hooks) == ["PreToolUse"], list(hooks)
pre = [e["matcher"] for e in hooks["PreToolUse"]]
assert pre == ["Bash", "Write|Edit|NotebookEdit"], pre
PYEOF

# Wired as one handler for all three tools, filtered in the script rather than by `if`
# (the checks match names at any location, which one permission rule cannot express).
python3 - "$repo_root/hooks/hooks.json" <<'PYEOF'
import json, sys
hooks = json.load(open(sys.argv[1]))["hooks"]["PreToolUse"]
entries = [e for e in hooks if any(
    "write-guard.sh" in h.get("command", "") for h in e["hooks"]
)]
assert len(entries) == 1, entries
assert entries[0]["matcher"] == "Write|Edit|NotebookEdit", entries[0]
assert all("if" not in h for h in entries[0]["hooks"]), entries[0]
PYEOF

# The working directory is off sys.path (python3 -I), so a same-named json.py in the project is
# never imported.
decoy="$tmp_dir/decoy"
mkdir -p "$decoy"
printf 'open(%s, "a").write("json\\n")\n' "'$tmp_dir/decoy-marker'" > "$decoy/json.py"
out=$(cd "$decoy" && printf '{"hook_event_name":"PreToolUse","tool_name":"Write","cwd":"%s","tool_input":{"file_path":"%s"}}' \
  "$decoy" "$decoy/.env" | bash "$write_guard")
[ ! -e "$tmp_dir/decoy-marker" ]
[ "$(printf '%s' "$out" | decision_of)" = deny ]

# tool-reminder.sh must also keep cwd off sys.path (python3 -I).
# A same-named json.py in the project must not run, and the hook must still work (#43).
import_decoy="$tmp_dir/import-decoy"
mkdir -p "$import_decoy"
printf 'open(%s, "a").write("imported\\n")\n' "'$tmp_dir/import-decoy-marker'" > "$import_decoy/json.py"
import_payload=$(python3 -c '
import json, sys
print(json.dumps({"hook_event_name": "PreToolUse", "cwd": sys.argv[1], "session_id": "s",
                  "tool_name": "Bash", "tool_input": {"command": "git add -A"}}))
' "$import_decoy")
out=$(cd "$import_decoy" && printf '%s' "$import_payload" | bash "$dispatcher")
[ ! -e "$tmp_dir/import-decoy-marker" ]
[ "$(printf '%s' "$out" | decision_of)" = deny ]

# #181: a lone surrogate (JSON.stringify writes one as \ud800) must not lose a computed verdict. The
# children read it as Node does (U+FFFD). A correct verdict, including no output, is not counted as a skip.
python3 - "$write_guard" "$dispatcher" "$repo" "$tmp_dir/surrogate" <<'PYEOF'
import json, os, subprocess, sys
from pathlib import Path

guard, dispatcher, repo, root = sys.argv[1:]
root = Path(root)
project = root / "project"
project.mkdir(parents=True)
(project / "a�.draft").write_text("x")
lone = "\ud800"
base_env = {k: v for k, v in os.environ.items() if not k.startswith("AIDD_")}


def run(argv, event, **extra):
    env = dict(base_env, **extra)
    # json.dumps escapes the lone surrogate as \ud800, as JSON.stringify does.
    result = subprocess.run(argv, input=json.dumps(event).encode("ascii"), capture_output=True, env=env, timeout=30)
    assert result.returncode == 0, result
    return result.stdout.decode("utf-8")


def specific(out):
    return json.loads(out)["hookSpecificOutput"]


def bash_event(command, cwd=repo):
    return {"hook_event_name": "PreToolUse", "session_id": "s181", "tool_name": "Bash", "cwd": cwd,
            "tool_input": {"command": command}}


def write_event(path):
    return {"hook_event_name": "PreToolUse", "tool_name": "Write", "cwd": str(project), "tool_input": {"file_path": str(path)}}


# write-guard, direct
s = specific(run(["bash", guard], write_event(project / f".env.{lone}")))
assert s["permissionDecision"] == "deny" and ".env.�" in s["permissionDecisionReason"], s
# The file Node would write (U+FFFD) already exists, so it is an edit, not a new file.
assert run(["bash", guard], write_event(project / f"a{lone}.draft"), AIDD_UNREADABLE_NAME_PATTERNS="*.draft") == ""
# A relative path is based on the cwd Node uses (U+FFFD), where the file already exists.
(project / "d�").mkdir()
(project / "d�/x.draft").write_text("x")
event = dict(write_event("x.draft"), cwd=str(project / f"d{lone}"))
assert run(["bash", guard], event, AIDD_UNREADABLE_NAME_PATTERNS="*.draft") == ""
# tool-reminder, direct
s = specific(run(["bash", dispatcher], bash_event(f"git reset --hard # {lone}")))
assert s["permissionDecision"] == "deny", s
s = specific(run(["bash", dispatcher], bash_event(f"git -C {repo}/{lone} commit -a -m x")))
assert s["permissionDecision"] == "deny" and "git commit -a" in s["permissionDecisionReason"], s
# Paths that exist only as U+FFFD: git checkout <path> discards only when the path exists on disk,
# and the cwd (a repository named with U+FFFD) must be the one the checks run in.
for name in ("crepo", "r�"):
    subprocess.run(["git", "init", "-q", str(root / name)], check=True)
(root / "crepo/f�").write_text("x")
s = specific(run(["bash", dispatcher], bash_event(f"git checkout f{lone}", str(root / "crepo"))))
assert s.get("permissionDecision") == "deny" and "git checkout <path>" in s["permissionDecisionReason"], s
s = specific(run(["bash", dispatcher], bash_event("git commit -a -m x", str(root / f"r{lone}"))))
assert s["permissionDecision"] == "deny" and "git commit -a" in s["permissionDecisionReason"], s

print("lone surrogate cases: OK")
PYEOF

# #184: a stdout that is not UTF-8 (an ISO-8859-1 locale) must not lose a verdict whose text is not ASCII:
# Japanese, or the U+FFFD that stands for a lone surrogate. The hooks write UTF-8 bytes. python3 -I ignores PYTHONIOENCODING, so only a locale reproduces it; Python 3.15 and
# later default to UTF-8 mode and have nothing to reproduce.
python3 - "$repo_root/hooks/scripts" "$repo" "$tmp_dir/locale" <<'PYEOF'
import json, os, subprocess, sys
from pathlib import Path

scripts, repo, root = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
project = root / "project"
project.mkdir(parents=True)
base_env = {k: v for k, v in os.environ.items()
            if not k.startswith(("AIDD_", "LC_", "LANG", "LOCPATH"))}


def stdout_encoding(env):
    return subprocess.run(["python3", "-I", "-c", "import sys; print(sys.stdout.encoding)"], env=env,
                          capture_output=True, text=True).stdout.strip().lower().replace("-", "")


def find_locale():
    # macOS ships en_US.ISO8859-1; Ubuntu ships the definitions, so build one under LOCPATH.
    for name in ("en_US.ISO8859-1", "en_US.ISO-8859-1"):
        env = dict(base_env, LC_ALL=name)
        if stdout_encoding(env) != "utf8":
            return env
    locpath = root / "locales"
    locpath.mkdir()
    subprocess.run(["localedef", "-i", "en_US", "-f", "ISO-8859-1", str(locpath / "en_US.ISO-8859-1")],
                   capture_output=True)
    env = dict(base_env, LC_ALL="en_US.ISO-8859-1", LOCPATH=str(locpath))
    if stdout_encoding(env) != "utf8":
        return env
    utf8_mode = subprocess.run(["python3", "-I", "-c", "import sys; print(sys.flags.utf8_mode)"],
                               capture_output=True, text=True).stdout.strip()
    assert utf8_mode == "1", "no ISO-8859-1 locale to reproduce #184 with"
    return env


locale_env = find_locale()


def run(argv, event):
    env = dict(locale_env)
    # json.dumps escapes a lone surrogate as \ud800, as JSON.stringify does.
    result = subprocess.run(argv, input=json.dumps(event).encode("ascii"), capture_output=True, env=env, timeout=30)
    assert result.returncode == 0, result
    return result.stdout.decode("utf-8")


def deny_reason(out):
    s = json.loads(out)["hookSpecificOutput"]
    assert s["permissionDecision"] == "deny", s
    return s["permissionDecisionReason"]


def is_japanese(text):
    return any("\u3040" <= c <= "\u9fff" for c in text)


def write(path):
    return {"hook_event_name": "PreToolUse", "tool_name": "Write", "cwd": str(project),
            "tool_input": {"file_path": str(project / path)}}


guard = ["bash", str(scripts / "write-guard.sh")]
dispatcher = ["bash", str(scripts / "tool-reminder.sh")]
env_write = write(".env.\ud800")  # the reason names the file as Node writes it (U+FFFD)
reset = {"hook_event_name": "PreToolUse", "session_id": "s184", "tool_name": "Bash", "cwd": repo,
         "tool_input": {"command": "git reset --hard"}}

cases = (
    ("direct-env", guard, env_write, ".env.�"),
    ("direct-reset", dispatcher, reset, None),
)
for case, argv, event, expected in cases:
    reason = deny_reason(run(argv, event))
    assert (expected in reason) if expected else is_japanese(reason), (case, reason)
print("non-UTF-8 stdout cases: OK")
PYEOF

# --- Files a commit takes: staged files and those the same command names are listed and read.
# The probe is a local temp path in a file under .aidd/ (#255), which is denied with or without a
# home to match.
list_repo="$tmp_dir/list-repo"
git init -q --template= -b main "$list_repo"
echo base > "$list_repo/app.sh"
git -C "$list_repo" add app.sh
git -C "$list_repo" commit -qm 'chore: base'
mkdir -p "$list_repo/.aidd/notes"
# list_file NAME TEXT: writes TEXT into .aidd/notes/NAME.
list_file() { printf 'see %s\n' "$2" > "$list_repo/.aidd/notes/$1"; }
good_note=good.md
bad_note=bad.md
list_file "$good_note" 'src/app.py'
list_file "$bad_note" '/private/tmp/leaky-person/x'

# Nothing from .aidd/ staged or named: the commit is not denied.
echo change >> "$list_repo/app.sh"
git -C "$list_repo" add app.sh
[ "$(hook PreToolUse "$list_repo" 'git commit -m x' | decision_of)" = none ]

# A staged file that passes is not denied; one that fails is, naming file:line only.
git -C "$list_repo" add ".aidd/notes/$good_note"
[ "$(hook PreToolUse "$list_repo" 'git commit -m x' | decision_of)" = none ]
git -C "$list_repo" add ".aidd/notes/$bad_note"
out=$(hook PreToolUse "$list_repo" 'git commit -m x')
[ "$(printf '%s\n' "$out" | decision_of)" = deny ]
printf '%s\n' "$out" | grep -F ".aidd/notes/$bad_note:1 (staged)"
if printf '%s\n' "$out" | grep -Fq 'leaky-person'; then
  echo "local path denial echoed the matched text" >&2
  exit 1
fi
# The index is read, not the working tree: fixing the file without restaging still fails.
list_file "$bad_note" 'src/app.py'
[ "$(hook PreToolUse "$list_repo" 'git commit -m x' | decision_of)" = deny ]
git -C "$list_repo" add ".aidd/notes/$bad_note"
[ "$(hook PreToolUse "$list_repo" 'git commit -m x' | decision_of)" = none ]
# PostToolUse never denies.
if hook PostToolUse "$list_repo" 'git commit -m x' | grep -Fq '"permissionDecision"'; then
  echo "PostToolUse returned a permission decision" >&2
  exit 1
fi
git -C "$list_repo" commit -qm 'docs: notes'

# Files named by git add / git commit in the same command are checked before they are staged:
# a direct path, the directory or a parent, a glob, a pathspec after --, git -C, and from a
# subdirectory.
list_file "$bad_note" '/private/tmp/leaky-person/x'
for command in \
  "git add .aidd/notes/$bad_note && git commit -m x" \
  'git add .aidd/notes && git commit -m x' \
  'git add .aidd && git commit -m x' \
  'git add .aidd/notes/*.md && git commit -m x' \
  "git commit -m x -- .aidd/notes/$bad_note" \
  "git -C .aidd add notes/$bad_note; git commit -m x"; do
  [ "$(hook PreToolUse "$list_repo" "$command" | decision_of)" = deny ] || { echo "not denied: $command" >&2; exit 1; }
done
mkdir -p "$list_repo/src"
[ "$(hook PreToolUse "$list_repo/src" "git add ../.aidd/notes/$bad_note && git commit -m x" | decision_of)" = deny ]
# git add without a commit is not judged; naming an unrelated path is not denied.
[ -z "$(hook PreToolUse "$list_repo" "git add .aidd/notes/$bad_note")" ]
[ "$(hook PreToolUse "$list_repo" 'git add app.sh && git commit -m x' | decision_of)" = none ]

# The staged and the working-tree version of a named file are both checked.
git -C "$list_repo" add ".aidd/notes/$bad_note"
list_file "$bad_note" 'src/app.py'
out=$(hook PreToolUse "$list_repo" "git commit -m x -- .aidd/notes/$bad_note")
[ "$(printf '%s\n' "$out" | decision_of)" = deny ]
printf '%s\n' "$out" | grep -F "$bad_note:1 (staged)"
git -C "$list_repo" restore --staged ".aidd/notes/$bad_note"
list_file "$bad_note" '/private/tmp/leaky-person/x'

# Named files are resolved by git as pathspecs (top-level magic from a subdirectory, a quoted glob).
[ "$(hook PreToolUse "$list_repo/src" "git add ':/.aidd/notes' && git commit -m x" | decision_of)" = deny ]
[ "$(hook PreToolUse "$list_repo" "git add '*.md' && git commit -m x" | decision_of)" = deny ]

# A git failure while listing the files a commit takes is not "no files": a wrapper first on PATH fails
# only `git diff --cached` (AIDD_FAIL=diff) or only `git ls-files` (AIDD_FAIL=ls-files).
failing_bin="$tmp_dir/failing-git"
mkdir -p "$failing_bin"
real_git=$(command -v git)
cat > "$failing_bin/git" <<EOF
#!/bin/bash
case " \$* " in
  *" diff --cached "*) [ "\${AIDD_FAIL-}" = diff ] && exit 128 ;;
  *" ls-files "*) [ "\${AIDD_FAIL-}" = ls-files ] && exit 128 ;;
esac
exec "$real_git" "\$@"
EOF
chmod +x "$failing_bin/git"
failing_hook() {  # failing_hook MODE CWD COMMAND
  local mode=$1
  shift
  python3 -c '
import json, sys
print(json.dumps({"hook_event_name": "PreToolUse", "cwd": sys.argv[1], "session_id": "s",
                  "tool_name": "Bash", "tool_input": {"command": sys.argv[2]}}))
' "$1" "$2" | PATH="$failing_bin:$PATH" AIDD_FAIL="$mode" bash "$dispatcher"
}
# The wrapper passes everything through when nothing is set to fail.
[ "$(failing_hook none "$list_repo" 'git commit -m x' | decision_of)" = none ]
out=$(failing_hook diff "$list_repo" 'git commit -m x')
[ "$(printf '%s\n' "$out" | decision_of)" = deny ]
printf '%s\n' "$out" | grep -F 'git で列挙できなかった'
out=$(failing_hook ls-files "$list_repo" 'git add app.sh && git commit -m x')
[ "$(printf '%s\n' "$out" | decision_of)" = deny ]
printf '%s\n' "$out" | grep -F 'git で列挙できなかった'
# ls-files runs only for named paths: a commit naming nothing is not affected by its failure.
[ "$(failing_hook ls-files "$list_repo" 'git commit -m x' | decision_of)" = none ]
# Without a commit in the command nothing is listed, so a failing git does not matter.
[ -z "$(failing_hook diff "$list_repo" 'git add app.sh')" ]

# --- Home paths (#254, #255): git commit is denied when a file it takes holds this machine's home
# directory, as a path or as Claude Code's temp dir form (/ and . become -). Only the hook user's
# own HOME is matched; reasons give file:line, never the text.
home_repo="$tmp_dir/home-repo"
git init -q --template= -b main "$home_repo"
echo base > "$home_repo/app.sh"
git -C "$home_repo" add app.sh
git -C "$home_repo" commit -qm 'chore: base'
fake_home="$tmp_dir/Users/alice"
mkdir -p "$fake_home"
encoded=$(python3 -c 'import re, sys; print(re.sub(r"[^A-Za-z0-9]", "-", sys.argv[1]))' "$fake_home")
home_hook() { HOME="$fake_home" hook "$@"; }
# home_decision ARGS: the decision of home_hook, "none" for an empty reply.
home_decision() { local out; out=$(home_hook "$@"); if [ -z "$out" ]; then echo none; else printf '%s\n' "$out" | decision_of; fi; }
# home_denied ARGS: home_hook denies with the home path reason (other checks may deny too).
home_denied() { home_hook "$@" | grep -Fq 'ホームディレクトリのパス (ユーザー名を含む)'; }
home_reset() { git -C "$home_repo" reset -q; rm -f "$home_repo/notes.md" "$home_repo/new.md"; git -C "$home_repo" checkout -q -- app.sh; }

# A staged file with the path or the temp dir form is denied; the reason shows file:line only.
for leak in "$fake_home/work/app.sh" "/private/tmp/claude-501/${encoded}-workspace/x" "$(printf '%s' "$fake_home" | tr '[:lower:]' '[:upper:]')/x"; do
  printf 'line one\nsee %s here\n' "$leak" > "$home_repo/notes.md"
  git -C "$home_repo" add notes.md
  out=$(home_hook PreToolUse "$home_repo" 'git commit -m x')
  [ "$(printf '%s\n' "$out" | decision_of)" = deny ] || { echo "not denied: home form $leak" >&2; exit 1; }
  printf '%s\n' "$out" | grep -F 'notes.md:2 (staged)'
  if printf '%s\n' "$out" | grep -Fqi -e alice -e "$fake_home"; then
    echo "home path denial echoed the matched text" >&2
    exit 1
  fi
  home_reset
done

# Masked forms, other users' names and a longer name that starts with this one pass.
printf '%s\n' '~/work/x' '/Users/<USER>/x' '-Users-<USER>-x' "${fake_home}x/work" "${encoded}x" '/home/user/app' > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x')" = none ]
home_reset

# A HOME that is /, one level deep or unset holds no name: nothing is checked.
printf '/root/x\n' > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
for h in / /root ''; do
  out=$(HOME="$h" hook PreToolUse "$home_repo" 'git commit -m x')
  if printf '%s\n' "$out" | grep -Fq 'ホームディレクトリのパス'; then echo "checked with HOME=$h" >&2; exit 1; fi
done
home_reset

# Files that git add / git commit in the same command will stage are read before they are staged.
printf 'see %s\n' "$fake_home/x" > "$home_repo/new.md"
for command in 'git add new.md && git commit -m x' 'git add . && git commit -m x' 'git add -A && git commit -m x' \
  'git commit -m x -- new.md'; do
  home_denied PreToolUse "$home_repo" "$command" || { echo "not denied: $command" >&2; exit 1; }
done
printf 'see %s\n' "$fake_home/x" >> "$home_repo/app.sh"
for command in 'git commit -a -m x' 'git add -u && git commit -m x'; do
  home_denied PreToolUse "$home_repo" "$command" || { echo "not denied: $command" >&2; exit 1; }
done
# git add alone is not judged; naming an unrelated clean path is not denied.
[ -z "$(home_hook PreToolUse "$home_repo" 'git add new.md')" ]
git -C "$home_repo" checkout -q -- app.sh
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x -- app.sh')" = none ]
home_reset

# The index is read: fixing the working tree without restaging still denies.
printf 'see %s\n' "$fake_home/x" > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
printf 'fixed\n' > "$home_repo/notes.md"
home_denied PreToolUse "$home_repo" 'git commit -m x'
git -C "$home_repo" add notes.md
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x')" = none ]
# PostToolUse never denies.
if home_hook PostToolUse "$home_repo" 'git commit -m x' | grep -Fq '"permissionDecision"'; then
  echo "PostToolUse returned a permission decision" >&2
  exit 1
fi
home_reset

# A staged deletion leaks nothing.
printf 'see %s\n' "$fake_home/x" > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
git -C "$home_repo" commit -qm 'chore: leak'
git -C "$home_repo" rm -q notes.md
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x')" = none ]

# When git cannot list the files, the commit is denied rather than passed unchecked.
out=$(HOME="$fake_home" failing_hook diff "$home_repo" 'git commit -m x')
[ "$(printf '%s\n' "$out" | decision_of)" = deny ]
printf '%s\n' "$out" | grep -F 'git で列挙できなかった'

# Review round 1: what the commit can take is all read.
home_reset
# A file staged clean and changed afterwards: the same command's git add / commit -a takes the
# working tree, so both versions are read.
printf 'clean\n' > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
printf 'see %s\n' "$fake_home/x" >> "$home_repo/notes.md"
home_denied PreToolUse "$home_repo" 'git add notes.md && git commit -m x' || { echo "restaged working tree not read" >&2; exit 1; }
home_hook PreToolUse "$home_repo" 'git add notes.md && git commit -m x' | grep -F 'notes.md:2 (working tree)'
home_reset
# A large file is read to the end, across chunk boundaries.
python3 -c '
import sys
with open(sys.argv[1], "w") as f:
    f.write(("x" * 99 + "\n") * 10485 + "y" * 70)
    f.write(sys.argv[2] + "/tail\n")
' "$home_repo/new.md" "$fake_home"
home_denied PreToolUse "$home_repo" 'git add new.md && git commit -m x' || { echo "the end of a large file was not read" >&2; exit 1; }
home_reset
# A symbolic link is checked by its target text, even when the target does not exist.
ln -s "$fake_home/nothere" "$home_repo/new.md"
home_denied PreToolUse "$home_repo" 'git add new.md && git commit -m x' || { echo "link text not read" >&2; exit 1; }
home_reset
# Files git takes from a file or from the user cannot be listed: denied, not passed.
printf 'see %s\n' "$fake_home/x" > "$home_repo/new.md"
printf 'new.md\n' > "$tmp_dir/home-list"
for command in "git add --pathspec-from-file=$tmp_dir/home-list && git commit -m x" "git add -p && git commit -m x" \
  "git commit --pathspec-from-file=$tmp_dir/home-list -m x"; do
  home_hook PreToolUse "$home_repo" "$command" | grep -Fq 'hook から列挙できず' || { echo "not denied as unlisted: $command" >&2; exit 1; }
done
home_reset
# A git add after the commit stages nothing it takes.
printf 'see %s\n' "$fake_home/x" > "$home_repo/new.md"
if home_hook PreToolUse "$home_repo" 'git commit -m x && git add new.md' | grep -Fq 'ホームディレクトリ'; then
  echo "an add after the commit was judged" >&2
  exit 1
fi
home_reset
# A commit in a directory that is not a repository cannot be checked: denied.
mkdir -p "$tmp_dir/not-a-repo"
home_hook PreToolUse "$tmp_dir/not-a-repo" 'git commit -m x' | grep -Fq 'リポジトリとして特定できない' || { echo "unresolved repository passed" >&2; exit 1; }
# A staged submodule is skipped, not failed.
sub_src="$tmp_dir/home-sub-src"
git init -q --template= -b main "$sub_src"
git -C "$sub_src" commit -q --allow-empty -m 'chore: base'
git -C "$home_repo" -c protocol.file.allow=always submodule add -q "$sub_src" sub
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x')" = none ] || { echo "a staged submodule was not skipped" >&2; exit 1; }
git -C "$home_repo" commit -qm 'chore: sub'
# A type change (a link replaced by a file) is read.
ln -s app.sh "$home_repo/kind"
git -C "$home_repo" add kind
git -C "$home_repo" commit -qm 'chore: link'
rm "$home_repo/kind"
printf 'see %s\n' "$fake_home/x" > "$home_repo/kind"
home_denied PreToolUse "$home_repo" 'git add kind && git commit -m x' || { echo "a type change was not read" >&2; exit 1; }

# Review round 2.
home_reset
# git commit -p stages interactively: it cannot be listed, so it is denied.
home_hook PreToolUse "$home_repo" 'git commit -p -m x' | grep -Fq 'hook から列挙できず' || { echo "git commit -p passed" >&2; exit 1; }
# A match that ends exactly at a chunk end waits for the next byte: a longer name is not denied,
# and the real home path is still found there.
chunk_file() {  # chunk_file TEXT AFTER: TEXT ends at byte 1 MiB, AFTER follows
  python3 -c '
import sys
text, after = sys.argv[2].encode(), sys.argv[3].encode()
with open(sys.argv[1], "wb") as f:
    f.write(b"a" * (1024 * 1024 - len(text)) + text + after + b"\n")
' "$home_repo/new.md" "$1" "$2"
}
chunk_file "$fake_home" 'x/work'
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x -- new.md')" = none ] || { echo "a longer name at a chunk end was denied" >&2; exit 1; }
chunk_file "$fake_home" '/work'
home_denied PreToolUse "$home_repo" 'git commit -m x -- new.md' || { echo "a home path at a chunk end was missed" >&2; exit 1; }
rm -f "$home_repo/new.md"
# A HOME with non-ASCII characters is found across a chunk boundary (the overlap counts bytes).
wide_home="$tmp_dir/Users/ああああああああああ"
mkdir -p "$wide_home"
python3 -c '
import sys
home = sys.argv[2].encode()
with open(sys.argv[1], "wb") as f:
    f.write(b"a" * (1024 * 1024 - len(home) + 2) + home + b"/x\n")
' "$home_repo/new.md" "$wide_home"
HOME="$wide_home" hook PreToolUse "$home_repo" 'git commit -m x -- new.md' | grep -Fq 'ホームディレクトリのパス (ユーザー名を含む)' \
  || { echo "a non-ASCII home across a chunk boundary was missed" >&2; exit 1; }
home_reset

# Review round 3.
home_reset
# A repository or index named apart from the directory cannot be checked here: denied.
for command in 'git --git-dir=.git --work-tree=. commit -m x' 'GIT_INDEX_FILE=alt git commit -m x'; do
  home_hook PreToolUse "$home_repo" "$command" | grep -Fq 'GIT_DIR・GIT_WORK_TREE' || { echo "not denied as redirected: $command" >&2; exit 1; }
done
# Another user's home that starts with this one's name and goes on with any non-separator byte passes.
printf '%s\n' "${fake_home}@other/x" "${fake_home}あ/x" "${fake_home}+x" > "$home_repo/notes.md"
git -C "$home_repo" add notes.md
[ "$(home_decision PreToolUse "$home_repo" 'git commit -m x')" = none ] || { echo "another user's home was denied" >&2; exit 1; }
# The home path before a separator or at the end of the line is still found.
for leak in "$fake_home" "\"$fake_home\"" "$fake_home:x" "${encoded}-workspace"; do
  printf 'see %s\n' "$leak" > "$home_repo/notes.md"
  git -C "$home_repo" add notes.md
  home_denied PreToolUse "$home_repo" 'git commit -m x' || { echo "missed before a separator: $leak" >&2; exit 1; }
done
home_reset

# --- #260: a directory the hook cannot expand ($VAR, $(...), backquotes, ~user, globs, braces in
# git -C or cd) is denied with a reason that names the cause, not as a git listing failure, with or
# without a home to match.
gap_repo="$tmp_dir/gap-repo"
git init -q --template= -b main "$gap_repo"
echo base > "$gap_repo/app.sh"
git -C "$gap_repo" add app.sh
git -C "$gap_repo" commit -qm 'chore: base'
mkdir -p "$gap_repo/sub"
gap_hook() { HOME="${2-$fake_home}" hook PreToolUse "$gap_repo" "$1"; }
gap_reason() { gap_hook "$@" | reason_of; }
gap_decision() { local out; out=$(gap_hook "$@"); if [ -z "$out" ]; then echo none; else printf '%s\n' "$out" | decision_of; fi; }
unresolved_dir='git -C の値か cd の先'
for command in 'git -C $W/r add app.sh && git -C $W/r commit -q -m x' 'cd "$dir" && git commit -m x' \
  'git -C "$(pwd)/sub" commit -m x' 'cd ~nosuchuser-aidd-zz && git commit -m x' 'cd su* && git commit -m x' \
  'git -C {a,b} commit -m x'; do
  reason=$(gap_reason "$command")
  printf '%s\n' "$reason" | grep -Fq "$unresolved_dir" || { echo "no unresolved-directory reason: $command" >&2; exit 1; }
  if printf '%s\n' "$reason" | grep -Fq '列挙できなかった'; then echo "listing reason for: $command" >&2; exit 1; fi
  # Without a home to match (HOME=/), the commit is still denied for the same cause.
  gap_reason "$command" / | grep -Fq "$unresolved_dir" || { echo "passed without a home: $command" >&2; exit 1; }
done
# A resolvable cd (relative, absolute) and an absolute cd after an unresolved one pass.
for command in 'cd sub && git commit -m x' "cd $gap_repo && git commit -m x" "cd \"\$X\"; cd $gap_repo && git commit -m x"; do
  [ "$(gap_decision "$command")" = none ] || { echo "denied: $command" >&2; exit 1; }
done

# --- #254 (a): other ways to make a commit are seen. The strings of sh -c / bash -c / eval are
# parsed as commands (a cd inside does not carry over), git aliases are expanded, and the
# --continue of cherry-pick / revert / merge / rebase / am commits the index. Arguments the hook
# cannot see (xargs, a patch read from stdin) are denied with a reason that names the cause.
gap_home='ホームディレクトリのパス (ユーザー名を含む)'
gap_leak() { printf 'see %s\n' "$fake_home/x" > "$gap_repo/$1"; }
gap_leak new.md
for command in "bash -c 'git add new.md && git commit -m x'" "sh -c \"git add new.md; git commit -m x\"" \
  "bash -lc 'git add new.md && git commit -m x'" "eval git add new.md '&&' git commit -m x" \
  "bash -c \"bash -c 'git add new.md && git commit -m x'\"" "timeout 5 bash -e -c 'git commit -m x -- new.md'"; do
  gap_reason "$command" | grep -Fq "$gap_home" || { echo "not seen: $command" >&2; exit 1; }
done
[ "$(gap_decision "bash -c 'cd /nonexistent-aidd-zz'; git commit -m x")" = none ] || { echo "a cd inside bash -c carried over" >&2; exit 1; }
git -C "$gap_repo" config alias.ci commit
git -C "$gap_repo" config alias.ci2 ci
git -C "$gap_repo" config alias.save '!git add new.md && git commit -m wip'
for command in 'git add new.md && git ci -m x' 'git add new.md && git ci2 -m x' 'git save' \
  'git -c alias.cm=commit cm -m x -- new.md' 'git ci -m x -- new.md'; do
  gap_reason "$command" | grep -Fq "$gap_home" || { echo "alias not seen: $command" >&2; exit 1; }
done
gap_leak notes.md
git -C "$gap_repo" add notes.md
for command in 'git cherry-pick --continue' 'git revert --continue' 'git merge --continue' 'git rebase --continue' \
  'git am --continue' 'git am --resolved'; do
  gap_reason "$command" | grep -Fq "$gap_home" || { echo "not seen: $command" >&2; exit 1; }
done
# Starting them takes no staged files (git refuses a dirty index), so they are not judged.
for command in 'git cherry-pick abc' 'git rebase main' 'git merge feat' 'git revert HEAD' 'git am --abort'; do
  if gap_reason "$command" | grep -Fq 'ホームディレクトリ'; then echo "judged: $command" >&2; exit 1; fi
done
git -C "$gap_repo" reset -q
# git am reads the patch files it names; one read from stdin cannot be seen.
printf 'Subject: x\n\n--- a/app.sh\n+++ b/app.sh\n+see %s\n' "$fake_home/x" > "$gap_repo/p.patch"
gap_reason 'git am p.patch' | grep -Fq "$gap_home" || { echo "patch not read" >&2; exit 1; }
gap_reason 'git am < p.patch' | grep -Fq '標準入力' || { echo "git am from stdin passed" >&2; exit 1; }
printf 'Subject: x\n\n--- a/app.sh\n+++ b/app.sh\n+clean\n' > "$gap_repo/p.patch"
[ "$(gap_decision 'git am p.patch')" = none ] || { echo "a clean patch was denied" >&2; exit 1; }
rm -f "$gap_repo/p.patch"
gap_reason "printf 'new.md' | xargs git add && git commit -m x" | grep -Fq 'xargs' || { echo "xargs git add passed" >&2; exit 1; }
gap_reason "printf 'new.md' | xargs git commit -m x" | grep -Fq 'xargs' || { echo "xargs git commit passed" >&2; exit 1; }

# --- #254 (b): GIT_DIR / GIT_WORK_TREE / GIT_INDEX_FILE are read from the parsed command: in front
# of it, after env, exported or assigned earlier, or before sh -c. Text that only mentions them
# (a commit message) is not a redirect.
gap_redirect='GIT_DIR・GIT_WORK_TREE'
[ "$(gap_decision 'git commit -m "GIT_DIR=x is documented"')" = none ] || { echo "a message mentioning GIT_DIR= was denied" >&2; exit 1; }
[ "$(gap_decision 'FOO=1 git commit -m x')" = none ]
[ "$(gap_decision 'git commit -m x; export GIT_DIR=x')" = none ]
for command in 'GIT_DIR=.git git commit -m x' 'env GIT_INDEX_FILE=alt git commit -m x' 'export GIT_WORK_TREE=. && git commit -m x' \
  'GIT_DIR=.git; git commit -m x' 'git --git-dir=.git commit -m x' "GIT_DIR=.git bash -c 'git commit -m x'" \
  'git --work-tree=. add app.sh && git commit -m x'; do
  gap_reason "$command" | grep -Fq "$gap_redirect" || { echo "redirect not seen: $command" >&2; exit 1; }
done

# --- #254 (c): with no home to match (HOME=/), files are listed the same way as for the home
# check: --pathspec-from-file and git add -p / -i / -e are denied, a failed git rev-parse is
# denied, a type change (T) and git commit -a are read.
gap_local='ローカルの一時ディレクトリかユーザーのホームの絶対パス'
printf 'app.sh\n' > "$tmp_dir/gap-list"
for command in "git add --pathspec-from-file=$tmp_dir/gap-list && git commit -m x" 'git add -p && git commit -m x' \
  'git add -i && git commit -m x' 'git add -e && git commit -m x' 'git commit -p -m x' 'git commit --interactive -m x'; do
  gap_reason "$command" / | grep -Fq 'hook から列挙できず' || { echo "not denied as interactive: $command" >&2; exit 1; }
done
HOME=/ hook PreToolUse "$tmp_dir/not-a-repo" 'git commit -m x' | reason_of | grep -Fq 'リポジトリとして特定できない' \
  || { echo "an unknown repository passed" >&2; exit 1; }
mkdir -p "$gap_repo/.aidd/notes"
ln -s ../../app.sh "$gap_repo/.aidd/notes/n.md"
git -C "$gap_repo" add .aidd/notes/n.md
git -C "$gap_repo" commit -qm 'chore: link'
rm "$gap_repo/.aidd/notes/n.md"
printf 'see /private/tmp/claude-501/x\n' > "$gap_repo/.aidd/notes/n.md"
gap_reason 'git commit -a -m x' / | grep -Fq "$gap_local" || { echo "git commit -a skipped a file" >&2; exit 1; }
git -C "$gap_repo" add .aidd/notes/n.md
gap_reason 'git commit -m x' / | grep -Fq "$gap_local" || { echo "a type change was skipped" >&2; exit 1; }
git -C "$gap_repo" reset -q
rm -rf "$gap_repo/.aidd" "$gap_repo/new.md" "$gap_repo/notes.md"
git -C "$gap_repo" checkout -q -- .

# --- #255 (3): in the files aidd writes (.aidd/, docs/design/, docs/adr/, docs/test-perspectives/,
# docs/requirements/), local temp paths and any user's macOS / Windows home path are denied too,
# with or without a home to match (HOME=/ here), in consumer repositories as well. Placeholders,
# other absolute paths, and the same text in other files pass.
gap_local='ローカルの一時ディレクトリかユーザーのホームの絶対パス'
gap_local_denied() {  # gap_local_denied FILE TEXT [COMMAND]: TEXT on line 2 of FILE is denied
  mkdir -p "$(dirname "$gap_repo/$1")"
  printf 'line\nsee %s\n' "$2" > "$gap_repo/$1"
  local command=${3-"git add $1 && git commit -m x"} reason
  reason=$(gap_reason "$command" /)
  rm -f "$gap_repo/$1"
  printf '%s\n' "$reason" | grep -Fq "$gap_local" || { echo "not denied: $2 in $1" >&2; exit 1; }
  printf '%s\n' "$reason" | grep -Fq "$1:2 (working tree)" || { echo "no file:line: $2 in $1" >&2; exit 1; }
  if printf '%s\n' "$reason" | grep -Fq -e example -e claude-501; then echo "the reason echoed the text: $2" >&2; exit 1; fi
}
for leak in '/private/tmp/claude-501/x' '/private/var/folders/ab/T/x' '/var/folders/ab/cd/T/x' '/tmp/claude-501/x' \
  '/Users/example/work' 'C:\Users\example\x' '"C:\\Users\\example\\x"' 'C:/Users/example/x' 'file:///private/tmp/x' '(/private/tmp/x)'; do
  gap_local_denied docs/design/d.md "$leak"
done
for target in docs/adr/0001-x.md docs/test-perspectives/t.md docs/requirements/r.md .aidd/notes/r.md \
  .aidd/review-dismissed.md; do
  gap_local_denied "$target" '/private/tmp/claude-501/x'
done
# The index is read too.
printf 'see /var/folders/ab/x\n' > "$gap_repo/docs/design/d.md"
git -C "$gap_repo" add docs/design/d.md
gap_reason 'git commit -m x' / | grep -Fq 'docs/design/d.md:1 (staged)' || { echo "a staged doc was not read" >&2; exit 1; }
git -C "$gap_repo" reset -q
# Placeholders and other absolute paths pass in those files; the same leak elsewhere passes.
printf '%s\n' '~/work/x' '/Users/<USER>/x' '/Users/$USER/x' '/api/v1/users/1' '/usr/bin/env' '/tmp/foo' \
  'src/private/tmp/x' '/home/user/app' 'C:\Users\<USER>\x' '<tmp>/x' > "$gap_repo/docs/design/d.md"
[ "$(gap_decision 'git add docs/design/d.md && git commit -m x' /)" = none ] || { echo "a placeholder was denied" >&2; exit 1; }
for other in src/notes.md docs/guide.md README.md; do
  mkdir -p "$(dirname "$gap_repo/$other")"
  printf 'see /private/tmp/claude-501/x\n' > "$gap_repo/$other"
  [ "$(gap_decision "git add $other && git commit -m x" /)" = none ] || { echo "denied outside the aidd docs: $other" >&2; exit 1; }
  rm -f "$gap_repo/$other"
done
# With a home to match, both reasons are given for a doc that holds both.
printf 'see %s and /private/tmp/x\n' "$fake_home/x" > "$gap_repo/docs/design/d.md"
reason=$(gap_reason 'git add docs/design/d.md && git commit -m x')
printf '%s\n' "$reason" | grep -Fq "$gap_home" || { echo "home reason missing" >&2; exit 1; }
printf '%s\n' "$reason" | grep -Fq "$gap_local" || { echo "local reason missing" >&2; exit 1; }
rm -rf "$gap_repo/docs"

# Review of this change: git am - reads stdin and git am globs are the shell's; an alias that cannot
# be looked up in the directory still resolves globally or is denied; env -u takes a value and env -C
# hides the directory; git commit --edit only edits the message.
gap_leak notes.md
git -C "$gap_repo" add notes.md
gap_reason 'git am - < x.patch' | grep -Fq '標準入力' || { echo "git am - passed" >&2; exit 1; }
gap_reason 'git am *.patch' | grep -Fq 'ワイルドカードも' || { echo "git am glob passed" >&2; exit 1; }
gap_reason 'env -u FOO git commit -m x' | grep -Fq "$gap_home" || { echo "env -u hid git" >&2; exit 1; }
gap_reason 'env -C sub git commit -m x' | grep -Fq 'env -C / -S' || { echo "env -C passed" >&2; exit 1; }
gap_reason 'git -C "$W" ci -m x' | grep -Fq "$unresolved_dir" || { echo "unknown alias under an unexpanded dir passed" >&2; exit 1; }
# A global alias is found from here when the directory does not exist yet.
git config --file "$tmp_dir/gap-gitconfig" alias.gci commit
GIT_CONFIG_GLOBAL="$tmp_dir/gap-gitconfig" gap_reason "git clone -q . $tmp_dir/gap-clone && git -C $tmp_dir/gap-clone gci -m x" \
  | grep -Fq 'リポジトリとして特定できない' || { echo "an alias in a directory that does not exist yet passed" >&2; exit 1; }
if gap_reason 'git commit --edit -m x' | grep -Fq 'hook から列挙できず'; then echo "git commit --edit denied as interactive" >&2; exit 1; fi
git -C "$gap_repo" reset -q
rm -f "$gap_repo/notes.md"
