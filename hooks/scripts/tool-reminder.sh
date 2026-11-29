#!/bin/bash
# Event-aware Bash hook dispatcher (PreToolUse + PostToolUse). Every check runs in this one
# process and their verdicts are merged into a single JSON reply, because Claude Code reads one
# reply per hook run. Non-matching commands produce no output.
input=$(cat)

# Every check targets a git or gh invocation; anything else exits before python starts. Only
# the command is scanned (cwd and transcript_path often contain "git" or "gh"); a JSON escape
# such as "\n" before the word counts as a boundary. If the command cannot be cut out, python
# decides: a false match costs only time, a missed one loses the checks. (No ${var//...}
# here: bash 3.2 substitution is quadratic and stalls on long commands.)
command_pattern='"command"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)"'
word_pattern='(^|[^[:alnum:]_-]|\\[a-z])(git|gh)([^[:alnum:]_-]|$)'
if [[ $input =~ $command_pattern ]]; then
  [[ ${BASH_REMATCH[1]} =~ $word_pattern ]] || exit 0
fi

# The payload stays on stdin (a command can exceed ARG_MAX, see usage-log.sh).
PY_CODE=$(cat <<'PYEOF'
import fcntl, fnmatch, glob, json, os, re, shlex, stat, subprocess, sys, time

try:
    event = json.load(sys.stdin)
except Exception:
    sys.exit(0)

hook_event = event.get("hook_event_name") or ""
command = (event.get("tool_input") or {}).get("command") or ""
if not isinstance(command, str) or not command:
    sys.exit(0)
# CLAUDE_PROJECT_DIR stays on the main checkout inside a worktree; the input cwd follows it.
base_dir = event.get("cwd") or os.getcwd()
# Node runs a lone surrogate (JSON.stringify sends it as \ud800) as U+FFFD, so judge that command.
command = re.sub("[\ud800-\udfff]", "\ufffd", command)
if isinstance(base_dir, str):
    base_dir = re.sub("[\ud800-\udfff]", "\ufffd", base_dir)
env = os.environ
LEARNINGS_SCRIPT = sys.argv[1] if len(sys.argv) > 1 else ""

denials = []
contexts = []


def add(bucket, text):
    if text not in bucket:
        bucket.append(text)


# --- command parsing: tokenize, split into simple commands, drop wrappers --------------------
# Not a shell parser. Quoted strings stay whole (so text inside -m "..." is never a command);
# commands joined by && || ; | & newlines or parentheses are checked one by one, and the string
# of sh -c / bash -c / eval is parsed the same way.
# timeout / time / nice / nohup / stdbuf are the wrappers Claude Code itself strips before
# matching permission rules, so a rule and this hook see the same inner command. xargs is
# stripped too, but the words it appends from stdin stay unknown (HIDING_WRAPPERS).
WRAPPERS = [["rtk", "proxy"], ["rtk"], ["command"], ["env"], ["time"], ["nohup"], ["exec"],
            ["timeout"], ["nice"], ["stdbuf"], ["xargs"]]
# Extra wrappers: comma-separated, each may span words (e.g. "sudo -E,chronic").
WRAPPERS += [w.split() for w in env.get("AIDD_COMMAND_WRAPPERS", "").split(",") if w.strip()]
# Wrapper options whose value is the next word, and leading operands that are not the command
# (timeout 30 git push: 30 is the duration).
WRAPPER_VALUE_OPTIONS = {
    "timeout": {"-s", "--signal", "-k", "--kill-after"},
    "nice": {"-n", "--adjustment"},
    "stdbuf": {"-i", "-o", "-e", "--input", "--output", "--error"},
    "env": {"-u", "--unset", "-C", "--chdir", "-S", "--split-string"},
    # GNU and BSD; -i / -l / -e take only an attached value.
    "xargs": {"-I", "-n", "-L", "-P", "-d", "-E", "-s", "-a", "-J", "-R", "-S", "--max-args", "--max-lines",
              "--max-procs", "--delimiter", "--max-chars", "--arg-file", "--process-slot-var"},
}
WRAPPER_OPERANDS = {"timeout": 1}
HIDING_WRAPPERS = {"xargs"}
# env -C changes the directory and env -S splits a string into the command: the hook sees neither.
HIDING_OPTIONS = {"env": ("-C", "--chdir", "-S", "--split-string")}
SEPARATOR_CHARS = set(";&|()\n")
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")
HEREDOC = re.compile(r"(?<!<)<<(?!<)-?[ \t]*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\1")


def scan_heredocs(text):
    """Split text into the lines outside heredocs and the heredoc bodies [(delimiter, quoted, body)]."""
    lines = text.split("\n")
    kept = []
    bodies = []
    i = 0
    while i < len(lines):
        kept.append(lines[i])
        delimiters = [(m.group(2), bool(m.group(1))) for m in HEREDOC.finditer(lines[i])]
        i += 1
        for delimiter, quoted in delimiters:
            start = i
            while i < len(lines) and lines[i].strip() != delimiter:
                i += 1
            bodies.append((delimiter, quoted, "\n".join(lines[start:i])))
            i += 1
    return "\n".join(kept), bodies


def strip_heredocs(text):
    # Heredoc bodies are data (commit messages, file contents); drop them before tokenizing.
    return scan_heredocs(text)[0]


def strip_comments(text):
    # shlex's own comment handling starts a comment at any '#' (cd /x#y) and swallows the
    # newline that ends it, gluing the next line's command onto the comment. The shell only
    # starts one at an unquoted word-initial '#', and the newline still separates commands.
    out = []
    quote = None
    i = 0
    while i < len(text):
        c = text[i]
        if quote:
            if c == "\\" and quote == '"':
                out.append(text[i:i + 2])
                i += 2
                continue
            if c == quote:
                quote = None
        elif c == "\\":
            out.append(text[i:i + 2])
            i += 2
            continue
        elif c in "'\"":
            quote = c
        elif c == "#" and (i == 0 or text[i - 1] in " \t\r\n;&|()<>"):
            end = text.find("\n", i)
            if end < 0:
                break
            i = end
            continue
        out.append(c)
        i += 1
    return "".join(out)


def tokenize(text):
    lexer = shlex.shlex(text, posix=True, punctuation_chars=";&|()<>\n")
    lexer.whitespace = " \t\r"
    lexer.whitespace_split = True
    lexer.commenters = ""
    try:
        return list(lexer)
    except ValueError:
        # Unbalanced quotes: fall back to whitespace words so obvious commands still match.
        return re.findall(r"&&|\|\||[;&|()\n]|[^\s;&|()]+", text)


# Words that can precede a command in a compound statement (if/then/do bodies, groups, !).
KEYWORDS = {"if", "then", "else", "elif", "while", "until", "do", "{", "!"}


SHELLS = {"sh", "bash", "zsh", "dash", "ksh"}
SHELL_VALUE_OPTIONS = {"-o", "+o", "-O", "+O", "--rcfile", "--init-file"}
EXPORTS = {"export", "declare", "typeset", "readonly", "local"}
# The variables that make git use another repository or index than the directory's own.
GIT_LOCATION_VARS = {"GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_COMMON_DIR", "GIT_OBJECT_DIRECTORY"}
MAX_DEPTH = 8  # nested sh -c / eval strings and git aliases


class Command(list):
    """The argv of one simple command and what the parser learned around it."""

    def __init__(self, words, redirected=False, hidden=None):
        super().__init__(words)
        self.redirected = redirected  # a GIT_LOCATION_VARS variable is set for it
        self.hidden = hidden  # why some of its arguments cannot be seen ("xargs", "nested")
        self.inner = None  # the commands its sh -c / eval string runs


def unwrap(argv):
    """(argv, variables assigned in front of the command, the hiding wrapper or None)."""
    assigned, hidden = set(), None
    changed = True
    while argv and changed:
        changed = False
        while argv and (ASSIGNMENT.match(argv[0]) or argv[0] in KEYWORDS):
            if ASSIGNMENT.match(argv[0]):
                assigned.add(argv[0].split("=", 1)[0])
            argv = argv[1:]
            changed = True
        for wrapper in WRAPPERS:
            if argv[:len(wrapper)] == wrapper:
                argv = argv[len(wrapper):]
                name = " ".join(wrapper)
                takes_value = WRAPPER_VALUE_OPTIONS.get(name, set())
                while argv and (argv[0].startswith("-") or ASSIGNMENT.match(argv[0])):
                    if ASSIGNMENT.match(argv[0]):
                        assigned.add(argv[0].split("=", 1)[0])
                    elif argv[0].split("=", 1)[0] in HIDING_OPTIONS.get(name, ()) or \
                            any(argv[0].startswith(o) and not o.startswith("--") for o in HIDING_OPTIONS.get(name, ())):
                        hidden = name
                    argv = argv[2:] if argv[0] in takes_value else argv[1:]
                argv = argv[WRAPPER_OPERANDS.get(name, 0):]
                if name in HIDING_WRAPPERS:
                    hidden = name
                changed = True
                break
    return argv, assigned, hidden


def shell_script(argv):
    """The command string that sh -c / bash -c (options may come first) or eval runs, or None."""
    name = os.path.basename(argv[0])
    if name == "eval":
        return " ".join(argv[1:])
    if name not in SHELLS:
        return None
    has_c, i = False, 1
    while i < len(argv):
        arg = argv[i]
        if arg in SHELL_VALUE_OPTIONS:
            i += 2
            continue
        if arg in ("-", "--"):
            i += 1
            break
        if arg[:1] not in "-+" or len(arg) < 2:
            break
        has_c = has_c or (arg[0] == "-" and not arg.startswith("--") and "c" in arg[1:])
        i += 1
    return argv[i] if has_c and i < len(argv) else None


def split_commands(text, depth=0, exported=False, hidden=None):
    """Each simple command as a Command, unwrapped, `cd` included, empty ones dropped. exported:
    a GIT_LOCATION_VARS variable is set for the whole text; hidden: why the arguments of the text
    cannot all be seen (an outer xargs)."""
    current = [[]]
    for token in tokenize(strip_comments(strip_heredocs(text))):
        if token and set(token) <= SEPARATOR_CHARS:
            current.append([])
        else:
            current[-1].append(token)
    commands = []
    for words in current:
        argv = []
        skip = False
        for word in words:
            if skip:
                skip = False
            elif word and set(word) <= set("<>&") and ("<" in word or ">" in word):
                skip = True
            else:
                argv.append(word)
        argv, assigned, hiding = unwrap(argv)
        location = bool(assigned & GIT_LOCATION_VARS)
        if not argv:
            exported = exported or location  # a bare assignment changes an exported variable too
            continue
        if os.path.basename(argv[0]) in EXPORTS and any(a.split("=", 1)[0] in GIT_LOCATION_VARS for a in argv[1:]):
            exported = True
        command = Command(argv, exported or location, hiding or hidden)
        script = shell_script(argv)
        if script is not None:
            if depth >= MAX_DEPTH:
                command.hidden = "nested"
            else:
                command.inner = split_commands(script, depth + 1, command.redirected, command.hidden)
        commands.append(command)
    return commands


def leaf_count(commands):
    return sum(leaf_count(c.inner) if c.inner is not None else 1 for c in commands)


# A directory word the shell expands but this hook cannot: variables, command substitution
# (\x60 is the backquote), globs and brace expansion. ~user is caught after expanduser.
UNEXPANDED = re.compile("[$\x60*?]|\\{[^}]*(,|\\.\\.)[^}]*\\}")


def change_directory(directory, unresolved, word):
    """(directory, unresolved) after cd / git -C <word>; unresolved is the last word that could
    not be expanded, cleared by a later absolute one."""
    expanded = os.path.expanduser(word)
    if UNEXPANDED.search(word) or expanded.startswith("~"):
        unresolved = word
    elif os.path.isabs(expanded):
        unresolved = None
    return os.path.join(directory, expanded), unresolved


def simple_commands(commands, directory=None, unresolved=None):
    """Yield (argv, directory, unresolved) for each split command, following `cd` between them.
    The commands of a sh -c / eval string run in their own scope: a cd there does not carry over."""
    if directory is None:
        directory = base_dir
    for argv in commands:
        if argv.inner is not None:
            yield from simple_commands(argv.inner, directory, unresolved)
        elif argv[0] == "cd" and len(argv) > 1 and argv[1] != "-":
            directory, unresolved = change_directory(directory, unresolved, argv[1])
        else:
            yield argv, directory, unresolved


GIT_OPTIONS_WITH_VALUE = {"-c", "--git-dir", "--work-tree", "--namespace", "--config-env"}


def parse_git(argv, directory, unresolved=None):
    i = 1
    while i < len(argv) and argv[i].startswith("-"):
        if argv[i] == "-C" and i + 1 < len(argv):
            directory, unresolved = change_directory(directory, unresolved, argv[i + 1])
            i += 2
        elif argv[i] in GIT_OPTIONS_WITH_VALUE:
            i += 2
        else:
            i += 1
    if i >= len(argv):
        return None
    return {"dir": directory, "sub": argv[i], "args": argv[i + 1:], "options": argv[1:i], "unresolved": unresolved}


def option_values(args, long_name, short_name=None):
    values = []
    for i, arg in enumerate(args):
        if arg in (long_name, short_name) and i + 1 < len(args):
            values.append(args[i + 1])
        elif arg.startswith(long_name + "="):
            values.append(arg[len(long_name) + 1:])
        elif short_name and arg.startswith(short_name) and len(arg) > len(short_name) and not arg.startswith("--"):
            values.append(arg[len(short_name):])
    return values


def git(directory, *args):
    try:
        result = subprocess.run(
            ["git", "-C", directory, *args],
            capture_output=True, text=True, timeout=10,
        )
    except Exception:
        return None
    if result.returncode != 0:
        return None
    return result.stdout.strip()


def env_int(name, default):
    try:
        return max(int(env.get(name, "")), 1)
    except ValueError:
        return default


def env_regex(name, default):
    try:
        return re.compile(env.get(name) or default)
    except re.error:
        return re.compile(default)


def scan(args, short_with_value="", long_with_value=(), short_attached=""):
    """Split git-style args into short flag letters, long flag names and positionals.

    Short clusters are read letter by letter (-am is -a -m); a letter that takes a value ends
    the cluster (-ma is -m "a"), and a value given as the next word is not read as a flag.
    A letter whose value is optional and only attached (-S[<keyid>]) ends the cluster too, but
    the next word stays an argument of its own (-S -a is -S and -a).
    """
    shorts, longs, positionals = set(), set(), []
    i = 0
    while i < len(args):
        arg = args[i]
        if arg == "--":
            positionals.append("--")
            positionals.extend(args[i + 1:])
            break
        if arg.startswith("--"):
            name = arg.split("=", 1)[0]
            longs.add(name)
            if "=" not in arg and name in long_with_value:
                i += 1
        elif arg.startswith("-") and len(arg) > 1:
            for j, letter in enumerate(arg[1:]):
                shorts.add(letter)
                if letter in short_with_value:
                    if j == len(arg) - 2:
                        i += 1
                    break
                if letter in short_attached:
                    break
        else:
            positionals.append(arg)
        i += 1
    return shorts, longs, positionals


def valid_timestamp(value, now):
    return type(value) in (int, float) and 0 <= value <= now


STATE_DIR = env.get("AIDD_TEST_STATE_DIR") or os.path.join(os.path.expanduser("~"), ".claude", "aidd")


def update_state(name, change):
    """Apply change(data) to ~/.claude/aidd/<name> under a lock; return what change returns."""
    try:
        os.makedirs(STATE_DIR, exist_ok=True)
        path = os.path.join(STATE_DIR, name)
        with open(path + ".lock", "w") as lock:
            deadline = time.monotonic() + 0.1
            while True:
                try:
                    fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
                    break
                except BlockingIOError:
                    remaining = deadline - time.monotonic()
                    if remaining <= 0:
                        return None
                    time.sleep(min(0.01, remaining))
            try:
                with open(path) as f:
                    data = json.load(f)
            except Exception:
                data = {}
            if not isinstance(data, dict):
                data = {}
            result = change(data)
            old_umask = os.umask(0o077)
            try:
                with open(path + ".tmp", "w") as f:
                    json.dump(data, f)
                os.replace(path + ".tmp", path)
            finally:
                os.umask(old_umask)
            return result
    except Exception:
        return None


# --- checks ----------------------------------------------------------------------------------
DOCS_ONLY = r"(^docs/|\.md$|\.txt$)"


def changed_paths(directory, *revs):
    """The paths a diff changes, or None when git fails. --no-renames: a file moved elsewhere is
    also a deletion where it was. --ignore-submodules=none: ignore = all in .gitmodules would hide a
    submodule pointer. --no-relative: diff.relative from a subdirectory would hide changes outside
    it. -z: paths with non-ASCII or control characters come unquoted (and nothing is stripped).
    The trailing --: a file named like a revision (main...feat) must not make git fail."""
    out = git_bytes(directory, "diff", "--no-ext-diff", "--no-renames", "--ignore-submodules=none",
                    "--no-relative", "--name-only", "-z", *revs, "--")
    if out is None:
        return None
    return [path for path in out.decode("utf-8", "replace").split("\0") if path]


ADD_NAMED_ONLY = {"--dry-run", "--verbose", "--force", "--interactive", "--patch", "--edit", "--intent-to-add",
                  "--refresh", "--ignore-errors", "--ignore-missing", "--no-warn-embedded-repo", "--renormalize",
                  "--sparse", "--chmod"}


def added_paths(git_options, args, directory):
    """(top, paths) for a git add: the paths it names, relative to the repository top, or None when
    they cannot be read (no names, magic pathspec, outside the repository or the whole of it). #197:
    an add before the commit in the same command has not run yet when the commit is judged."""
    top = git(directory, "rev-parse", "--show-toplevel")
    if not top:
        return None, None
    # git --icase-pathspecs / --glob-pathspecs / -c ... change how the paths match.
    if any("pathspecs" in o or o in ("-c", "--config-env") or o.startswith("--config-env=") for o in git_options):
        return top, None
    shorts, longs, positionals = scan(args, *ADD_OPTIONS)
    # Only options that keep the add to the named paths; anything else, an abbreviation that git
    # accepts (--pathspec-from-fi) included, cannot be read.
    if shorts - set("nvfipeN") or longs - ADD_NAMED_ONLY:
        return top, None
    root = os.path.realpath(top)
    paths = []
    for p in positionals:
        if p == "--":
            continue
        # magic pathspecs, and words the shell may still expand into another path ($X, `...`, ~, {a,b})
        if p.startswith(":") or re.search(r"[$\x60~{}]", p):
            return top, None
        # .. folds by the words, as git folds a pathspec: a symbolic link is staged as the link
        # itself, so the path it points to says nothing (src/link.sh -> docs/x.md is not docs).
        rel = os.path.relpath(os.path.normpath(os.path.join(os.path.realpath(directory), p)), root)
        if rel == "." or rel == ".." or rel.startswith(".." + os.sep):
            return top, None
        rel = rel.replace(os.sep, "/")
        if rel == "docs":
            rel = "docs/"  # the directory itself: everything it stages is under docs/
        # Outside docs/, a directory (bundle.md/), a glob, a path gone from the disk, or a path with
        # index entries under it (a removed directory, even one replaced by a file of that name,
        # stages the deletion of its files) may stage files of any name.
        full = os.path.join(root, rel)
        if not rel.startswith("docs/"):
            if re.search(r"[*?\[]", p) or not os.path.lexists(full) or (
                    os.path.isdir(full) and not os.path.islink(full)):
                return top, None
            tracked = git(top, "ls-files", "-z", "--cached", "--", ":(top,literal)" + rel)
            if tracked is None or any(t and t != rel for t in tracked.split("\0")):
                return top, None
        paths.append(rel)
    # An add that names nothing (git add -p / -i) may stage anything.
    return top, (paths or None)


def remind_test_perspectives(directory, adds=()):
    staged = changed_paths(directory, "--cached")
    top = git(directory, "rev-parse", "--show-toplevel") if adds else None
    # Without this commit's top, the adds cannot be matched to it: keep the nudge.
    added = None if adds and not top else []
    for add_top, paths in adds if added is not None else ():
        if add_top is None or (add_top == top and paths is None):
            added = None
            break
        if add_top == top:
            added.extend(paths)
    if staged is not None and added is not None:
        paths = staged + added
        if paths and all(re.search(DOCS_ONLY, path) for path in paths):
            return
    perspectives = os.path.join(directory, "docs", "test-perspectives")
    for path in glob.glob(os.path.join(glob.escape(perspectives), "**", "*.md"), recursive=True):
        try:
            if os.path.getmtime(path) > time.time() - 360 * 60:
                return
        except OSError:
            pass
    add(contexts, "aidd: no test perspectives saved under docs/test-perspectives/ in the last 6 hours. If none were produced for this change, run /aidd:test-perspectives <design doc path or change description> before the remaining implementation and write its must items as tests first. If they were already produced for this change, or the change is docs-only or trivial, do not run it again. If implementation is already complete, do not create them retroactively.")


def resolve_commit(directory, names):
    for name in names:
        sha = git(directory, "rev-parse", "--verify", "--quiet", "--end-of-options", name + "^{commit}")
        if sha:
            return name, sha
    return None, None


SHA = re.compile(r"[0-9a-f]{40}|[0-9a-f]{64}")


def review_finished(state):
    """A finished review in the current schema (5+). Older or malformed evidence is unconfirmed."""
    if not isinstance(state, dict):
        return False
    version = state.get("schema_version")
    if type(version) is not int or version < 5:
        return False
    status = state.get("status")
    if not isinstance(status, str) or status != state.get("final_decision"):
        return False
    # The reason must be present even when null: a run without it predates the split below.
    if "human_required_reason" not in state:
        return False
    reason = state["human_required_reason"]
    after = state.get("head_sha_after_fixes")  # optional in the schema
    if not all(isinstance(state.get(key), str) and SHA.fullmatch(state[key]) for key in ("base_sha", "head_sha")):
        return False
    if after is not None and not (isinstance(after, str) and SHA.fullmatch(after)):
        return False
    # human_required splits into review_incomplete (no finished review) and human_judgment (the
    # review finished; a person makes the final call).
    return (status, reason) in (("auto_merge_eligible", None), ("human_required", "human_judgment"))


# Commits after the reviewed one may add only these (committed evidence, the ledger commit).
AFTER_REVIEW = (".aidd/autonomous-review/", ".aidd/learnings/")


def covers_head(directory, reviewed, head_sha):
    """True when head_sha is the reviewed commit, or adds on top of it only AFTER_REVIEW paths,
    so the code under review is unchanged."""
    if reviewed == head_sha:
        return True
    if git(directory, "merge-base", reviewed, head_sha) != reviewed:
        return False
    # Both ends are compared, not each commit between them: a change undone later leaves the code
    # the PR carries the same as the reviewed code.
    changed = changed_paths(directory, reviewed, head_sha)
    return changed is not None and all(path.startswith(AFTER_REVIEW) for path in changed)


def has_review_evidence(directory, base_shas, head_sha):
    # autonomous-review writes under the worktree it ran in, which need not be this one.
    listing = git(directory, "worktree", "list", "--porcelain") or ""
    roots = [line[len("worktree "):] for line in listing.splitlines() if line.startswith("worktree ")]
    top = git(directory, "rev-parse", "--show-toplevel")
    if top:
        roots.insert(0, top)
    for root in dict.fromkeys(roots):
        for state_file in glob.glob(os.path.join(glob.escape(root), ".aidd", "autonomous-review", "*", "state.json")):
            try:
                with open(state_file) as f:
                    state = json.load(f)
            except Exception:
                continue
            if not review_finished(state) or state["base_sha"] not in base_shas:
                continue
            if covers_head(directory, state.get("head_sha_after_fixes") or state["head_sha"], head_sha):
                return True
    return False


def warn_review_before_pr(args, directory):
    if env.get("AIDD_DISABLE_REVIEW_BEFORE_PR") == "1":
        return
    # The PR's branch is --head, not the cwd's HEAD: a PR opened from a worktree or the main
    # checkout often names a branch other than the one checked out here.
    heads = option_values(args, "--head", "-H")
    head = heads[-1].split(":", 1)[-1] if heads else git(directory, "symbolic-ref", "--quiet", "--short", "HEAD")
    if not head:
        return
    bases = option_values(args, "--base", "-B")
    base = bases[-1] if bases else env.get("AIDD_REVIEW_BASE")
    if not base:
        origin_head = git(directory, "symbolic-ref", "--quiet", "--short", "refs/remotes/origin/HEAD")
        base = origin_head.split("/", 1)[-1] if origin_head else None
    candidates = [base] if base else ["main", "master"]
    base_ref = None
    for candidate in candidates:
        base_ref, _ = resolve_commit(directory, ["origin/" + candidate, candidate])
        if base_ref:
            base = candidate
            break
    if not base_ref:
        add(contexts,
            f"aidd: 基点ブランチ ({' / '.join(candidates)}) を解決できないため、PR 前のレビュー証跡を確認していない。"
            "確認するには --base か AIDD_REVIEW_BASE で基点ブランチを指定すること。")
        return
    head_ref, head_sha = resolve_commit(directory, [head, "origin/" + head])
    if not head_ref:
        return
    files = changed_paths(directory, base_ref + "..." + head_ref)
    if files is None:  # no merge base (a shallow clone, unrelated histories), a git failure
        add(contexts,
            f"aidd: ブランチ {head} と {base} の差分を取得できないため、PR 前のレビュー証跡を確認していない。"
            f"PR を出す前に /aidd:autonomous-review --base {base} --head {head} を実行したかを確かめること。")
        return
    if not files:
        return
    skip = env_regex("AIDD_REVIEW_SKIP_PATHS", DOCS_ONLY)
    if all(skip.search(path) for path in files):
        return
    # The review may have resolved the base to the local branch or to origin's. origin's tip
    # counts. The local tip counts too when origin/<base> contains it (a local base that lags
    # behind origin still matches the review), but not when it has unpushed commits the PR would
    # carry unreviewed; with no origin/<base> to check against, the local tip is the base. Any
    # other base_sha does not count (the base moved on after the review).
    _, origin_sha = resolve_commit(directory, ["origin/" + base])
    _, local_sha = resolve_commit(directory, [base])
    base_shas = {origin_sha} if origin_sha else set()
    if local_sha and (not origin_sha
                      or git(directory, "merge-base", "--is-ancestor", local_sha, origin_sha) is not None):
        base_shas.add(local_sha)
    try:
        found = has_review_evidence(directory, base_shas, head_sha)
        unchecked = ""
    except Exception:  # keep the other checks' verdicts; an unjudged evidence is not a review
        found = False
        unchecked = "レビュー証跡を確認できなかった (判定中に失敗した)。"
    if found:
        return
    limit = env_int("AIDD_REVIEW_LIST_LIMIT", 20)
    listing = ", ".join(files[:limit])
    if len(files) > limit:
        listing += f" ほか {len(files) - limit} 件"
    add(contexts,
        f"aidd: {unchecked}ブランチ {head} は {base} に対してコードを変更しているが、.aidd/autonomous-review/ に現在の差分のレビューを完了した証跡が無い"
        " (schema_version 5 以上で、記録した base_sha と最終の head が今の基点ブランチと head に一致するもの。"
        "古い・未完了・失敗・型が不正な証跡と、human_required_reason が review_incomplete のものは数えない)。"
        f"PR を出す前に /aidd:autonomous-review --base {base} --head {head} を実行すること。"
        "ユーザーが実行を断った場合は、このブランチでは再び起動せず、PR 本文に autonomous-review は未実施と書くこと。"
        f"変更ファイル ({len(files)} 件): {listing}。"
        "意図しないファイルが含まれていれば、別ブランチのコミットの混入を疑う。")


DISCARDS = "aidd: {} は未コミットの変更を取り戻せない形で捨てるため拒否した。捨ててよいかをユーザーに確認し、必要ならユーザー自身に実行してもらうこと。"
UNNAMED_STAGE = "aidd: {} は変更を名指しせずにステージするため拒否した (別のセッションや別の作業の変更まで取り込む)。git add <path>... でファイルを名指ししてから git commit すること。"
STASH = "aidd: git stash は拒否した。stash のスタックは worktree とセッションの間で共有され、別のセッションの変更を pop したり消したりする。退避は一時コミットか別の worktree で行うこと (git stash list / show は可)。"
DEFAULT_BRANCH_PUSH = "aidd: {} は既定ブランチ {} の履歴をリモートで書き換えるか消すため拒否した (ほかの人がその上に積んだ作業を失う)。必要ならユーザーに確認し、ユーザー自身に実行してもらうこと。自分の作業ブランチへの force push は止めない。"
UNRESOLVED_PUSH = "aidd: force / delete / prune を伴う git push の送り先 (remote か refspec) に変数・コマンド置換・ブレース展開 ($・バッククォート・{a,b}) があり、既定ブランチに届くかを判定できないため拒否した。ブランチ名を展開した形で書き直すこと。"


def default_branch(directory, remote):
    # The remote's HEAD names its default branch (a remote given as a URL or path has no
    # remote-tracking refs, so origin's is the next guess), but only when it points at a ref
    # that exists: a HEAD aimed at a missing branch must not lift the guard. main and master
    # always count, so a stale or rewritten HEAD cannot unprotect them (a fork's main too).
    names = []
    for name in dict.fromkeys([remote, "origin"]):
        if name and re.fullmatch(r"[A-Za-z0-9._-]+", name):
            target = git(directory, "symbolic-ref", "--quiet", f"refs/remotes/{name}/HEAD")
            prefix = f"refs/remotes/{name}/"
            if target and target.startswith(prefix) and git(
                    directory, "rev-parse", "--verify", "--quiet", target) is not None:
                names.append(target[len(prefix):])
                break
    return list(dict.fromkeys(names + ["main", "master"]))


def push_remote(directory, current):
    # The remote a push without one goes to, in git's order.
    keys = [f"branch.{current}.pushRemote", "remote.pushDefault", f"branch.{current}.remote"]
    for key in keys if current else keys[1:2]:
        value = git(directory, "config", key)
        if value:
            return value
    return "origin"


def implicit_refspecs(directory, remote, current):
    # A push without refspecs sends remote.<name>.push, else what push.default picks: with
    # upstream the current branch goes to its upstream's name, which can be the default branch.
    if re.fullmatch(r"[A-Za-z0-9._-]+", remote):
        configured = git(directory, "config", "--get-all", f"remote.{remote}.push")
        if configured:
            return configured.split("\n")
    mode = git(directory, "config", "push.default") or "simple"
    if mode == "matching":
        return [":"]
    if not current or mode == "nothing":
        return []
    if mode in ("upstream", "tracking"):
        merge = git(directory, "config", f"branch.{current}.merge")
        return [f"{current}:{merge}"] if merge else []
    return [current]


PUSH_OPTIONS = ["all", "atomic", "branches", "delete", "dry-run", "exec", "follow-tags", "force",
                "force-if-includes", "force-with-lease", "mirror", "porcelain", "progress", "prune",
                "push-option", "quiet", "receive-pack", "recurse-submodules", "repo", "set-upstream",
                "signed", "tags", "thin", "verbose"]
PUSH_LONGS = ({f"--{o}" for o in PUSH_OPTIONS} | {f"--no-{o}" for o in PUSH_OPTIONS}
              | {"--ipv4", "--ipv6", "--verify", "--no-verify"})


def full_push_options(args):
    # git push accepts any unambiguous prefix of a long option (--force-w is --force-with-lease).
    out = []
    for i, arg in enumerate(args):
        if arg == "--":
            return out + args[i:]
        name, eq, value = arg.partition("=")
        if arg.startswith("--") and name not in PUSH_LONGS:
            found = [o for o in PUSH_LONGS if o.startswith(name)]
            if len(found) == 1:
                arg = found[0] + eq + value
        out.append(arg)
    return out


def dry_run(args):
    # The last of -n / --dry-run / --no-dry-run wins; a value of -o / --repo is not a flag.
    dry, skip = False, False
    for arg in args:
        if skip:
            skip = False
        elif arg == "--":
            break
        elif arg in ("--dry-run", "--no-dry-run"):
            dry = arg == "--dry-run"
        elif arg in ("--repo", "--push-option", "--receive-pack", "--exec"):
            skip = True
        elif arg.startswith("-") and not arg.startswith("--"):
            shorts, _, _ = scan([arg], "o")
            dry = dry or "n" in shorts
            skip = arg.endswith("o") and "o" in shorts and arg.index("o") == len(arg) - 1
    return dry


def deny_default_branch_push(args, directory):
    args = full_push_options(args)
    shorts, longs, positionals = scan(
        args, "o", ("--repo", "--push-option", "--receive-pack", "--exec"))
    if dry_run(args):
        return
    positionals = [p for p in positionals if p != "--"]
    current = git(directory, "symbolic-ref", "--quiet", "--short", "HEAD")
    # A positional repository wins over --repo.
    repo = option_values(args, "--repo")
    if positionals:
        remote, refspecs = positionals[0], positionals[1:]
    else:
        remote, refspecs = repo[-1] if repo else push_remote(directory, current), []
    # remote.<name>.mirror makes a plain push a mirror push.
    if re.fullmatch(r"[A-Za-z0-9._-]+", remote) and git(
            directory, "config", "--bool", f"remote.{remote}.mirror") == "true":
        longs.add("--mirror")
    force = "f" in shorts or longs & {"--force", "--force-with-lease", "--mirror"}
    delete = "d" in shorts or "--delete" in longs
    prune = "--prune" in longs
    every = longs & {"--all", "--branches", "--mirror"}
    # The shell expands $VAR, $(...), backquotes, $'...' and braces ({main,feat}, {a..b}) after
    # this check sees the words, so a destination built from them cannot be judged; a push that
    # forces or deletes (by option, or by a +refspec / :refspec) with one is denied.
    # (\x60 is the backquote: a literal one inside this heredoc breaks bash 3.2's parse.)
    unresolved = re.compile("[$\x60]|\\{[^}]*(,|\\.\\.)[^}]*\\}")
    forcing = force or delete or prune or any(r.startswith(("+", ":")) for r in refspecs)
    if forcing and any(unresolved.search(w) for w in positionals + repo):
        add(denials, UNRESOLVED_PUSH)
        return
    implicit = not refspecs and not every and "--tags" not in longs
    if implicit:
        refspecs = implicit_refspecs(directory, remote, current)
    if not (force or delete or prune or any(r.startswith(("+", ":")) for r in refspecs)):
        return
    defaults = default_branch(directory, remote)

    def full(ref):
        # The remote resolves heads/main and main to refs/heads/main.
        if ref in ("HEAD", "@"):
            ref = current or ""
        if not ref or ref.startswith("refs/"):
            return ref
        return "refs/" + ref if ref.startswith("heads/") else "refs/heads/" + ref

    def matches(name, ref):
        return bool(ref) and fnmatch.fnmatchcase(f"refs/heads/{name}", full(ref))

    def exists(ref):
        return bool(ref) and git(directory, "rev-parse", "--verify", "--quiet", ref) is not None

    def local(name):
        return exists(f"refs/heads/{name}")

    def pruned(name):
        # --prune deletes a remote branch with no local counterpart. A missing remote-tracking
        # ref proves nothing, so the first default (the remote's HEAD, or main) always counts.
        if name == defaults[0] or not re.fullmatch(r"[A-Za-z0-9._-]+", remote):
            return True
        return exists(f"refs/remotes/{remote}/{name}")

    def source(name, src, dst):
        # The ref a pattern refspec sends to refs/heads/<name> (src and dst have one * each).
        prefix, _, suffix = full(dst).partition("*")
        ref = f"refs/heads/{name}"
        return full(src).replace("*", ref[len(prefix):len(ref) - len(suffix)], 1)

    def mapped(src):
        # A refspec without a destination goes where remote.<name>.push maps its source
        # (git push -f origin feat lands on main under refs/heads/feat:refs/heads/main).
        if implicit or not re.fullmatch(r"[A-Za-z0-9._-]+", remote):
            return src
        for spec in (git(directory, "config", "--get-all", f"remote.{remote}.push") or "").split("\n"):
            s, colon, d = spec.lstrip("+").partition(":")
            if not colon or not d or s.startswith("^"):
                continue
            ref = full(src)
            if "*" in s:
                prefix, _, suffix = full(s).partition("*")
                if ref.startswith(prefix) and ref.endswith(suffix) and len(ref) >= len(prefix) + len(suffix):
                    return full(d).replace("*", ref[len(prefix):len(ref) - len(suffix)], 1)
            elif full(s) == ref:
                return d
        return src

    # A negative refspec (^<ref>) takes refs out of the pattern refspecs.
    excluded = {d for d in defaults for r in refspecs if r.startswith("^") and matches(d, r[1:])}
    hit = None
    if "--mirror" in longs or (force and every and any(local(d) for d in defaults)):
        hit = "git push --force --all / --mirror"
    elif prune and every and any(pruned(d) and not local(d) for d in defaults):
        hit = "git push --prune (ローカルに無い既定ブランチを消す)"
    for refspec in refspecs:
        if refspec.startswith("^"):
            continue
        plus = refspec.startswith("+")
        src, colon, dst = refspec.lstrip("+").partition(":")
        if colon and not src and not dst:
            # ":" pushes every branch that exists on both sides under the same name.
            if (force or plus) and any(local(d) for d in defaults):
                hit = "git push --force <remote> : / +:"
            elif prune and any(pruned(d) and not local(d) for d in defaults):
                hit = "git push --prune (ローカルに無い既定ブランチを消す)"
            continue
        target = dst if colon else (src if "*" in src else mapped(src))
        reached = False
        for d in defaults:
            if not matches(d, target):
                continue
            if "*" not in refspec:
                reached = True
            elif d not in excluded:
                # A pattern sends only the refs that exist here; --prune deletes the rest.
                if exists(source(d, src, target)):
                    reached = True
                elif prune and pruned(d):
                    hit = "git push --prune (ローカルに無い既定ブランチを消す)"
        if not reached:
            continue
        if delete or (colon and not src):
            hit = "git push --delete <既定ブランチ> / git push <remote> :<既定ブランチ>"
        elif force or plus:
            hit = ("git push --force (refspec を省いた push の送り先)" if implicit
                   else "git push --force / +<refspec>")
    if hit:
        add(denials, DEFAULT_BRANCH_PUSH.format(hit, " / ".join(defaults)))


def is_whole_tree(pathspec, directory, top):
    """True if a pathspec names the directory itself, the repository root or above (., ./, :, :/, ..)."""
    base = directory
    rest = pathspec
    if pathspec.startswith(":("):
        end = pathspec.find(")")
        magic = pathspec[2:end].split(",") if end > 0 else []
        if "exclude" in magic:
            return False
        if "top" in magic:
            base = top
        rest = pathspec[end + 1:] if end > 0 else ""
    elif pathspec.startswith(":"):
        rest = pathspec[1:]
        magic = ""
        while rest and rest[0] in "/!^":
            magic += rest[0]
            rest = rest[1:]
        if "!" in magic or "^" in magic:
            return False
        if rest.startswith(":"):
            rest = rest[1:]
        if "/" in magic:
            base = top
    resolved = os.path.realpath(os.path.join(base, rest or "."))
    if resolved == os.path.realpath(directory):
        return True
    root = os.path.realpath(top)
    return root == resolved or root.startswith(resolved.rstrip(os.sep) + os.sep)


ADD_OPTIONS = ("", ("--chmod", "--pathspec-from-file"))
COMMIT_OPTIONS = (
    "mFCct",
    ("--message", "--file", "--reuse-message", "--reedit-message", "--fixup", "--squash",
     "--author", "--date", "--template", "--cleanup", "--trailer"),
    "Su",
)


def deny_unsafe_git(sub, args, directory):
    if env.get("AIDD_DISABLE_GIT_SAFETY") == "1":
        return
    if sub == "stash":
        if not args or args[0] not in ("list", "show"):
            add(denials, STASH)
    elif sub == "reset":
        _, longs, _ = scan(args)
        if "--hard" in longs:
            add(denials, DISCARDS.format("git reset --hard"))
    elif sub == "checkout":
        shorts, longs, positionals = scan(args, "bB", ("--orphan", "--pathspec-from-file"))
        # checkout [<tree-ish>] [--] <pathspec>...: everything after the first positional is a
        # path, and a lone positional is a path when it is not a commit but exists on disk.
        paths = positionals[1:] or [
            p for p in positionals
            if not resolve_commit(directory, [p])[0] and os.path.lexists(os.path.join(directory, p))
        ]
        if paths or "--pathspec-from-file" in longs:
            add(denials, DISCARDS.format("git checkout <path> / git checkout -- <path> / git checkout ."))
        elif "f" in shorts or "--force" in longs:
            add(denials, DISCARDS.format("git checkout -f / --force"))
    elif sub == "switch":
        shorts, longs, _ = scan(args, "cC", ("--create", "--force-create", "--orphan"))
        if "f" in shorts or longs & {"--force", "--discard-changes"}:
            add(denials, DISCARDS.format("git switch -f / --force / --discard-changes"))
    elif sub == "restore":
        shorts, longs, _ = scan(args, "s", ("--source",))
        staged = "S" in shorts or "--staged" in longs
        worktree = "W" in shorts or "--worktree" in longs
        if worktree or not staged:
            add(denials, DISCARDS.format("git restore (--staged だけの指定を除く)"))
    elif sub == "clean":
        shorts, longs, _ = scan(args, "e", ("--exclude",))
        if "n" not in shorts and "--dry-run" not in longs:
            add(denials, DISCARDS.format("git clean (-n / --dry-run を除く)"))
    elif sub == "add":
        shorts, longs, positionals = scan(args, *ADD_OPTIONS)
        top = git(directory, "rev-parse", "--show-toplevel") or directory
        whole = any(is_whole_tree(p, directory, top) for p in positionals if p != "--")
        if shorts & set("Au") or longs & {"--all", "--update"} or whole:
            add(denials, UNNAMED_STAGE.format("git add -A / . / -u"))
    elif sub == "commit":
        shorts, longs, _ = scan(args, *COMMIT_OPTIONS)
        if "a" in shorts or "--all" in longs:
            add(denials, UNNAMED_STAGE.format("git commit -a"))
    elif sub == "push":
        deny_default_branch_push(args, directory)


def main_tree_of(directory):
    """Return the toplevel if directory is inside a repository's main worktree, else None."""
    out = git(directory, "rev-parse", "--path-format=absolute", "--git-dir", "--git-common-dir", "--show-toplevel")
    if not out:
        return None
    lines = out.splitlines()
    if len(lines) != 3 or lines[0] != lines[1]:
        return None
    return lines[2]


def warn_shared_main_tree(directory):
    # A warning, not a denial: session_id is not guaranteed to survive resume or compact, so a
    # "different session" may be this one under a new id.
    session = event.get("session_id")
    if env.get("AIDD_DISABLE_MAIN_TREE_WARNING") == "1" or not isinstance(session, str) or not session:
        return
    top = main_tree_of(directory)
    if not top:
        return
    ttl = env_int("AIDD_MAIN_TREE_TTL_MINUTES", 30) * 60

    def record(data):
        now = time.time()

        trees = data.get("trees")
        warned = data.get("warned")
        data["trees"] = trees = trees if isinstance(trees, dict) else {}
        data["warned"] = warned = warned if isinstance(warned, dict) else {}
        for path in list(trees):
            if not isinstance(trees[path], dict):
                del trees[path]
                continue
            trees[path] = {s: t for s, t in trees[path].items() if valid_timestamp(t, now) and now - t < ttl}
            if not trees[path]:
                del trees[path]
        # A pair is forgotten only once the peer's occupancy has expired, so a peer that keeps
        # working is warned about once, not once per TTL.
        for key in list(warned):
            parts = key.split("\t")
            if not valid_timestamp(warned[key], now) or len(parts) != 3 or parts[2] not in trees.get(parts[1], {}):
                del warned[key]
        others = [s for s in trees.get(top, {}) if s != session]
        trees.setdefault(top, {})[session] = now
        fresh = [s for s in others if f"{session}\t{top}\t{s}" not in warned]
        for s in fresh:
            warned[f"{session}\t{top}\t{s}"] = now
        return bool(fresh)

    if update_state("main-tree.json", record):
        worktree_dir = env.get("AIDD_WORKTREE_DIR") or ".claude/worktrees"
        target = os.path.join(top, worktree_dir, "<name>")
        add(contexts,
            f"aidd: 主ツリー {top} は、直近 {ttl // 60} 分以内に別のセッションも使っている。"
            "ブランチの切り替えやステージが互いの作業を壊すため、このセッションの作業は worktree に移すこと "
            f"(例: git worktree add {target} -b <branch>)。同じセッションが resume / compact で別 ID になった場合は無視してよい。この警告は相手ごとに1回だけ出す。")


def normalize_repo(value):
    """OWNER/REPO (lowercase) from OWNER/REPO, HOST/OWNER/REPO, an https URL or an ssh remote."""
    value = re.sub(r"\.git/?$", "", value.strip().rstrip("/"))
    parts = [p for p in re.split(r"[/:]", value) if p]
    return "/".join(parts[-2:]).lower() if len(parts) >= 2 else value.lower()


def target_repo(repo_flag, directory):
    # gh resolves the same way: -R / --repo first, else the checkout's remote.
    if repo_flag:
        return normalize_repo(repo_flag)
    origin = git(directory, "remote", "get-url", "origin")
    return normalize_repo(origin) if origin else ""


def record_issue_search(args, repo):
    session = event.get("session_id")
    if session and option_values(args, "--search", "-S"):
        def record(data):
            now = time.time()
            data[f"{session}\t{repo}"] = now
            for key in [k for k, t in data.items() if not valid_timestamp(t, now) or now - t > 86400]:
                del data[key]

        update_state("issue-search.json", record)


def require_issue_search(repo):
    session = event.get("session_id")
    if env.get("AIDD_DISABLE_ISSUE_SEARCH_GATE") == "1" or not session:
        return
    ttl = env_int("AIDD_ISSUE_SEARCH_TTL_MINUTES", 30) * 60
    last = update_state("issue-search.json", lambda data: data.get(f"{session}\t{repo}"))
    now = time.time()
    if not valid_timestamp(last, now) or now - last > ttl:
        where = f" ({repo})" if repo else ""
        add(denials,
            f"aidd: gh issue create の前に、このセッションで起票先のリポジトリ{where}に対して gh issue list --search '<キーワード>' を実行して重複を確認すること (直近 {ttl // 60} 分以内の検索が無い)。"
            "検索は起票と別のコマンドとして実行する (同じコマンドの中の検索は、起票の判定より後に記録される)。")


def parse_gh(argv):
    """Return (group, action, args, repo flag); gh accepts -R / --repo before the group too."""
    i = 1
    repo = None
    while i < len(argv) and argv[i].startswith("-"):
        if argv[i] in ("-R", "--repo") and i + 1 < len(argv):
            repo = argv[i + 1]
            i += 2
            continue
        if argv[i].startswith("--repo="):
            repo = argv[i][len("--repo="):]
        elif argv[i].startswith("-R") and not argv[i].startswith("--"):
            repo = argv[i][2:]
        i += 1
    if i + 1 >= len(argv):
        return None
    args = argv[i + 2:]
    repos = option_values(args, "--repo", "-R")
    return argv[i], argv[i + 1], args, (repos[-1] if repos else repo)


def require_label(args):
    # Opt-in: a repository without such labels could not file issues at all.
    prefix = env.get("AIDD_REQUIRED_LABEL_PREFIX")
    if not prefix:
        return
    labels = [l.strip() for v in option_values(args, "--label", "-l") for l in v.split(",")]
    if not any(l.startswith(prefix) for l in labels):
        add(denials,
            f"aidd: gh issue create に {prefix} で始まるラベルが無い。issue-priority skill の基準で判定し、"
            f"--label {prefix}... を付けて起票すること (最上位はユーザーに確認してから付ける)。")


def env_list(name, default):
    return [v.strip() for v in (env.get(name) or default).split(",") if v.strip()]


def check_commit_why(directory):
    # Reads the recorded HEAD instead of the command line: a message given as
    # -m "$(cat <<'EOF' ...)" cannot be cut out of the command string reliably.
    if env.get("AIDD_DISABLE_COMMIT_WHY_CHECK") == "1":
        return
    top = git(directory, "rev-parse", "--show-toplevel")
    if not top:
        return
    # Each check runs only where the repository adopts its convention; elsewhere (e.g. a repo
    # that writes Japanese subjects) telling the model to amend would fight the local rule.
    check_body = bool(env.get("AIDD_COMMIT_WHY_CANON")) or has_why_canon(top)
    check_subject = bool(env.get("AIDD_COMMIT_TYPES")) or has_commitlint(top)
    if not check_body and not check_subject:
        return
    out = git(directory, "log", "-1", "--format=%H%x00%P%x00%ct%x00%B", "HEAD")
    if not out or out.count("\0") < 3:
        return
    sha, parents, committed, message = out.split("\0", 3)
    # A failed commit leaves an older HEAD in place, possibly someone else's.
    if len(parents.split()) > 1 or time.time() - int(committed or 0) > 600:
        return
    subject = message.split("\n", 1)[0].strip()
    if subject.startswith(("fixup!", "squash!", "amend!")):
        return
    if not update_state("commit-why.json", lambda data: _mark_judged(data, sha)):
        return
    types = env_list("AIDD_COMMIT_TYPES", "feat,fix,docs,style,refactor,perf,test,build,ci,chore,revert")
    exempt = env_list("AIDD_COMMIT_BODY_EXEMPT_TYPES", "docs,style,chore")
    trailers = {t.lower() for t in env_list(
        "AIDD_COMMIT_IGNORED_TRAILERS",
        "Co-Authored-By,Signed-off-by,Refs,Closes,Fixes,Resolves,Reviewed-by,Change-Id")}
    match = re.match(r"^([A-Za-z0-9-]+)(\([^)]*\))?!?: \S", subject)
    commit_type = match.group(1) if match else None
    problems = []
    # git revert writes Revert "<subject>"; commitlint accepts it too.
    if check_subject and commit_type not in types and not subject.startswith('Revert "'):
        problems.append(f"件名が Conventional Commits 形式 (<type>: <要約>、type は {'/'.join(types)}) でない")
    if check_body and not commit_body(message, trailers) and commit_type not in exempt:
        problems.append("本文 (変更の Why) が無い")
    if problems:
        text = f"aidd: 直前のコミット {sha[:7]} は、{'、'.join(problems)}。"
        if check_body:
            canon = env.get("AIDD_COMMIT_WHY_CANON") or "CLAUDE.md の「コメントの置き場所」"
            text += f"コミットログには Why を書く (正典: {canon})。"
        add(contexts, text + "push 前なら git commit --amend で直し、push 済みなら書き換えずに次のコミットから守ること。")


def has_why_canon(top):
    for name in ("CLAUDE.md", os.path.join(".claude", "CLAUDE.md")):
        try:
            with open(os.path.join(top, name), encoding="utf-8", errors="replace") as f:
                if re.search(r"^#+[ \t]*コメントの置き場所", f.read(), re.M):
                    return True
        except OSError:
            pass
    return False


def has_commitlint(top):
    if glob.glob(os.path.join(top, "commitlint.config.*")) or glob.glob(os.path.join(top, ".commitlintrc*")):
        return True
    try:
        with open(os.path.join(top, "package.json")) as f:
            return "commitlint" in json.load(f)
    except Exception:
        return False


TRAILER = re.compile(r"^[A-Za-z0-9-]+:\s")
# Issue references are trailers without a colon too ("Closes #19"), but only in this form, so
# body prose such as "Fixes the crash ..." stays body.
ISSUE_TRAILER = re.compile(r"^(Closes|Fixes|Resolves|Refs)\s+(#\d+|\S+#\d+|https?://)", re.I)


def commit_body(message, trailers):
    """Body lines, without the listed trailers of the final paragraph (trailers live only there)."""
    paragraphs = [p for p in re.split(r"\n[ \t]*\n", message.split("\n", 1)[1] if "\n" in message else "") if p.strip()]
    lines = [line for p in paragraphs for line in p.split("\n") if line.strip()]
    if not paragraphs:
        return lines
    last = [line for line in paragraphs[-1].split("\n") if line.strip()]
    if not all(TRAILER.match(line) or ISSUE_TRAILER.match(line) for line in last):
        return lines
    kept = [line for line in last if line.split(None, 1)[0].rstrip(":").lower() not in trailers]
    return [line for p in paragraphs[:-1] for line in p.split("\n") if line.strip()] + kept


def _mark_judged(data, sha):
    judged = data.setdefault("judged", {})
    if sha in judged:
        return False
    judged[sha] = time.time()
    for old in sorted(judged, key=judged.get)[:-200]:
        del judged[old]
    return True


# --- files a commit takes: the learnings ledger, home paths and local temp paths -------------
# One listing of every file a commit in this command can take feeds every check: the ledger
# (docs/superpowers/specs/2026-11-22-learnings-ledger-design.md), this machine's home path in any
# file (#254), and in the files aidd writes, local temp paths and any user's home (#255).
# Whatever cannot be listed or read in time is denied, never passed.
#
# Commits are made by git commit, by the --continue of cherry-pick / revert / merge / rebase / am
# (they commit the index), and by git am from patch files. Starting cherry-pick / revert / merge /
# rebase is not judged: git refuses a dirty index, and the commits they replay were checked when
# they were made. A git alias is expanded first, and sh -c / eval strings are parsed as commands.
LEDGER_DIR = ".aidd/learnings"
COMMIT_CHECKS = "コミットに入るファイルの検査 (ホームディレクトリやローカルの一時ディレクトリのパス・知見の台帳)"
# #260: the hook reads the command without running it, so a directory built from $VAR, $(...),
# backquotes, ~user, globs or braces is not the one git will use; listing it would fail with a
# reason that hides the cause. Fail-closed is kept: passing only these would open git -C "$HOME/..".
UNRESOLVED_DIR = ("aidd: git add / git commit を実行するディレクトリ (git -C の値か cd の先) に変数・コマンド置換・~名前・ワイルドカード・ブレース展開"
                  " ($・バッククォート・~user・*・{a,b}) があり、hook はそれを展開できないため、" + COMMIT_CHECKS + "ができず git commit を拒否した"
                  " (検査せずに通さない)。パスを書き下すか、別のコマンドで先にそのディレクトリへ cd してから、変数を使わずに git commit を実行すること。")
UNRESOLVED_PATH = ("aidd: git add / git commit / git am に渡したパスに変数・コマンド置換・~名前・ブレース展開 ($・バッククォート・~user・{a,b}、git am ではワイルドカードも) があり、"
                   "hook はそれを展開できないため、" + COMMIT_CHECKS + "ができず git commit を拒否した (検査せずに通さない)。パスを書き下して実行すること。")
COMMIT_REDIRECTED = ("aidd: GIT_DIR・GIT_WORK_TREE・GIT_INDEX_FILE などの環境変数か --git-dir / --work-tree で、コミットするリポジトリかインデックスを"
                     "ディレクトリとは別に指定しているため、" + COMMIT_CHECKS + "ができず git commit を拒否した (検査せずに通さない)。"
                     "指定を外し、そのリポジトリに cd してから git commit を実行すること。")
COMMIT_HIDDEN = {
    "xargs": ("aidd: xargs で実行する git add / git commit は、xargs が標準入力から足す引数 (パス) が hook から見えないため、" + COMMIT_CHECKS
              + "ができず git commit を拒否した (検査せずに通さない)。パスを名指しした git add と git commit に書き直すこと。"),
    "nested": ("aidd: 入れ子が深すぎる sh -c / eval / git のエイリアスの中の git add / git commit は、hook が読み切れないため、" + COMMIT_CHECKS
               + "ができず git commit を拒否した (検査せずに通さない)。入れ子を減らして実行すること。"),
    "env": ("aidd: env -C / -S の後ろの git add / git commit は、実行するディレクトリかコマンドが hook から見えないため、" + COMMIT_CHECKS
            + "ができず git commit を拒否した (検査せずに通さない)。env -C / -S を使わずに書き直すこと。"),
    "stdin": ("aidd: パッチを標準入力から読む git am は、パッチの中身が hook から見えないため、" + COMMIT_CHECKS
              + "ができず拒否した (検査せずに通さない)。パッチのファイルを名指しして git am <file> を実行すること。"),
}
COMMIT_INTERACTIVE = ("aidd: --pathspec-from-file・git add -p / -i / -e・git commit -p / --interactive は、ステージするファイルをファイルか利用者の操作で決めるため"
                      " hook から列挙できず、" + COMMIT_CHECKS + "ができないので git commit を拒否した (検査せずに通さない)。git add <path>... でパスを名指しするか、"
                      "ステージを別のコマンドで済ませてから git commit を単独で実行すること。")
COMMIT_NO_REPO = ("aidd: git add / git commit を実行するディレクトリをリポジトリとして特定できない (git rev-parse --show-toplevel が失敗した) ため、"
                  + COMMIT_CHECKS + "ができず git commit を拒否した (検査せずに通さない)。ディレクトリが存在してリポジトリの中にあるかを確かめること。")
COMMIT_UNLISTED = ("aidd: コミットに入るファイルを git で列挙できなかったため、" + COMMIT_CHECKS + "ができず git commit を拒否した (検査せずに通さない)。"
                   "git status で git が動くか、git add / git commit に渡したパスが正しいかを確かめること。")
COMMIT_FAILED = ("aidd: " + COMMIT_CHECKS + "が途中で失敗したか時間内に終わらなかったため git commit を拒否した (検査せずに通さない)。"
                 "git diff --cached で、コミットに入るファイルを確かめ、コミットを小さく分けること。")
LEDGER_DENY = ("aidd: 知見の台帳 (.aidd/learnings/) のファイルが検査 (scripts/learnings.py) に通らないため git commit を拒否した。"
               "伏せ字にせず該当する記述を書き直してステージし直すか、git restore --staged <file> で外すこと。")
LEDGER_UNCHECKED = ("aidd: 知見の台帳 (.aidd/learnings/) のファイルを含むコミットだが、検査スクリプト scripts/learnings.py を"
                    "読み込めないため拒否した (検査せずに通さない)。aidd の導入を /aidd:doctor で確かめること。")
LEDGER_FAILED = ("aidd: 知見の台帳 (.aidd/learnings/) の検査が途中で失敗したため git commit を拒否した (検査せずに通さない)。"
                 "git diff --cached --name-only -- .aidd/learnings/ で対象を確かめ、python3 -I <aidd>/scripts/learnings.py check <file> を実行すること。")
LEDGER_PATCH = ("aidd: git am のパッチが知見の台帳 (.aidd/learnings/) のファイルを変えるため拒否した (パッチの中の台帳は検査できない)。"
                "台帳のファイルはパッチを使わずに書いてステージし、git commit すること。")
HOME_DENY = ("aidd: コミットに入るファイルに、このマシンのホームディレクトリのパス (ユーザー名を含む) があるため git commit を拒否した。"
             "公開リポジトリではユーザー名が公開される。該当する行を ~・<USER>・リポジトリからの相対パスに書き換えてステージし直すこと。")
# #255: aidd writes these into consumer repositories (design-doc, adr, test-perspectives, reqd's
# requirements, run records). A local path there tells nothing to a reader and publishes the
# machine's layout and user names. Not learnings.py's absolute-path rule: design docs cite routes
# (/api/v1/users) and system paths (/usr/bin/env) that it rejects.
LOCAL_TARGETS = (".aidd/", "docs/design/", "docs/adr/", "docs/test-perspectives/", "docs/requirements/")
# macOS temp dirs, Claude Code's temp dir, and any user's macOS / Windows home (also with a JSON
# escaped backslash). A name character must follow Users, so <USER>, $USER and ~ pass; case matters
# (/users/1 is a route).
LOCAL_PATH = (rb"(?<![A-Za-z0-9_.~-])(?:/private/(?:tmp|var)/|/var/folders/|/tmp/claude-|/Users/[A-Za-z0-9._-]"
              rb"|[A-Za-z]:(?:\\{1,2}|/)Users(?:\\{1,2}|/)[A-Za-z0-9._-])")
LOCAL_LONGEST = 24
LOCAL_DENY = ("aidd: aidd が書く文書と記録 (.aidd/・docs/design/・docs/adr/・docs/test-perspectives/・docs/requirements/) に、ローカルの一時ディレクトリかユーザーのホームの絶対パス"
              " (/private/tmp/・/private/var/・/var/folders/・/tmp/claude-・/Users/<名前>・C:\\Users\\<名前>) があるため git commit を拒否した。"
              "公開すると手元の環境とユーザー名が分かる。リポジトリからの相対パスか、~・<USER>・<tmp> などの伏せ字に書き換えてステージし直すこと。")
LIST_LIMIT = 20
CHUNK = 1024 * 1024
COMMIT_SECONDS = 20.0
# Only this machine's own $HOME (and its realpath) and Claude Code's temp dir form of it
# (-Users-<name>-...) are matched, so other users' home paths in a consumer's code pass.
# A name goes on with any byte but a separator (another user's /Users/alice@x or /Users/aliceあ is
# not this home), so a form matches only before a separator or at the end; the temp dir form also
# before "-", which separates its components.
HOME_SEPARATORS = rb"/\s\x22\x27\x60\x28\x29\x5b\x5d\x7b\x7d,;:<>|\x5c="
HOME_PATH_END = rb"(?=[" + HOME_SEPARATORS + rb"]|\Z)"
HOME_TEMP_END = rb"(?=[-" + HOME_SEPARATORS + rb"]|\Z)"
ENV_REDIRECTED = any(env.get(v) for v in GIT_LOCATION_VARS)
UNLISTED_ADD = {"p", "i", "e"}  # git add: patch, interactive, edit
UNLISTED_COMMIT = {"p"}  # git commit: patch (its -i is --include, which names paths)
UNLISTED_LONG = {"--pathspec-from-file", "--patch", "--interactive", "--edit"}
# A pathspec the shell still expands; globs are left to git, which matches them itself.
PATH_UNEXPANDED = re.compile("[$\x60]|\\{[^}]*(,|\\.\\.)[^}]*\\}")
CONTINUING = {"cherry-pick", "revert", "merge", "rebase", "am"}
AM_LONG_VALUES = ("--directory", "--exclude", "--include", "--whitespace", "--patch-format", "--quoted-cr", "--empty")
AM_CONTROL = {"--abort", "--skip", "--quit", "--show-current-patch", "--allow-empty", "--retry"}


class CommitCheckFailed(Exception):
    pass


def commit_call(argv, parsed):
    """{dir, sub, args, problem} for a git add (sub "add"), a command that commits the index or
    named paths (sub "commit") or git am with patch files (sub "am"); None for anything else.
    problem is the reason the call cannot be checked at all, or None."""
    sub, args = parsed["sub"], parsed["args"]
    if sub in ("add", "commit"):
        shorts, longs, positionals = scan(args, *(ADD_OPTIONS if sub == "add" else COMMIT_OPTIONS))
    elif sub in CONTINUING and ("--continue" in args or (sub == "am" and {"--resolved", "-r"} & set(args))):
        sub, args, shorts, longs, positionals = "commit", [], set(), set(), []
    elif sub == "am":
        shorts, longs, positionals = scan(args, "", AM_LONG_VALUES, "pCS")
        if longs & AM_CONTROL:
            return None
    else:
        return None
    specs = [p for p in positionals if p != "--"]
    problem = None
    if ENV_REDIRECTED or argv.redirected or any(o.split("=", 1)[0] in ("--git-dir", "--work-tree") for o in parsed["options"]):
        problem = COMMIT_REDIRECTED
    elif parsed["unresolved"] is not None:
        problem = UNRESOLVED_DIR
    elif argv.hidden:
        problem = COMMIT_HIDDEN[argv.hidden]
    elif any((UNEXPANDED if sub == "am" else PATH_UNEXPANDED).search(p) or os.path.expanduser(p).startswith("~")
             for p in specs):
        problem = UNRESOLVED_PATH  # git add / commit match globs themselves; for git am the shell expands them
    elif sub == "am" and (not specs or "-" in specs):
        problem = COMMIT_HIDDEN["stdin"]
    elif sub != "am" and (UNLISTED_LONG & longs - ({"--edit"} if sub == "commit" else set())
                          or (sub == "add" and UNLISTED_ADD & shorts) or (sub == "commit" and UNLISTED_COMMIT & shorts)):
        problem = COMMIT_INTERACTIVE
    return {"dir": parsed["dir"], "sub": sub, "args": specs if sub == "am" else args, "problem": problem}


def git_bytes(directory, *args, timeout=10):
    """git output as bytes, untouched (no strip, no decoding): ledger files are checked byte for byte."""
    try:
        result = subprocess.run(["git", "-C", directory, *args], capture_output=True, timeout=timeout)
    except Exception:
        return None
    return result.stdout if result.returncode == 0 else None


def load_learnings():
    try:
        import importlib.util
        sys.dont_write_bytecode = True  # no __pycache__ in the plugin: hooks write only under ~/.claude/aidd/
        spec = importlib.util.spec_from_file_location("aidd_learnings", LEARNINGS_SCRIPT)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        needed = ("check_document", "display_name")
        return module if all(callable(getattr(module, n, None)) for n in needed) else None
    except Exception:
        return None


def home_pattern():
    """(bytes regex source, longest form length) for this user's home path forms, or None when
    HOME is unset, / or one level deep (/root): such a home holds no personal name."""
    home = env.get("HOME", "")
    forms = {}
    for value in {home, os.path.realpath(home) if home else ""}:
        value = value.rstrip("/")
        if not value.startswith("/") or value.count("/") < 2:
            continue
        # A path form ends at a character a name cannot continue with; the temp dir form
        # (/ and . become -) goes on with "-" before the next component.
        encoded = re.sub(r"[^A-Za-z0-9]", "-", value)
        forms[re.escape(os.fsencode(value)) + HOME_PATH_END] = len(os.fsencode(value))
        forms[re.escape(os.fsencode(encoded)) + HOME_TEMP_END] = len(os.fsencode(encoded))
    if not forms:
        return None
    return b"|".join(sorted(forms, key=len, reverse=True)), max(forms.values())


def path_pattern(home, local):
    """(regex with the groups home / local, overlap) for the forms that apply, or None."""
    parts, longest = [], 0
    if home:
        parts.append(b"(?P<home>(?i:" + home[0] + b"))")
        longest = home[1]
    if local:
        parts.append(b"(?P<local>" + LOCAL_PATH + b")")
        longest = max(longest, LOCAL_LONGEST)
    return (re.compile(b"|".join(parts)), longest + 1) if parts else None


def nul_names(out):
    return [n for n in os.fsdecode(out).split("\0") if n]


def remaining(deadline):
    left = deadline - time.monotonic()
    if left <= 0:
        raise CommitCheckFailed("out of time")
    return min(10.0, left)


def raw_paths(top, deadline, *args):
    """Paths from git diff --raw -z, without gitlinks (mode 160000: the content is another
    repository). T (a type change) counts: a link replaced by a file brings new content."""
    out = git_bytes(top, "diff", *args, "--raw", "-z", "--no-abbrev", "--diff-filter=ACMRT", timeout=remaining(deadline))
    if out is None:
        return None
    tokens, paths, i = os.fsdecode(out).split("\0"), [], 0
    while i < len(tokens) and tokens[i]:
        meta = tokens[i].split()
        i += 3 if meta[-1][:1] in ("R", "C") else 2
        if meta[1] != "160000":
            paths.append(tokens[i - 1])
    return paths


def commit_candidates(top, calls, deadline):
    """[(name, where)] of every file the commits in this command can take from the index or the
    work tree, or None when they cannot be listed. Files that git add / git commit will stage are
    read from the working tree, limited to those that differ from the index (or are untracked):
    an unchanged file adds nothing."""
    staged = raw_paths(top, deadline, "--cached")
    changed = raw_paths(top, deadline)
    if staged is None or changed is None:
        return None
    entries = {(name, "staged") for name in staged}
    changed = set(changed)
    for call in calls:
        sub, args = call["sub"], call["args"]
        if sub == "am":
            continue
        shorts, longs, positionals = scan(args, *(ADD_OPTIONS if sub == "add" else COMMIT_OPTIONS))
        specs = [p for p in positionals if p != "--"]
        forced = sub == "add" and ("f" in shorts or "--force" in longs)
        exclude = [] if forced else ["--exclude-standard"]
        if specs:
            out = git_bytes(call["dir"], "ls-files", "-z", "--full-name", "--cached", "--others", *exclude, "--", *specs,
                            timeout=remaining(deadline))
            others = git_bytes(top, "ls-files", "-z", "--others", *exclude, timeout=remaining(deadline))
            if out is None or others is None:
                return None
            pending = changed | set(nul_names(others))
            names = [n for n in nul_names(out) if n in pending]
        elif sub == "commit" and ("a" in shorts or "--all" in longs):
            names = sorted(changed)
        elif sub == "add" and ({"A", "u"} & shorts or {"--all", "--update", "--no-ignore-removal"} & longs):
            names = sorted(changed)
            if not ("u" in shorts or "--update" in longs):
                others = git_bytes(top, "ls-files", "-z", "--others", *exclude, timeout=remaining(deadline))
                if others is None:
                    return None
                names += nul_names(others)
        else:
            continue
        entries.update((name, "working tree") for name in names)
    return sorted(entries)


def staged_blobs(top, names, deadline):
    """{name: bytes} of the index versions, read in one git cat-file --batch."""
    if not names:
        return {}
    request = b"".join(b":" + os.fsencode(n) + b"\n" for n in names)
    result = subprocess.run(["git", "-C", top, "cat-file", "--batch"], input=request, capture_output=True,
                            timeout=max(1.0, deadline - time.monotonic()))
    if result.returncode != 0:
        raise CommitCheckFailed("git cat-file --batch failed")
    out, blobs, pos = result.stdout, {}, 0
    for name in names:
        end = out.index(b"\n", pos)
        header = out[pos:end].split(b" ")
        pos = end + 1
        if len(header) != 3:
            raise CommitCheckFailed("unreadable git cat-file --batch reply")
        size = int(header[2])
        blobs[name] = out[pos:pos + size]
        pos += size + 1
    return blobs


def staged_bytes(top, name, blobs, deadline):
    raw = blobs.get(name)
    if raw is None:
        raw = git_bytes(top, "cat-file", "blob", ":" + name, timeout=remaining(deadline))
    if raw is None:
        raise CommitCheckFailed("unreadable staged file")
    return raw


def in_time(deadline):
    if time.monotonic() > deadline:
        raise CommitCheckFailed("out of time")


def matching_lines(pattern, overlap, chunks, deadline):
    """{group: line numbers} of matches in a stream of byte chunks. A match may span two chunks,
    and one that ends at a chunk end waits for the next chunk: the byte after it decides whether
    the name goes on (overlap is longer than any match, so the next window holds it whole)."""
    lines, carry, carry_line = {}, b"", 1
    chunks = iter(chunks)
    chunk = next(chunks, None)
    while chunk is not None:
        in_time(deadline)
        following = next(chunks, None)
        data = carry + chunk
        for m in pattern.finditer(data):
            if following is not None and m.end() == len(data):
                continue
            lines.setdefault(m.lastgroup, set()).add(carry_line + data.count(b"\n", 0, m.start()))
        keep = data[-overlap:] if len(data) > overlap else data
        carry_line += data.count(b"\n", 0, len(data) - len(keep))
        carry, chunk = keep, following
    return lines


def blob_chunks(raw):
    for i in range(0, len(raw), CHUNK):
        yield raw[i:i + CHUNK]


def file_chunks(path):
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(CHUNK), b""):
            yield chunk


