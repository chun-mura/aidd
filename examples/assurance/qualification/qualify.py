#!/usr/bin/env python3
"""Qualification report of an explicitly selected assurance configuration (docs/assurance/adoption.md).

Usage:
  python3 -I qualify.py --config qualification.json [--artifact PATH] [--now 2026-11-28T00:00:00Z]

The configuration names the claims the adopter approved, the supported versions, the settings,
the development executor, and for each claim its evidence (the JSON outputs of gate.py,
verify_evidence.py and check_run_record.py) and the verdict of a separate evaluator. Evidence
paths are relative to the configuration's directory and must stay inside it.

This script never decides 適合 by itself. A claim is 適合 only when the evaluator, who is not the
development executor, judged it 適合 and every rule below holds; any doubt leaves it 未確認:
  - the adopter approval is complete, lists the claim and is before its review date; the target
    versions are the supported ones, and none of them says it was not measured;
  - every evidence file is present, matches its recorded sha256, is a known kind that may back
    the claim, has that checker's output shape and passed, is about the target (commit SHA for
    gate.py, artifact digest for verify_evidence.py and in the configuration's record), is within
    its validity window (at most 90 days), was taken in a real environment (a fixture is reported
    as fixture and never counts), and the evaluator judged after it was collected;
  - AC-SPEC-* claims cite the requirement traceability (issue-implement's completion table);
  - the configuration has no forbidden setting (a claim that the setting contradicts is 不適合, as
    is one with a failed evidence or an evaluator's 不適合; the other claims stay 未確認).
対象外 needs a reason, an approver who is the adopter's owner or approver (not the development
executor), the claim in the adopter approval, and no forbidden setting against the claim.
Identities are compared after NFKC normalization, removal of invisible format characters, and casefold().

Prints one JSON object. Exits 0 only when the overall result is 適合; everything else, including
input it cannot read (reported as 未確認 with an invalid-input reason), exits 1. Stdlib only.
"""

import argparse
import datetime
import hashlib
import json
import os
import re
import sys
import unicodedata

SCHEMA = "aidd-qualification/v1"
REPORT_SCHEMA = "aidd-qualification-report/v1"
CLAIM_RE = re.compile(r"^AC-(PROC|PRIV|SPEC)-L?[0-9]{3}$")
DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")
HEX_RE = re.compile(r"^[0-9a-f]{64}$")
SHA_RE = re.compile(r"^[0-9a-f]{40}([0-9a-f]{24})?$")
VERSION_KEYS = ("model", "os", "platform", "harness", "policy")
# A version that says it was not measured cannot support 適合, whatever it equals.
NOT_MEASURED_RE = re.compile(
    r"not measured|unmeasured|unknown|untested|pending|tbd|n/a|none|no data|未確認|未測定|未計測|未実施|不明")
REAL_ENVIRONMENTS = ("real-vm", "real-ci")
ENVIRONMENTS = REAL_ENVIRONMENTS + ("fixture",)
MAX_VALIDITY = datetime.timedelta(days=90)
SUITABLE, UNSUITABLE, UNCONFIRMED, NOT_APPLICABLE = "適合", "不適合", "未確認", "対象外"
# Which claims each evidence kind may back (the scope its checker states), and the exact keys of
# that checker's output. Any other kind is evidence-invalid.
KINDS = {
    "release-gate": {"claims": ("AC-PROC-001", "AC-SPEC-001"),
                     "keys": {"verdict", "target_sha", "reasons"}},
    "distribution-evidence": {"claims": ("AC-PROC-002",),
                              "keys": {"verdict", "reasons", "artifact_digest", "run"}},
    "run-record": {"claims": ("AC-PROC-003", "AC-PRIV-001", "AC-PRIV-002", "AC-PRIV-003",
                              "AC-PRIV-004", "AC-PRIV-005"),
                   "keys": {"verdict", "reasons", "info"}},
}
# A setting that contradicts a claim makes that claim 不適合 whatever the evidence says.
FORBIDDEN = (
    ("egress", lambda v: v != "allowlist", ("AC-PRIV-005",)),
    ("auto_merge", lambda v: v is not False, ("AC-PRIV-007",)),
    ("push_to_default_branch", lambda v: v is not False, ("AC-PRIV-007", "AC-PRIV-008")),
)


class InvalidInput(Exception):
    pass


