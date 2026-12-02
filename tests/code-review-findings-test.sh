#!/bin/bash
# Contract test for scripts/code-review-findings.py: the forms recorded in the U0 probe convert to the
# reviewer JSON contract, and everything else is rejected with one prefixed stderr line and exit 1
# (docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md ch.6, tests/eval/results/2026-12-01-code-review-probe.md P6).
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/.." && pwd)
script="$repo_root/scripts/code-review-findings.py"
fixtures="$repo_root/tests/code-review-findings"
# An explicit template keeps TMPDIR honored (macOS mktemp -d alone ignores it).
tmp_dir=$(mktemp -d "${TMPDIR:-/tmp}/aidd-code-review-findings-test.XXXXXX")
tmp_dir=$(cd "$tmp_dir" && pwd -P)
trap 'rm -rf "$tmp_dir"' EXIT

python3 -I - "$script" "$fixtures" "$tmp_dir" <<'PYEOF'
import json, os, subprocess, sys

script, fixtures, tmp = sys.argv[1:4]
repo = os.path.join(tmp, "repo")
os.makedirs(os.path.join(repo, "src"))
for name in ("src/paging.py", "greet.py", "README.md"):
    open(os.path.join(repo, name), "w").close()
outside = os.path.join(tmp, "outside.py")
open(outside, "w").close()
os.symlink(outside, os.path.join(repo, "src", "link.py"))
PREFIX = "code-review-findings: reject: "
KEYS = {"id", "severity", "source_severity", "file", "line", "title", "claim", "evidence", "verification"}
failures = []


def run(text, *args):
    if not args:
        args = ("--repo", repo)
    return subprocess.run([sys.executable, "-I", script, *args], input=text.encode(), capture_output=True)


def fixture(name):
    with open(os.path.join(fixtures, name), encoding="utf-8") as fh:
        return fh.read().replace("<REPO>", repo)


def converted(name, text):
    r = run(text)
    if r.returncode != 0:
        failures.append(f"{name}: exit {r.returncode}: {r.stderr.decode(errors='replace').strip()}")
        return None
    if r.stderr:
        failures.append(f"{name}: wrote to stderr on success: {r.stderr.decode(errors='replace').strip()}")
    try:
        data = json.loads(r.stdout)
    except ValueError:
        failures.append(f"{name}: stdout is not JSON")
        return None
    if set(data) != {"verdict", "findings"} or not isinstance(data["findings"], list):
        failures.append(f"{name}: top-level keys {sorted(data)}")
        return None
    for f in data["findings"]:
        if set(f) != KEYS or not isinstance(f["line"], int) or isinstance(f["line"], bool):
            failures.append(f"{name}: finding keys or line type: {f}")
        elif not all(isinstance(f[k], str) for k in KEYS - {"line"}):
            failures.append(f"{name}: finding values are not strings: {f}")
    return data


def rejected(name, text, *args, reason=None):
    r = run(text, *args)
    err = r.stderr.decode(errors="replace")
    lines = err.splitlines()
    if r.returncode != 1 or len(lines) != 1 or not lines[0].startswith(PREFIX) or r.stdout:
        failures.append(f"{name}: expected one '{PREFIX}' line and exit 1, got exit {r.returncode}, "
                        f"stderr {err!r}, stdout {r.stdout[:80]!r}")
    elif reason and reason not in err:
        failures.append(f"{name}: rejected for another reason: {err.strip()}")


def expect(name, cond, what):
    if not cond:
        failures.append(f"{name}: {what}")