def hit_line(name, lines, where):
    shown = re.sub(r"[\x00-\x1f\x7f]", "?", name)
    lines = sorted(lines)
    return f"{shown}:{','.join(map(str, lines[:10]))}{' ...' if len(lines) > 10 else ''} ({where})"


def deny_hits(reason, hits):
    if hits:
        more = f"\n... ほか {len(hits) - LIST_LIMIT} ファイル" if len(hits) > LIST_LIMIT else ""
        add(denials, reason + "\n" + "\n".join(hits[:LIST_LIMIT]) + more)


LEDGER_MODULE = []  # loaded once, on the first ledger file


def check_ledger(top, entries, blobs, deadline):
    """The staged version and the working-tree version of a ledger file are both checked: either
    may be what the commit takes."""
    documents = []
    for name, where in entries:
        if not name.startswith(LEDGER_DIR + "/"):
            continue
        if where == "staged":
            documents.append((name, where, staged_bytes(top, name, blobs, deadline)))
            continue
        path = os.path.join(top, name)
        if os.path.isdir(path):
            continue
        try:
            with open(path, "rb") as f:
                documents.append((name, where, f.read(8192)))
        except FileNotFoundError:
            continue  # staging a deletion leaks nothing
        except OSError:
            documents.append((name, where, None))
    if not documents:
        return
    if not LEDGER_MODULE:
        LEDGER_MODULE.append(load_learnings())
    module = LEDGER_MODULE[0]
    if not module:
        add(denials, LEDGER_UNCHECKED)
        return
    problems = []
    for name, where, raw in documents:
        errors = module.check_document(name, raw) if raw is not None else ["could not read the file"]
        if errors:
            problems.append(f"{module.display_name(name)} ({where}): " + "; ".join(errors))
    if problems:
        add(denials, LEDGER_DENY + "\n" + "\n".join(problems))


