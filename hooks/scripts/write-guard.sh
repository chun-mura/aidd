#!/bin/bash
# Write/Edit/NotebookEdit guard for new files: names sandboxed commands usually cannot read back.
# The check concerns a file that does not exist yet, so an existing target (or a non-matching
# path) exits with no output.
# No `if` filter in hooks.json on purpose: the check matches file names at any location, which
# one permission rule per handler cannot express.
input=$(cat)

PY_CODE=$(cat <<'PYEOF'
import fnmatch, json, os, re, sys

# Claude Code has no built-in sandbox read-deny list (sandbox.filesystem.denyRead defaults to
# unset), so these are the names commonly put in denyRead / Read() deny rules. A file created
# under one of them cannot be read back by sandboxed commands (git add, tests, cat).
# Patterns use the sandbox path syntax; see patterns_for() for how each form is resolved.
DEFAULT_UNREADABLE = [
    ".env", ".env.*", "*.env",
    "*.pem", "*.key", "*.p12", "*.pfx", "*.jks", "*.keystore",
    "id_rsa*", "id_dsa*", "id_ecdsa*", "id_ed25519*", "authorized_keys", "known_hosts",
    "*credential*", "*secret*", "*token*.json", "*token*.txt",
    ".npmrc", ".pypirc", ".netrc", "*htpasswd*", "*kubeconfig*",
    "*service_account*.json", "*serviceaccount*.json",
    "/**/.ssh/**", "/**/.gnupg/**",
]

try:
    event = json.loads(sys.stdin.read())
except Exception:
    sys.exit(0)

tool_input = event.get("tool_input") or {}
raw_path = tool_input.get("file_path") or tool_input.get("notebook_path")
if not isinstance(raw_path, str) or not raw_path:
    sys.exit(0)
cwd = event.get("cwd") or os.getcwd()
# Node writes a lone surrogate (JSON.stringify sends it as \ud800) as U+FFFD, so judge that file.
raw_path = re.sub("[\ud800-\udfff]", "\ufffd", raw_path)
if isinstance(cwd, str):
    cwd = re.sub("[\ud800-\udfff]", "\ufffd", cwd)
path = os.path.expanduser(raw_path)
if not os.path.isabs(path):
    path = os.path.join(cwd, path)
path = os.path.normpath(path)
if os.path.lexists(path):
    sys.exit(0)


def emit(specific):
    value = {"hookSpecificOutput": specific}
    text = json.dumps(value, ensure_ascii=False)
    try:
        text.encode("utf-8")
    except UnicodeEncodeError:
        # A lone surrogate left in the text (an undecodable environment value) has no UTF-8 form:
        # printing it fails or writes a stray byte. Escaped, the verdict survives.
        text = json.dumps(value)
    print(text)


def deny(reason):
    emit({
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": reason,
    })
    sys.exit(0)


def patterns_for(pattern):
    """Return (kind, globs) for one pattern in the sandbox path syntax.

    A trailing "/" or "/**" marks a directory, and every path entry also covers what is under it,
    as denyRead does. "~/" is the home directory, "/" and "//" are absolute, and "./" or no prefix
    is relative to the hook input's cwd. A single name without "/" matches the file name at any
    depth, or, marked as a directory, a directory of that name at any depth under cwd.
    """
    is_dir = pattern.endswith("/**") or pattern.endswith("/")
    body = pattern[:-3] if pattern.endswith("/**") else pattern
    body = body.rstrip("/") or "/"
    if body == "~" or body.startswith("~/"):
        base = os.path.expanduser("~") + body[1:]
    elif body.startswith("/"):
        base = "/" + body.lstrip("/")
    elif "/" in body:
        base = os.path.normpath(os.path.join(cwd, body))
    elif is_dir:
        base = os.path.normpath(os.path.join(cwd, "**", body))
    else:
        return "name", [body]
    globs = []
    for glob in (base, base.rstrip("/") + "/*"):
        # fnmatch's "*" already crosses "/", so only the zero-directory case of "/**/" is added.
        globs += [glob, glob.replace("/**/", "/")]
    return "path", globs


def unreadable_name_guard():
    if os.environ.get("AIDD_DISABLE_UNREADABLE_NAME_GUARD") == "1":
        return
    override = os.environ.get("AIDD_UNREADABLE_NAME_PATTERNS")
    patterns = [p for p in override.split(":") if p] if override else DEFAULT_UNREADABLE
    name = os.path.basename(path)
    for pattern in patterns:
        kind, globs = patterns_for(pattern)
        subject = path if kind == "path" else name
        if any(fnmatch.fnmatchcase(subject, glob) for glob in globs):
            deny(
                f"aidd: '{name}' matches '{pattern}', a name sandboxed commands are commonly "
                "denied reading, so git, tests, and shell tools could not read the file after "
                "it is created. Pick a name that does not match. If this project's sandbox does "
                "not deny it, the user can set AIDD_UNREADABLE_NAME_PATTERNS (colon-separated) "
                "or AIDD_DISABLE_UNREADABLE_NAME_GUARD=1."
            )


unreadable_name_guard()
PYEOF
)

# -I (isolated mode) keeps the working directory off sys.path, so a json.py in the project
# cannot stand in for the real module.
# -X utf8: harnesses speak UTF-8. Under a non-UTF-8 locale, python would decode this code and
# its input by the locale and fail to print a Japanese verdict, losing it (#184).
printf '%s' "$input" | python3 -I -X utf8 -c "$PY_CODE" 2>/dev/null

exit 0
