#!/usr/bin/env python3
"""Convert the final answer of Claude Code's /code-review (Markdown) into the reviewer JSON contract.

Run with `python3 -I` (standard library only):
    python3 -I <abs path>/scripts/code-review-findings.py --repo <repository top> < answer.md > findings.json
Exit 0: converted. Exit 1: the answer is not in an accepted form; one stderr line starting with
"code-review-findings: reject: ". Any other non-zero exit is a failure of this script or its usage.

Only the forms recorded in tests/eval/results/2026-12-01-code-review-probe.md (P6) are accepted:
- one or more top-level numbered items "N. <mark> <Important|Pre-existing|Nit> `path:line[-end]`: text",
  each optionally followed by indented lines (nested bullets are body text) and "Failure scenario: ...";
  no other top-level numbered line anywhere
- or no numbered item at all and a line that is exactly "Code review found no issues."
The output keeps the original severity in source_severity; severity is only the contract's value.
Design: docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md (ch.6, 変換器).
"""
import argparse, json, os, re, sys

PREFIX = "code-review-findings: reject: "
NO_ISSUES = "Code review found no issues."
SEVERITIES = {"Important": ("important", "major"), "Pre-existing": ("pre_existing", "minor"), "Nit": ("nit", "nit")}
NUMBERED = re.compile(r"^\d+\.\s")
ITEM = re.compile(r"^\d+\. \S+ (\S+) `([^`\n]+):(\d+)(?:-(\d+))?`: (\S.*)$")
FAILURE = "Failure scenario:"
SENTENCE = re.compile(r".+?[.!?](?=\s|$)")


class Reject(Exception):
    pass


def inside(path, top):
    return path != top and path.startswith(top + os.sep)


def relative_file(raw, top):
    if not raw.strip() or "\0" in raw or raw != raw.strip():
        raise Reject("an item has an empty or padded path")
    full = os.path.realpath(raw if os.path.isabs(raw) else os.path.join(top, raw))
    if not inside(full, top):
        raise Reject("an item points outside the repository")
    return os.path.relpath(full, top)


def parse_item(first, body):
    m = ITEM.match(first)
    if not m:
        word = first.split()[2] if len(first.split()) > 2 else ""
        if word and word not in SEVERITIES and "`" in first:
            raise Reject("an item has an unknown severity")
        raise Reject("a numbered line is not a finding with `path:line`")
    severity, path, start, end, text = m.groups()
    if severity not in SEVERITIES:
        raise Reject("an item has an unknown severity")
    start = int(start)
    if start < 1 or (end is not None and int(end) < start):
        raise Reject("an item has an invalid line")
    claim, evidence, in_failure = [text], [], False
    for line in body:
        stripped = line.strip()
        if stripped.startswith(FAILURE):
            in_failure = True
            stripped = stripped[len(FAILURE):].strip()
        (evidence if in_failure else claim).append(stripped)
    title = SENTENCE.match(text)
    return {
        "severity": severity, "path": path, "line": start,
        "title": title.group(0) if title else text,
        "claim": "\n".join(claim).strip(),
        "evidence": "\n".join(evidence).strip(),
    }


def convert(text, top):
    if not text.strip():
        raise Reject("the answer is empty")
    lines = text.splitlines()
    items, i = [], 0
    while i < len(lines):
        if NUMBERED.match(lines[i]):
            first, body, i = lines[i], [], i + 1
            # an item's body is the indented and blank lines that follow it
            while i < len(lines) and (not lines[i].strip() or lines[i][:1].isspace()):
                body.append(lines[i])
                i += 1
            items.append(parse_item(first, body))
        else:
            i += 1
    has_no_issues = any(line.strip() == NO_ISSUES for line in lines)
    if not items:
        if not has_no_issues:
            raise Reject("the answer has neither findings nor the no-issues line")
        return {"verdict": "approved", "findings": []}
    if has_no_issues:
        raise Reject("the answer has both findings and the no-issues line")
    findings = []
    for n, item in enumerate(items, 1):
        source, contract = SEVERITIES[item["severity"]]
        findings.append({
            "id": f"CR{n}", "severity": contract, "source_severity": source,
            "file": relative_file(item["path"], top), "line": item["line"],
            "title": item["title"], "claim": item["claim"], "evidence": item["evidence"], "verification": "",
        })
    verdict = "changes_requested" if any(f["source_severity"] == "important" for f in findings) else "approved"
    return {"verdict": verdict, "findings": findings}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--repo", required=True, help="top of the repository the review ran in")
    args = ap.parse_args()
    if not os.path.isdir(args.repo):
        print(f"code-review-findings: --repo is not a directory: {args.repo}", file=sys.stderr)
        return 2
    raw = sys.stdin.buffer.read()
    try:
        text = raw.decode("utf-8")
        result = convert(text, os.path.realpath(args.repo))
    except UnicodeDecodeError:
        print(PREFIX + "the answer is not UTF-8", file=sys.stderr)
        return 1
    except Reject as e:
        print(PREFIX + str(e), file=sys.stderr)
        return 1
    json.dump(result, sys.stdout, ensure_ascii=False, indent=2)
    sys.stdout.write("\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