def check_paths(top, entries, blobs, deadline):
    """Every file the commit can take is read in full. A symbolic link is checked by its target
    text, which is what git stores; submodules and directories are skipped. Reasons name
    file:line only, never the matched text."""
    home = home_pattern()
    patterns = {local: path_pattern(home, local) for local in (False, True)}
    hits = {"home": [], "local": []}
    for name, where in entries:
        found = patterns[name.startswith(LOCAL_TARGETS)]
        if found is None:
            continue
        if where == "staged":
            chunks = blob_chunks(staged_bytes(top, name, blobs, deadline))
        else:
            path = os.path.join(top, name)
            if os.path.islink(path):
                chunks = [os.fsencode(os.readlink(path))]  # git stores the link text, not the target
            elif os.path.isdir(path):
                continue  # a nested repository or a submodule: its files are not this commit's
            elif not os.path.lexists(path):
                continue  # a deletion leaks nothing
            else:
                chunks = file_chunks(path)
        in_time(deadline)
        for kind, lines in matching_lines(found[0], found[1], chunks, deadline).items():
            hits[kind].append(hit_line(name, lines, where))
    in_time(deadline)
    deny_hits(HOME_DENY, hits["home"])
    deny_hits(LOCAL_DENY, hits["local"])


def check_patches(call, deadline):
    """git am takes its files from the patches it names: they are read whole. Local paths count
    in a patch that changes a file aidd writes."""
    home = home_pattern()
    targets = b"|".join(re.escape(t.encode()) for t in LOCAL_TARGETS)
    hits = {"home": [], "local": []}
    for name in call["args"]:
        path = os.path.join(call["dir"], os.path.expanduser(name))
        try:
            with open(path, "rb") as f:
                data = f.read()
        except FileNotFoundError:
            continue  # git am fails on it and commits nothing
        except OSError:
            raise CommitCheckFailed("unreadable patch")
        if re.search(rb"^(?:\+\+\+|---) (?:[ab]/)?" + re.escape(LEDGER_DIR.encode()) + rb"/", data, re.M):
            add(denials, LEDGER_PATCH)
        found = path_pattern(home, re.search(rb"^\+\+\+ (?:b/)?(?:" + targets + rb")", data, re.M))
        if found:
            for kind, lines in matching_lines(found[0], found[1], [data], deadline).items():
                hits[kind].append(hit_line(name, lines, "patch"))
    deny_hits(HOME_DENY, hits["home"])
    deny_hits(LOCAL_DENY, hits["local"])


