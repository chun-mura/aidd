#!/usr/bin/env python3
"""Convert the final answer of Claude Code's /code-review (Markdown) into the reviewer JSON contract.

Run with `python3 -I` (standard library only):
    python3 -I <abs path>/scripts/code-review-findings.py --repo <repository top> < answer.md > findings.json
Exit 0: converted. Exit 1: the answer is not in an accepted form; one stderr line starting with
"code-review-findings: reject: " and nothing on stdout. Exit 2: usage error. Exit 3: this script failed.

Only the forms recorded in tests/eval/results/2026-12-01-code-review-probe.md (P6) are accepted, so a
finding is never dropped silently:
- findings: prose, then a header "<N> findings (<n> <mark> <Severity>, ...):" or "1 finding:", then top-level
  items "N. <mark> <Severity> `path:line[-end]`: text" where the mark matches the severity
  (🔴 Important, 🟣 Pre-existing, 🟡 Nit). An item may be followed by blank lines and lines indented by
  three or more spaces (nested bullets and numbers are body text) with one "Failure scenario: ..." line.
  The header counts must match all items. After an item, a column-0 line needs a blank line before it
  (the haiku run of the probe ended with such a paragraph); it gets the same finding-shape checks as the
  prose before the items, and a later item or header there still counts.
- no findings: no item, no finding-shaped line, and a line that is exactly "Code review found no issues."
Everything else (other numbering, bullets, indented or unmarked items, text after the items) is rejected.
The output keeps the original severity in source_severity; severity is only the contract's value.
Design: docs/superpowers/specs/2026-12-01-eval-impl-v4-design.md (ch.6, 変換器).
"""
import argparse, json, os, re, sys, traceback

PREFIX = "code-review-findings: reject: "
NO_ISSUES = "Code review found no issues."
SEVERITIES = {  # word -> (mark, source_severity, contract severity)
    "Important": ("🔴", "important", "major"),
    "Pre-existing": ("🟣", "pre_existing", "minor"),
    "Nit": ("🟡", "nit", "nit"),
}
NUMBER = r"[0-9]{1,9}"
ITEM = re.compile(rf"^{NUMBER}\. (\S+) (\S+) `([^`\n]+):({NUMBER})(?:-({NUMBER}))?`: (\S.*)$")
# a top-level numbered line in any spelling (indented by fewer than three spaces, "." or ")", any digits)
NUMBERED_ANY = re.compile(r"^ {0,2}\d+[.)]")
FINDING_SHAPED = re.compile(r"\b(?:Important|Pre-existing|Nit)\b\s*`[^`\n]*:\S*`")
# outside the items and the header, a severity mark or a `path:line` means a finding in an unrecorded form
STRAY_FINDING = re.compile(r"[\U0001F534\U0001F7E3\U0001F7E1]|(?i:\b(?:important|pre-existing|nit)\b.*?[\w./-]+:[0-9])|`[^`\s]+:[0-9]+(?:-[0-9]+)?`")
# inside an item body, a mark or a severity word with a `path:line` is another finding (a plain citation is fine)
BODY_FINDING = re.compile(r"[\U0001F534\U0001F7E3\U0001F7E1]|(?i:\b(?:important|pre-existing|nit)\b.*`[^`\s]+:[0-9])")
# any spelling of a Failure scenario label other than the recorded "Failure scenario:"
FAILURE_ANY = re.compile(r"(?i)^\W*failure[\s_-]*scenarios?\b")
HEADER = re.compile(rf"^(?:({NUMBER}) findings \(([^)]*)\):|1 finding:)$")
HEADER_PART = re.compile(rf"^({NUMBER}) (\S+) (\S+)$")
FAILURE = "Failure scenario:"
SENTENCE = re.compile(r".+?[.!?](?=\s|$)")


class Reject(Exception):
    pass


def inside(path, top):
    return path.startswith(top + os.sep)


def relative_file(raw, top):
    if not raw.strip() or "\0" in raw or raw != raw.strip():
        raise Reject("an item has an empty or padded path")
    as_written = raw if os.path.isabs(raw) else os.path.join(top, raw)
    real = os.path.realpath(as_written)
    joined = os.path.normpath(as_written)
    if real == top or os.path.realpath(top) == real:
        raise Reject("an item points at the repository itself")
    if not inside(real, os.path.realpath(top)):
        raise Reject("an item points outside the repository")
    # report the path the review named (a link inside the repository keeps its own name)
    named = os.path.relpath(joined, top)
    if named.startswith("..") or os.path.realpath(joined) != real:
        named = os.path.relpath(real, os.path.realpath(top))
    return named