# --- forms recorded in the probe ---------------------------------------------------------------
d = converted("multi", fixture("multi.md"))
if d:
    f = d["findings"]
    expect("multi", len(f) == 7, f"7 findings, got {len(f)}")
    expect("multi", [x["id"] for x in f] == [f"CR{i}" for i in range(1, 8)], "ids CR1..CR7")
    expect("multi", d["verdict"] == "changes_requested", "verdict changes_requested")
    expect("multi", [x["source_severity"] for x in f] == ["important"] * 6 + ["nit"], "source severities")
    expect("multi", [x["severity"] for x in f] == ["major"] * 6 + ["nit"], "contract severities")
    expect("multi", [x["line"] for x in f] == [3, 8, 9, 15, 6, 1, 17], "lines")
    expect("multi", all(x["file"] == "src/paging.py" for x in f), "files")
    expect("multi", f[0]["title"] == "page_count returns one page too many whenever total is an exact multiple of size, "
           "and returns 1 for zero items.", f"title of CR1: {f[0]['title']!r}")
    expect("multi", f[0]["evidence"].startswith("page_count(10, 5) -> 3 (expected 2)"), "evidence of CR1")
    expect("multi", "Failure scenario" not in f[0]["claim"] and "Fix: restore" in f[0]["claim"], "claim of CR1")
    expect("multi", f[0]["verification"] == "", "verification is empty")

d = converted("pre-existing", fixture("pre-existing.md"))
if d:
    expect("pre-existing", d["verdict"] == "approved", "only pre-existing findings are approved")
    expect("pre-existing", [x["source_severity"] for x in d["findings"]] == ["pre_existing"] * 2, "source severities")
    expect("pre-existing", [x["severity"] for x in d["findings"]] == ["minor"] * 2, "contract severities")

d = converted("trailing-prose", fixture("trailing-prose.md"))
if d:
    expect("trailing-prose", [x["source_severity"] for x in d["findings"]] == ["important", "pre_existing", "pre_existing", "nit", "nit"],
           "five findings of a haiku run with a closing paragraph")
    expect("trailing-prose", all(x["file"] == "src/paging.py" for x in d["findings"]), "absolute paths become relative")

d = converted("one-finding", fixture("one-finding.md"))
if d:
    expect("one-finding", len(d["findings"]) == 1 and d["findings"][0]["line"] == 5, "one finding at line 5")

d = converted("zero", fixture("zero.md"))
if d:
    expect("zero", d == {"verdict": "approved", "findings": []}, f"empty approved result, got {d}")

# --- forms the design accepts that the probe did not observe -----------------------------------
ITEM = "1. 🔴 Important `src/paging.py:{loc}`: Off by one. More text.\n\n   Failure scenario: page_count(10, 5) -> 3.\n"
d = converted("range", "Intro.\n\n1 finding:\n\n" + ITEM.format(loc="10-12"))
if d:
    expect("range", d["findings"][0]["line"] == 10, "a range keeps its start line")

nested = ("Intro.\n\n2 findings (1 🔴 Important, 1 🟡 Nit):\n\n"
          "1. 🔴 Important `src/paging.py:5`: Two problems.\n"
          "   - first nested point\n"
          "   2. a nested number\n\n"
          "   Failure scenario: x.\n\n"
          "2. 🟡 Nit `greet.py:1`: Naming.\n")
d = converted("nested", nested)
if d:
    expect("nested", len(d["findings"]) == 2, f"nested bullets stay in the body, got {len(d['findings'])}")
    expect("nested", "first nested point" in d["findings"][0]["claim"] and "a nested number" in d["findings"][0]["claim"],
           "nested lines are part of the claim")
    expect("nested", d["findings"][1]["file"] == "greet.py", "second item file")

d = converted("absolute", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("src/paging.py", os.path.join(repo, "src/paging.py")))
if d:
    expect("absolute", d["findings"][0]["file"] == "src/paging.py", f"relative file, got {d['findings'][0]['file']}")

d = converted("no-failure-scenario", "x\n\n1 finding:\n\n1. 🟡 Nit `README.md:1`: Wording only.\n")
if d:
    expect("no-failure-scenario", d["findings"][0]["evidence"] == "", "missing Failure scenario gives empty evidence")