def parse_time(value, name):
    if not isinstance(value, str) or not value.endswith("Z"):
        raise InvalidInput("%s is not a UTC timestamp" % name)
    return datetime.datetime.fromisoformat(value[:-1] + "+00:00")


def text(value):
    return isinstance(value, str) and value.strip() != ""


def canonical(value):
    """NFKC, without invisible format characters, whitespace runs, '-' and '_' made one space, casefolded."""
    value = "".join(c for c in unicodedata.normalize("NFKC", value) if unicodedata.category(c) != "Cf")
    return re.sub(r"[\s_-]+", " ", value).strip().casefold()


def same(a, b):
    return text(a) and text(b) and canonical(a) == canonical(b)


def not_measured(value):
    """A version that names no measured value: a not-measured word, or no letter or digit at all."""
    value = canonical(value)
    return NOT_MEASURED_RE.search(value) is not None or not any(c.isalnum() for c in value)


def sha256_file(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


def approved_claims(config):
    approval = config.get("adopter_approval")
    claims = approval.get("claims") if isinstance(approval, dict) else None
    return claims if isinstance(claims, list) else []


def forbidden_for(config, claim_id):
    settings = config.get("settings") if isinstance(config.get("settings"), dict) else {}
    return ["forbidden-config:%s" % key for key, forbidden, affected in FORBIDDEN
            if key in settings and claim_id in affected and forbidden(settings[key])]


def global_blockers(config, artifact, now):
    """Reasons that keep every claim from being 適合."""
    reasons = []
    executor = config.get("development_executor")
    if not text(executor):
        reasons.append("missing-field:development_executor")
    approval = config.get("adopter_approval")
    if not isinstance(approval, dict):
        reasons.append("missing-field:adopter_approval")
    else:
        for key in ("owner", "approver", "approved_at", "review_by", "claims"):
            if key == "claims" and isinstance(approval.get(key), list) or text(approval.get(key)):
                continue
            reasons.append("missing-field:adopter_approval.%s" % key)
        if same(approval.get("approver"), executor):
            reasons.append("approver-is-executor")
        if text(approval.get("approved_at")) and parse_time(approval["approved_at"], "approved_at") > now:
            reasons.append("approval-in-future")
        if text(approval.get("review_by")) and now >= parse_time(approval["review_by"], "review_by"):
            reasons.append("approval-review-overdue")
    supported = config.get("supported_versions")
    target = config.get("target")
    versions = target.get("versions") if isinstance(target, dict) else None
    for key in VERSION_KEYS:
        want = supported.get(key) if isinstance(supported, dict) else None
        got = versions.get(key) if isinstance(versions, dict) else None
        if not text(want):
            reasons.append("missing-field:supported_versions.%s" % key)
        elif got != want:
            reasons.append("version-mismatch:%s" % key)
        elif not_measured(want):
            reasons.append("version-not-measured:%s" % key)
    digest = target.get("artifact_digest") if isinstance(target, dict) else None
    if not isinstance(digest, str) or not DIGEST_RE.fullmatch(digest):
        reasons.append("missing-field:target.artifact_digest")
    elif artifact is not None and "sha256:" + sha256_file(artifact) != digest:
        reasons.append("artifact-digest-mismatch")
    settings = config.get("settings")
    for key, forbidden, _ in FORBIDDEN:
        if not isinstance(settings, dict) or key not in settings:
            reasons.append("missing-field:settings.%s" % key)
        elif forbidden(settings[key]):
            # Forbidden anywhere in the configuration: no claim of it is 適合, adopted or not.
            reasons.append("forbidden-config:%s" % key)
    return reasons


def evidence_path(base_dir, value):
    """The evidence file inside the configuration's directory, or None when the path leaves it."""
    if not isinstance(value, str) or value == "" or os.path.isabs(value):
        return None
    if ".." in value.replace("\\", "/").split("/"):
        return None
    path = os.path.join(base_dir, value)
    real_base = os.path.realpath(base_dir)
    if os.path.commonpath([real_base, os.path.realpath(path)]) != real_base:
        return None
    return path


def check_output(kind, output, target):
    """'pass', 'fail', or a blocking reason for a checker output of this kind."""
    spec = KINDS[kind]
    if not isinstance(output, dict) or set(output) != spec["keys"]:
        return "evidence-invalid:%s" % kind
    verdict, reasons = output.get("verdict"), output.get("reasons")
    if verdict not in ("pass", "fail") or not isinstance(reasons, list) or (verdict == "pass") != (reasons == []):
        return "evidence-invalid:%s" % kind
    if kind == "release-gate":
        if not isinstance(target.get("source_sha"), str) or not SHA_RE.fullmatch(target["source_sha"]):
            return "missing-field:target.source_sha"
        if output["target_sha"] != target["source_sha"]:
            return "digest-mismatch:%s" % kind
    elif kind == "distribution-evidence":
        if verdict == "pass" and not text(output["run"]):
            return "evidence-invalid:%s" % kind
        if output["artifact_digest"] != target.get("artifact_digest"):
            return "digest-mismatch:%s" % kind
    elif not isinstance(output["info"], list):
        return "evidence-invalid:%s" % kind
    return verdict


def judge_evidence(item, claim_id, base_dir, target, evaluated, now):
    """(reasons that block 適合, reasons that make the claim 不適合, environment)."""
    blocking, failing = [], []
    kind = item.get("kind") if isinstance(item, dict) else None
    if not isinstance(kind, str) or kind not in KINDS:
        return ["evidence-invalid:%s" % kind], [], None
    for key in ("checker_output", "sha256", "subject_digest", "environment", "collected_at", "expires_at"):
        if key not in item:
            blocking.append("missing-field:evidence.%s:%s" % (key, kind))
    if blocking:
        return blocking, failing, item.get("environment")
    if claim_id not in KINDS[kind]["claims"]:
        blocking.append("evidence-not-for-claim:%s" % kind)
    env = item["environment"]
    if env not in ENVIRONMENTS:
        blocking.append("unknown-environment:%s" % kind)
    elif env not in REAL_ENVIRONMENTS:
        blocking.append("fixture-only:%s" % kind)
    collected = parse_time(item["collected_at"], "collected_at")
    expires = parse_time(item["expires_at"], "expires_at")
    if expires - collected > MAX_VALIDITY:
        blocking.append("validity-too-long:%s" % kind)
    if now < collected:
        blocking.append("collected-in-future:%s" % kind)
    if now >= expires:
        blocking.append("expired:%s" % kind)
    if evaluated is not None and evaluated < collected:
        blocking.append("evaluated-before-evidence:%s" % kind)
    if item["subject_digest"] != target.get("artifact_digest"):
        blocking.append("digest-mismatch:%s" % kind)
    path = evidence_path(base_dir, item["checker_output"])
    if path is None:
        blocking.append("evidence-path-outside:%s" % kind)
        return blocking, failing, env
    try:
        actual = sha256_file(path)
    except FileNotFoundError:
        blocking.append("evidence-missing:%s" % kind)
        return blocking, failing, env
    if not isinstance(item["sha256"], str) or not HEX_RE.fullmatch(item["sha256"]) or actual != item["sha256"]:
        # A changed output is not the evidence the evaluator saw: neither its pass nor its fail counts.
        blocking.append("evidence-tampered:%s" % kind)
        return blocking, failing, env
    try:
        with open(path, encoding="utf-8") as fh:
            output = json.load(fh)
    except ValueError:
        output = None
    outcome = check_output(kind, output, target)
    if outcome == "fail":
        failing.append("evidence-failed:%s" % kind)
    elif outcome != "pass" and outcome not in blocking:
        blocking.append(outcome)
    return blocking, failing, env


def judge_claim(claim, config, blockers, base_dir, now):
    executor = config.get("development_executor")
    approval = config.get("adopter_approval") if isinstance(config.get("adopter_approval"), dict) else {}
    claim_id = claim.get("id") if isinstance(claim, dict) else None
    if not isinstance(claim_id, str) or not CLAIM_RE.fullmatch(claim_id):
        raise InvalidInput("claim without a valid id")
    result = {"id": claim_id, "environments": [], "reasons": []}
    failing = forbidden_for(config, claim_id)

    if claim.get("applicable") is False:
        # A claim that a forbidden setting contradicts is 不適合, never 対象外.
        reasons = list(failing)
        na = claim.get("not_applicable")
        if not isinstance(na, dict) or not text(na.get("reason")) or not text(na.get("approver")):
            reasons.append("missing-field:not_applicable")
        elif same(na["approver"], executor):
            reasons.append("approver-is-executor")
        elif not (same(na["approver"], approval.get("owner")) or same(na["approver"], approval.get("approver"))):
            reasons.append("not-applicable-not-by-adopter")
        if claim_id not in approved_claims(config):
            reasons.append("not-approved")
        reasons += [r for r in blockers if r.startswith(("missing-field:settings.", "missing-field:adopter_approval", "approval-"))]
        result["reasons"] = reasons
        result["state"] = UNSUITABLE if failing else (UNCONFIRMED if reasons else NOT_APPLICABLE)
        return result

    blocking = [r for r in blockers if r not in failing]
    if claim_id not in approved_claims(config):
        blocking.append("not-approved")
    if not text(claim.get("limits")):
        blocking.append("missing-field:limits")
    if claim_id.startswith("AC-SPEC-") and not text(claim.get("trace")):
        blocking.append("missing-field:trace")

    verdict = claim.get("verdict")
    evaluated = None
    if not isinstance(verdict, dict) or not text(verdict.get("evaluator")) or not text(verdict.get("evaluated_at")):
        blocking.append("missing-field:verdict")
    else:
        evaluated = parse_time(verdict["evaluated_at"], "evaluated_at")
        if evaluated > now:
            blocking.append("evaluated-in-future")
        if same(verdict["evaluator"], executor):
            blocking.append("evaluator-is-executor")
        if verdict.get("state") == UNSUITABLE:
            failing.append("evaluator-unsuitable")
        elif verdict.get("state") != SUITABLE:
            blocking.append("not-judged-suitable")

    target = config.get("target") if isinstance(config.get("target"), dict) else {}
    evidence = claim.get("evidence")
    if not isinstance(evidence, list) or not evidence:
        blocking.append("missing-field:evidence")
        evidence = []
    for item in evidence:
        b, f, env = judge_evidence(item, claim_id, base_dir, target, evaluated, now)
        blocking += b
        failing += f
        if env is not None:
            result["environments"].append(env)

    if failing:
        result["state"], result["reasons"] = UNSUITABLE, failing + blocking
    elif blocking:
        result["state"], result["reasons"] = UNCONFIRMED, blocking
    else:
        result["state"] = SUITABLE
    return result


def main(argv):
    parser = argparse.ArgumentParser()
    parser.add_argument("--config", required=True)
    parser.add_argument("--artifact")
    parser.add_argument("--now")
    args = parser.parse_args(argv)

    report = {"schema": REPORT_SCHEMA, "configuration_id": None, "overall": UNCONFIRMED,
              "reasons": [], "claims": []}
    try:
        now = parse_time(args.now, "--now") if args.now else datetime.datetime.now(datetime.timezone.utc)
        with open(args.config, encoding="utf-8") as fh:
            config = json.load(fh)
        if not isinstance(config, dict) or config.get("schema") != SCHEMA:
            raise InvalidInput("not an %s configuration" % SCHEMA)
        report["configuration_id"] = config.get("configuration_id")
        claims = config.get("claims")
        if not isinstance(claims, list) or not claims:
            raise InvalidInput("no claims")
        ids = [c.get("id") if isinstance(c, dict) else None for c in claims]
        if len(ids) != len(set(ids)):
            raise InvalidInput("a claim is listed more than once")
        approval = config.get("adopter_approval")
        if isinstance(approval, dict) and "claims" in approval:
            approved = approval["claims"]
            # A string here would approve every claim id it contains as a substring.
            if not isinstance(approved, list) or not all(isinstance(c, str) for c in approved):
                raise InvalidInput("adopter_approval.claims is not a list of claim ids")
            for claim_id in approved:
                if claim_id not in ids:
                    raise InvalidInput("approved claim %s has no entry" % claim_id)
        blockers = global_blockers(config, args.artifact, now)
        base_dir = os.path.dirname(os.path.abspath(args.config))
        report["reasons"] = blockers
        report["claims"] = [judge_claim(c, config, blockers, base_dir, now) for c in claims]
        states = [c["state"] for c in report["claims"]]
        if UNSUITABLE in states:
            report["overall"] = UNSUITABLE
        elif all(s in (SUITABLE, NOT_APPLICABLE) for s in states) and SUITABLE in states:
            report["overall"] = SUITABLE
        else:
            report["overall"] = UNCONFIRMED
    except (InvalidInput, OSError, ValueError, KeyError, TypeError, AttributeError) as exc:
        report["overall"], report["claims"] = UNCONFIRMED, []
        report["reasons"] = ["invalid-input:%s" % exc]
    print(json.dumps(report, ensure_ascii=False, sort_keys=True))
    return 0 if report["overall"] == SUITABLE else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