def check_commit_files(calls):
    """calls: commit_call() of each git add and commit in this command, in order. A git add after
    the last commit stages nothing that commit takes."""
    last = max(i for i, call in enumerate(calls) if call["sub"] != "add")
    calls = calls[:last + 1]
    problem = next((call["problem"] for call in calls if call["problem"]), None)
    if problem:
        add(denials, problem)
        return
    deadline = time.monotonic() + COMMIT_SECONDS
    tops = {}
    for call in calls:
        out = git_bytes(call["dir"], "rev-parse", "--show-toplevel", timeout=remaining(deadline))
        top = os.fsdecode(out).strip() if out else ""
        if not top:
            add(denials, COMMIT_NO_REPO)
            return
        tops.setdefault(top, []).append(call)
    for top, group in tops.items():
        if all(call["sub"] == "add" for call in group):
            continue
        entries = commit_candidates(top, group, deadline)
        if entries is None:
            add(denials, COMMIT_UNLISTED)
            continue
        in_time(deadline)
        blobs = staged_blobs(top, [n for n, where in entries if where == "staged" and "\n" not in n], deadline)
        try:
            check_ledger(top, entries, blobs, deadline)
        except Exception:  # RecursionError and anything else: deny, and keep the other verdicts
            add(denials, LEDGER_FAILED)
        check_paths(top, entries, blobs, deadline)
        for call in group:
            if call["sub"] == "am":
                check_patches(call, deadline)