# --- rejected forms -------------------------------------------------------------------------------
rejected("empty", "")
rejected("blank", "  \n\n \n")
rejected("prose", "I looked at the change and it seems fine overall.\n")
rejected("error", "The review could not finish: the spending budget ran out before any finding was checked.\n")
rejected("unknown severity", "x\n\n" + ITEM.format(loc="3").replace("Important", "Blocker"))
rejected("no location", "x\n\n1. 🔴 Important: page_count is off by one.\n")
rejected("parent path", "x\n\n" + ITEM.format(loc="3").replace("src/paging.py", "../outside.py"))
rejected("outside absolute", "x\n\n" + ITEM.format(loc="3").replace("src/paging.py", outside))
rejected("symlink out", "x\n\n" + ITEM.format(loc="3").replace("src/paging.py", "src/link.py"))
rejected("zero line", "x\n\n" + ITEM.format(loc="0"))
rejected("reversed range", "x\n\n" + ITEM.format(loc="12-10"))
rejected("stray numbered line", "Steps I took:\n1. read the diff\n\n" + ITEM.format(loc="3"))
rejected("numbered prose only", "1. read the diff\n2. found nothing\n")
rejected("items and no-issues line", ITEM.format(loc="3") + "\nCode review found no issues.\n")

# findings that would otherwise be lost silently (review of #279)
TWO = ("x\n\n2 findings (2 🔴 Important):\n\n"
       "1. 🔴 Important `src/paging.py:3`: First.\n\n   Failure scenario: a.\n\n"
       "{second}\n")
SECOND = "2. 🔴 Important `greet.py:1`: Second.\n\n   Failure scenario: b."
d = converted("two items", TWO.format(second=SECOND))
if d:
    expect("two items", len(d["findings"]) == 2, "control: two items convert")
