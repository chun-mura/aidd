#!/usr/bin/env python3
r"""Mask local paths and the running user's name in files that will be published.

Usage:
  python3 scripts/redact-local-paths.py FILE...          mask in place
  python3 scripts/redact-local-paths.py --check FILE...  exit 1 and print file:line if anything is left

Masking rules (applied in this order, letter case ignored):
  1. $HOME and its realpath                                        -> ~
  2. /private/tmp/..., /private/var/folders/..., /var/folders/...,
     /tmp/claude-<uid>/...                                        -> [tmp] (the whole path)
  3. ~/<dir>/... whose first directory is not a dot directory
     or Library (directories the user named, such as an
     organization's workspace; a file right under ~ stays)        -> ~/[path] (the whole path)
  4. Claude Code's temp dir form of the home (/ and . as -),
     e.g. -Users-<name>, with the directory names joined to it
     up to the next /                                             -> -Users-<USER>, plus -[path]
                                                                     when names were joined
  5. the user name as a whole token (letters and digits on
     neither side)                                                -> <USER>
A path ends at white space, a quote, a backslash (so \" and \| escapes stay intact) or one of
|<>(){}[],;.
The home rules are skipped when HOME is / or one level deep (as the commit hook does), and the
user name rule skips names shorter than 3 characters and the placeholder names that
scripts/check-local-paths.sh allows (user, someone, runner, example) plus root.

--check also fails on the shapes scripts/check-local-paths.sh rejects: /Users/<name>/,
/home/<name>/ and -Users-<name> for any name but its placeholders. It prints only file:line,
never the matched text.
"""
import os
import pwd
import re
import sys

PLACEHOLDERS = {"user", "someone", "runner", "example", "root"}
# Characters that end a path in Markdown tables, JSON and shell text.
PATH_CHARS = r"[^\s|\"'`<>(){}\[\],;\\]"
SEGMENT_CHARS = r"[^/\s|\"'`<>(){}\[\],;\\]"
TMP = re.compile(r"(?:/private)?/var/folders/" + PATH_CHARS + r"*|/private/tmp/" + PATH_CHARS + r"*"
                 r"|(?<![A-Za-z0-9_.-])/tmp/claude-[0-9]+/" + PATH_CHARS + r"*", re.IGNORECASE)
NAMED_UNDER_HOME = re.compile(r"(?<![A-Za-z0-9_])~/(?![.\[]|Library/)" + SEGMENT_CHARS + r"+/" + PATH_CHARS + r"*")
# Same shapes as scripts/check-local-paths.sh.
GENERIC = re.compile(r"(/Users/|/home/)([A-Za-z0-9][A-Za-z0-9._-]*)/|-Users-[A-Za-z0-9]")
GENERIC_ALLOWED = {"user", "someone", "runner", "example"}


def homes():
    home = os.environ.get("HOME") or os.path.expanduser("~")
    found = []
    for path in (home, os.path.realpath(home)):
        path = path.rstrip("/")
        if path.count("/") >= 2 and path not in found:
            found.append(path)
    return found


def user_names(home_paths):
    names = {os.environ.get("USER", ""), os.environ.get("LOGNAME", "")}
    try:
        names.add(pwd.getpwuid(os.getuid()).pw_name)
    except KeyError:
        pass
    for path in home_paths:
        m = re.fullmatch(r"/(?:Users|home)/([^/]+)", path)
        if m:
            names.add(m.group(1))
    return sorted((n for n in names if len(n) >= 3 and n.lower() not in PLACEHOLDERS), key=len, reverse=True)


def build_rules():
    home_paths = homes()
    rules = []
    for path in sorted(home_paths, key=len, reverse=True):
        rules.append((re.compile(re.escape(path) + r"(?![A-Za-z0-9._-])", re.IGNORECASE), "~"))
    rules.append((TMP, "[tmp]"))
    rules.append((NAMED_UNDER_HOME, "~/[path]"))
    for path in sorted(home_paths, key=len, reverse=True):
        masked = re.sub(r"[/.]", "-", os.path.dirname(path)) + "-<USER>"
        encoded = re.compile(re.escape(re.sub(r"[/.]", "-", path)) + r"(?![A-Za-z0-9_])(" + SEGMENT_CHARS + r"*)", re.IGNORECASE)
        rules.append((encoded, lambda m, masked=masked: masked + ("-[path]" if m.group(1) else "")))
    for name in user_names(home_paths):
        rules.append((re.compile(r"(?<![A-Za-z0-9])" + re.escape(name) + r"(?![A-Za-z0-9])", re.IGNORECASE), "<USER>"))
    return rules


def redact(text, rules):
    for pattern, replacement in rules:
        text = pattern.sub(replacement if callable(replacement) else (lambda _, r=replacement: r), text)
    return text


def generic_hit(line):
    for m in GENERIC.finditer(line):
        if m.group(2) is None or m.group(2).lower() not in GENERIC_ALLOWED:
            return True
    return False


def read(path):
    with open(path, encoding="utf-8", errors="surrogateescape", newline="") as f:
        return f.read()


def main(argv):
    check = bool(argv) and argv[0] == "--check"
    files = argv[1:] if check else argv
    if not files or any(f.startswith("--") for f in files):
        print("usage: redact-local-paths.py [--check] FILE...", file=sys.stderr)
        return 2
    rules = build_rules()
    hits = []
    for path in files:
        try:
            text = read(path)
        except OSError as e:
            print(f"redact-local-paths: cannot read {path}: {e.strerror}", file=sys.stderr)
            return 2
        if check:
            for n, line in enumerate(text.splitlines(), 1):
                if redact(line, rules) != line or generic_hit(line):
                    hits.append(f"{path}:{n}")
            continue
        masked = redact(text, rules)
        if masked != text:
            with open(path, "w", encoding="utf-8", errors="surrogateescape", newline="") as f:
                f.write(masked)
    if hits:
        print("Local paths or the user name found (run scripts/redact-local-paths.py on the file before committing it):",
              file=sys.stderr)
        print("\n".join(hits), file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