JAPANESE_NUDGE = "aidd: GitHub issue/PR のタイトルと本文は日本語で書くこと (コード識別子・コマンド・コミットメッセージは英語のまま)。既に日本語なら変更不要。"
WHOLE_COMMAND_NOTE = "aidd: 拒否したので、このコマンドはつないだ他の操作も含めて何も実行されていない (前半で作るはずのファイルなども無い)。拒否の理由を解消してから、必要な操作をすべてやり直すこと。"
PUSH_NUDGE = "aidd: push したブランチに open PR がある場合 (gh pr view で確認)、追加コミットが PR の範囲・内容を変えたなら gh pr edit でタイトルと概要を最新化すること (日本語)。変えていなければ何もしない。"

# #198: the language nudge is advice, so it stays quiet only when every given title and body is
# readable and holds kana or kanji (one character is enough: identifiers and commands stay in
# English). Anything unreadable keeps it. A body file is read only by a hook run with no denial,
# because a stat, open or read that hangs (an unresponsive mount) loses the whole reply. That keeps
# denials; the other notices of such a run are still lost (accepted: rare, and only advice).
JAPANESE_CHARS = re.compile(r"[぀-ヿ一-鿿]")
BODY_FILE_LIMIT = 3
BODY_READ_BYTES = 64 * 1024
BODY_READ_SECONDS = 1.0
SUBSTITUTION = re.compile(r"\$\(|\x60|\$\{")  # \x60: a literal backquote breaks the bash $(...) around this code
HEREDOC_SUBSTITUTION = re.compile(r"\$\(\s*cat\s+" + HEREDOC.pattern + r"\s*\)")
HEREDOC_BODIES = scan_heredocs(command)[1]