rejected("indented item", TWO.format(second=" " + SECOND))
rejected("indented first item", "x\n\n1 finding:\n\n " + ITEM.format(loc="3"))
rejected("paren number", TWO.format(second=SECOND.replace("2. ", "2) ", 1)))
rejected("no space after number", TWO.format(second=SECOND.replace("2. ", "2.", 1)))
rejected("bullet finding", "x\n\n- 🔴 Important `src/paging.py:3`: First.\n\nCode review found no issues.\n")
rejected("header count", TWO.format(second=""))
rejected("header severity count", TWO.format(second=SECOND.replace("🔴 Important", "🟡 Nit")))
rejected("no header", "x\n\n" + ITEM.format(loc="3"))
rejected("wrong mark", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("🔴", "🟡"))
rejected("no mark", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("🔴 ", ""))
rejected("failure scenario at column 0", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n\nFailure scenario: a.\n")
rejected("failure scenario inline", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First. Failure scenario: a.\n")
rejected("bold failure scenario", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n\n   **Failure scenario:** a.\n")
rejected("one-space continuation", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n continued.\n")
d = converted("prose after items", "x\n\n1 finding:\n\n" + ITEM.format(loc="3") + "\nThat is all.\n")
if d:
    expect("prose after items", "That is all" not in d["findings"][0]["claim"], "a later paragraph is not part of the item")
rejected("continuation at column 0", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\ncontinued here.\n")
rejected("finding in later paragraph", "x\n\n1 finding:\n\n" + ITEM.format(loc="3") + "\n- 🔴 Important: greet.py:9 also breaks.\n")
for spelling in ("- 🔴 **Important** `src/paging.py:9`: bug", "- 🔴 Important: `src/paging.py:9` bug",
                 "- Important (`src/paging.py:9`): bug", "- 🔴 important `src/paging.py:9`: bug"):
    rejected(f"other spelling with no-issues: {spelling}", f"x\n\n{spelling}\n\nCode review found no issues.\n")
rejected("other spelling before header", "x\n- 🔴 **Important** `greet.py:9`: other bug\n\n1 finding:\n\n" + ITEM.format(loc="3"))
for spelling in ("- Important: src/paging.py:9 returns the wrong page.", "- **Important** — **src/paging.py:9**: bug."):
    rejected(f"unquoted location with no-issues: {spelling}", f"x\n\n{spelling}\n\nCode review found no issues.\n")
rejected("nested finding in another spelling",
         "x\n\n1 finding:\n\n1. 🟡 Nit `src/paging.py:3`: a.\n   - 🔴 **Important** `greet.py:9`: hidden bug.\n")
d = converted("body cites a line", "x\n\n1 finding:\n\n1. 🟡 Nit `src/paging.py:3`: a.\n   See also `greet.py:9`.\n")
if d:
    expect("body cites a line", "greet.py:9" in d["findings"][0]["claim"], "a plain line citation stays in the claim")
for label in ("Failure scenarios:", "Failure-scenario:", "Failure scenario (repro):"):
    rejected(f"failure label {label}", f"x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n\n   {label} a.\n")
rejected("italic failure scenario", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n\n   *Failure scenario:* a.\n")
rejected("lowercase failure scenario", "x\n\n1 finding:\n\n1. 🔴 Important `src/paging.py:3`: First.\n\n   failure scenario: a.\n")
rejected("indented no-issues line", "Nothing to report.\n\n   Code review found no issues.\n")
rejected("non-ascii digit", "x\n\n1 finding:\n\n" + ITEM.format(loc="３"))
rejected("bom", "\ufeff" + "Code review found no issues.\n", reason="byte order mark")
rejected("repository top", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("src/paging.py", "."), reason="repository itself")
os.symlink("paging.py", os.path.join(repo, "src", "alias.py"))
d = converted("in-repo link", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("src/paging.py", "src/alias.py"))
if d:
    expect("in-repo link", d["findings"][0]["file"] == "src/alias.py", f"the named path is kept, got {d['findings'][0]['file']}")

os.makedirs(os.path.join(tmp, "outdir"))
os.symlink(os.path.join(tmp, "outdir"), os.path.join(repo, "linkout"))
rejected("link then parent", "x\n\n1 finding:\n\n" + ITEM.format(loc="3").replace("src/paging.py", "linkout/../outside.py"),
         reason="outside the repository")

# --- a too long line number is a reject, not a crash --------------------------------------------------
r = run("x\n\n1 finding:\n\n" + ITEM.format(loc="9" * 5000))
expect("huge line number", r.returncode == 1 and r.stderr.decode().startswith(PREFIX) and len(r.stderr.decode().splitlines()) == 1,
       f"a too long line number is a reject, got exit {r.returncode}: {r.stderr.decode()[:120]!r}")

# --- failures of the converter itself exit 3, never 1 ---------------------------------------------------
crash = ("import runpy, sys\n"
         "g = runpy.run_path(sys.argv[1], run_name='code_review_findings')\n"
         "def boom(*a): raise RuntimeError('converter bug')\n"
         "g['main'].__globals__['convert'] = boom\n"
         "sys.argv = [sys.argv[1], '--repo', sys.argv[2]]\n"
         "sys.exit(g['main']())\n")
r = subprocess.run([sys.executable, "-I", "-c", crash, script, repo], input=b"x", capture_output=True)
expect("crash", r.returncode == 3 and PREFIX not in r.stderr.decode() and not r.stdout,
       f"an unexpected exception must exit 3 without the reject prefix, got exit {r.returncode}")
r = subprocess.run(f'{sys.executable} -I {script} --repo {repo} < {os.path.join(fixtures, "zero.md")} >&-',
                   shell=True, capture_output=True)
expect("closed stdout", r.returncode == 3, f"a failed write must exit 3, got {r.returncode}")

# --- usage errors are not 'rejected' ------------------------------------------------------------
for name, args in (("no --repo", ("--x",)), ("missing repo", ("--repo", os.path.join(tmp, "nope")))):
    r = run(ITEM.format(loc="3"), *args)
    expect(name, r.returncode not in (0, 1), f"usage error must exit other than 0/1, got {r.returncode}")

if failures:
    print("\n".join(failures), file=sys.stderr)
    sys.exit(1)
print("code-review-findings-test: ok")
PYEOF