def parse_item(first, body):
    m = ITEM.match(first)
    if not m:
        raise Reject("a numbered line is not a finding of the form N. <mark> <Severity> `path:line`: text")
    mark, severity, path, start, end, text = m.groups()
    if severity not in SEVERITIES:
        raise Reject("an item has an unknown severity")
    if mark != SEVERITIES[severity][0]:
        raise Reject("an item's mark does not match its severity")
    if FAILURE in text or "**" + FAILURE.rstrip(":") in text:
        raise Reject("a Failure scenario is not on its own indented line")
    start = int(start)
    if start < 1 or (end is not None and int(end) < start):
        raise Reject("an item has an invalid line")
    claim, evidence, in_failure = [text], [], False
    for line in body:
        stripped = line.strip()
        if FINDING_SHAPED.search(stripped) or BODY_FINDING.search(stripped) \
                or (FAILURE_ANY.match(stripped) and not stripped.startswith(FAILURE)):
            raise Reject("an item's body holds another finding or an unrecorded Failure scenario form")
        if stripped.startswith(FAILURE):
            if in_failure:
                raise Reject("an item has two Failure scenario lines")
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


def check_header(header, items):
    if header is None:
        raise Reject("the findings have no 'N findings (...):' header")
    m = HEADER.match(header)
    if m.group(1) is None:  # "1 finding:"
        if len(items) != 1:
            raise Reject("the item count does not match the header")
        return
    if int(m.group(1)) != len(items):
        raise Reject("the item count does not match the header")
    counts = {}
    for part in m.group(2).split(", "):
        pm = HEADER_PART.match(part)
        if not pm or pm.group(3) not in SEVERITIES or pm.group(2) != SEVERITIES[pm.group(3)][0]:
            raise Reject("the header has an unreadable severity count")
        counts[pm.group(3)] = counts.get(pm.group(3), 0) + int(pm.group(1))
    actual = {}
    for item in items:
        actual[item["severity"]] = actual.get(item["severity"], 0) + 1
    if counts != actual:
        raise Reject("the severity counts do not match the header")


def convert(text, top):
    if text.startswith("\ufeff"):
        raise Reject("the answer starts with a byte order mark")
    if not text.strip():
        raise Reject("the answer is empty")
    lines = text.splitlines()
    items, header, i = [], None, 0
    while i < len(lines):
        line = lines[i]
        if NUMBERED_ANY.match(line):
            first, body, i = line, [], i + 1
            # an item's body is blank lines and lines indented by three or more spaces
            while i < len(lines) and (not lines[i].strip() or lines[i].startswith("   ")):
                body.append(lines[i])
                i += 1
            items.append(parse_item(first, body))
            continue
        if items and line.strip():
            # a later paragraph is prose; a line glued to an item or a Failure scenario label is not
            if lines[i - 1].strip() or FAILURE_ANY.match(line.strip()):
                raise Reject("text follows an item without a blank line, or a Failure scenario is outside an item")
        if HEADER.match(line):
            if header is not None:
                raise Reject("the answer has two findings headers")
            header = line
        elif FINDING_SHAPED.search(line) or STRAY_FINDING.search(line):
            raise Reject("a finding-shaped line is not a numbered item")
        i += 1
    has_no_issues = NO_ISSUES in lines
    if not items:
        if header is not None:
            raise Reject("the answer has a findings header but no items")
        if not has_no_issues:
            raise Reject("the answer has neither findings nor the no-issues line")
        return {"verdict": "approved", "findings": []}
    if has_no_issues:
        raise Reject("the answer has both findings and the no-issues line")
    check_header(header, items)
    findings = []
    for n, item in enumerate(items, 1):
        _, source, contract = SEVERITIES[item["severity"]]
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
    try:
        raw = sys.stdin.buffer.read()
        try:
            result = convert(raw.decode("utf-8"), os.path.abspath(args.repo))
        except UnicodeDecodeError:
            raise Reject("the answer is not UTF-8")
        out = (json.dumps(result, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    except Reject as e:
        print(PREFIX + str(e), file=sys.stderr)
        return 1
    except Exception:  # a failure of this script must not look like a reject (exit 1)
        traceback.print_exc()
        return 3
    try:
        sys.stdout.buffer.write(out)
        sys.stdout.buffer.flush()
    except Exception:  # a closed or broken stdout is a failure, not a reject
        traceback.print_exc()
        try:  # keep the interpreter's final flush from changing the exit code
            os.dup2(os.open(os.devnull, os.O_WRONLY), 1)
        except OSError:
            pass
        return 3
    return 0


if __name__ == "__main__":
    sys.exit(main())