def text_is_japanese(value):
    # The heredoc body was stripped before tokenizing: "$(cat <<'EOF' ... EOF)" left only
    # "$(cat <<'EOF'\n)". Judge every body under that delimiter (one may be a commit message).
    # An unquoted delimiter expands its body, so a substitution there is unresolved too.
    delimiters = [m.group(2) for m in HEREDOC_SUBSTITUTION.finditer(value)]
    if delimiters:
        if SUBSTITUTION.search(HEREDOC_SUBSTITUTION.sub("", value)):
            return False
        bodies = [(quoted, body) for name, quoted, body in HEREDOC_BODIES if name in delimiters]
        found = {name for name, _, _ in HEREDOC_BODIES}
        return all(d in found for d in delimiters) and all(
            JAPANESE_CHARS.search(body) and (quoted or not SUBSTITUTION.search(body)) for quoted, body in bodies)
    return not SUBSTITUTION.search(value) and bool(JAPANESE_CHARS.search(value))


GH_TEXT_OPTIONS = {"--title": "titles", "-t": "titles", "--body": "bodies", "-b": "bodies",
                   "--body-file": "files", "-F": "files"}


# The other options of gh pr/issue create/edit: those that take a value and those that do not.
GH_VALUE_OPTIONS = {"--base", "-B", "--head", "-H", "--label", "-l", "--assignee", "-a", "--reviewer", "-r",
                    "--milestone", "-m", "--project", "-p", "--repo", "-R", "--template", "-T", "--recover",
                    "--add-label", "--remove-label", "--add-assignee", "--remove-assignee", "--add-reviewer",
                    "--remove-reviewer", "--add-project", "--remove-project"}
GH_FLAG_OPTIONS = {"--draft", "-d", "--fill", "-f", "--fill-first", "--fill-verbose", "--web", "-w", "--editor",
                   "-e", "--no-maintainer-edit", "--dry-run", "--remove-milestone"}


def gh_text_options(args):
    """The title, body and body-file values, or None when they cannot be told apart. Options are read in
    order and a value is never read as an option (--title "-bX" and --label "-bX" hold no body). An
    option not listed above, or short flags joined together (-dw), may take the next word as its value,
    so the rest cannot be read: None, and the nudge stays."""
    found = {"titles": [], "bodies": [], "files": []}
    i = 0
    while i < len(args):
        arg = args[i]
        if arg == "--":
            break
        if not arg.startswith("-") or arg == "-":
            i += 1
            continue
        name, sep, attached = arg.partition("=") if arg.startswith("--") else (arg[:2], "", arg[2:])
        kind = GH_TEXT_OPTIONS.get(name)
        if kind and (sep or attached):
            found[kind].append(attached)
        elif kind and i + 1 < len(args):
            found[kind].append(args[i + 1])
            i += 1
        elif kind:
            return None
        elif name in GH_VALUE_OPTIONS:
            i += 0 if (sep or attached) else 1
        elif name not in GH_FLAG_OPTIONS or attached:
            return None
        i += 1
    return found["titles"], found["bodies"], found["files"]


def body_file_is_japanese(value, directory, deadline):
    # A path the shell may still expand ($VAR, ${...}, $(...), backquotes, globs) names another file.
    if value == "-" or re.search(r"[$\x60*?\[]", value) or time.monotonic() > deadline:
        return False
    path = os.path.join(directory, os.path.expanduser(value))
    try:
        # stat first: opening a device has side effects; fstat again in case the path changed.
        if not stat.S_ISREG(os.stat(path).st_mode):
            return False
        fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK | os.O_NOCTTY | getattr(os, "O_CLOEXEC", 0))
        try:
            if not stat.S_ISREG(os.fstat(fd).st_mode):
                return False
            data = b""
            while len(data) < BODY_READ_BYTES:
                if time.monotonic() > deadline:
                    return False
                chunk = os.read(fd, BODY_READ_BYTES - len(data))
                if not chunk:
                    break
                data += chunk
        finally:
            os.close(fd)
    except (OSError, ValueError):
        return False
    return bool(JAPANESE_CHARS.search(data.decode("utf-8", "replace")))


def japanese_nudge_needed(action, args, directory):
    options = gh_text_options(args)
    if options is None:
        return True
    titles, bodies, files = options
    texts = titles + bodies
    if action == "create" and not (titles and len(texts) + len(files) > len(titles)):
        return True
    if not (texts or files) or denials or len(files) > BODY_FILE_LIMIT:
        return True
    if not all(text_is_japanese(v) for v in texts):
        return True
    deadline = time.monotonic() + BODY_READ_SECONDS
    return not all(body_file_is_japanese(f, directory, deadline) for f in files)


commit_calls = []
language_checks = []
pending_adds = []  # (top, paths) of each git add seen so far in this command (#197)
# Subcommands git runs itself: an alias cannot shadow them, so they need no lookup.
GIT_BUILTINS = {"add", "am", "apply", "bisect", "blame", "branch", "cat-file", "checkout", "cherry-pick", "clean",
                "clone", "commit", "config", "describe", "diff", "fetch", "for-each-ref", "format-patch", "gc",
                "grep", "init", "log", "ls-files", "ls-remote", "merge", "merge-base", "mv", "notes", "pull", "push",
                "rebase", "reflog", "remote", "reset", "restore", "rev-list", "rev-parse", "revert", "rm", "show",
                "sparse-checkout", "stash", "status", "submodule", "switch", "symbolic-ref", "tag", "worktree"}


def git_alias(parsed):
    """The value of alias.<sub> (from git -c or the configuration), or None."""
    sub = parsed["sub"]
    if sub in GIT_BUILTINS or not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", sub):
        return None
    options, value = parsed["options"], None
    for i, option in enumerate(options[:-1]):
        name, _, given = options[i + 1].partition("=")
        if option == "-c" and name.lower() == f"alias.{sub.lower()}":
            value = given
    if value is not None:
        return value
    # A directory that does not exist (yet, or unexpanded) still sees the global aliases from here.
    where = parsed["dir"] if os.path.isdir(parsed["dir"]) else base_dir
    return git(where, "config", "--get", f"alias.{sub}")


def dispatch_git(argv, directory, unresolved, depth):
    parsed = parse_git(argv, directory, unresolved)
    if not parsed:
        return
    alias = git_alias(parsed)
    if alias:
        if depth >= MAX_DEPTH:
            return  # git itself stops an alias loop
        if alias.startswith("!"):
            # git runs a shell alias from the top of the work tree, the arguments appended.
            top = git(parsed["dir"], "rev-parse", "--show-toplevel") or parsed["dir"]
            script = alias[1:] + "".join(" " + shlex.quote(a) for a in parsed["args"])
            inner = split_commands(script, depth + 1, argv.redirected, argv.hidden)
            for found in simple_commands(inner, top, parsed["unresolved"]):
                dispatch(*found, depth + 1)
            return
        try:
            words = shlex.split(alias)
        except ValueError:
            return
        expanded = Command(["git", *parsed["options"], *words, *parsed["args"]], argv.redirected, argv.hidden)
        dispatch_git(expanded, directory, unresolved, depth + 1)
        return
    sub, args = parsed["sub"], parsed["args"]
    if hook_event == "PreToolUse" and sub not in GIT_BUILTINS and (
            parsed["unresolved"] is not None or not os.path.isdir(parsed["dir"])):
        # A repository alias there is unknown: it may commit. (Not a builtin, not a global alias.)
        problem = UNRESOLVED_DIR if parsed["unresolved"] is not None else COMMIT_NO_REPO
        commit_calls.append({"dir": parsed["dir"], "sub": "commit", "args": [], "problem": problem})
    if hook_event == "PreToolUse":
        deny_unsafe_git(sub, args, parsed["dir"])
        warn_shared_main_tree(parsed["dir"])
        if sub == "commit":
            remind_test_perspectives(parsed["dir"], pending_adds)
        elif sub == "add":
            pending_adds.append(added_paths(parsed["options"], args, parsed["dir"]))
        call = commit_call(argv, parsed)
        if call:
            commit_calls.append(call)
    elif hook_event == "PostToolUse" and sub == "push":
        add(contexts, PUSH_NUDGE)
    elif hook_event in ("PostToolUse", "PostToolUseFailure") and sub == "commit":
        # A command that exits non-zero (git commit && git push, push rejected) arrives as
        # PostToolUseFailure even though its commit landed.
        check_commit_why(parsed["dir"])


def dispatch(argv, directory, unresolved, depth=0):
    program = os.path.basename(argv[0])
    if program == "git":
        dispatch_git(argv, directory, unresolved, depth)
    elif program == "gh":
        parsed = parse_gh(argv)
        if not parsed:
            return
        group, action, args, repo_flag = parsed
        if hook_event != "PreToolUse":
            if hook_event == "PostToolUse" and group == "issue" and action == "list":
                record_issue_search(args, target_repo(repo_flag, directory))
            return
        if group in ("pr", "issue") and action in ("create", "edit"):
            language_checks.append((action, args, directory))
        if group == "pr" and action == "create":
            warn_review_before_pr(args, directory)
        if group == "issue" and action == "create":
            require_issue_search(target_repo(repo_flag, directory))
            require_label(args)


COMMANDS = split_commands(command)
for found in simple_commands(COMMANDS):
    dispatch(*found)

if any(call["sub"] != "add" for call in commit_calls):
    try:
        check_commit_files(commit_calls)
    except Exception:  # deny, and keep the other verdicts
        add(denials, COMMIT_FAILED)

# Last, once every denial is known (see JAPANESE_CHARS). Exceptions keep the nudge.
for action, args, directory in language_checks:
    try:
        needed = japanese_nudge_needed(action, args, directory)
    except Exception:
        needed = True
    if needed:
        add(contexts, JAPANESE_NUDGE)

if denials or contexts:
    output = {"hookEventName": hook_event}
    if denials and hook_event == "PreToolUse":
        output["permissionDecision"] = "deny"
        # Reflux #219: a denial stops the whole command, earlier operations included.
        output["permissionDecisionReason"] = "\n".join(
            denials + ([WHOLE_COMMAND_NOTE] if leaf_count(COMMANDS) > 1 else []))
    if contexts:
        output["additionalContext"] = "\n".join(contexts)
    text = json.dumps({"hookSpecificOutput": output}, ensure_ascii=False)
    try:
        text.encode("utf-8")
    except UnicodeEncodeError:
        # A lone surrogate left in the text (an undecodable environment value) has no UTF-8 form:
        # printing it fails or writes a stray byte. Escaped, the verdict survives.
        text = json.dumps({"hookSpecificOutput": output})
    print(text)
PYEOF
)

# The ledger check (scripts/learnings.py) sits two levels up, beside the other plugin scripts.
learnings_script="$(cd "$(dirname "$0")/../.." 2>/dev/null && pwd)/scripts/learnings.py"
# -X utf8: harnesses speak UTF-8. Under a non-UTF-8 locale, python would decode this code and
# its input by the locale and fail to print a Japanese verdict, losing it (#184).
printf '%s' "$input" | python3 -I -X utf8 -c "$PY_CODE" "$learnings_script" 2>/dev/null

exit 0
