#!/usr/bin/env python3
"""Qualification report of an explicitly selected assurance configuration (docs/assurance/adoption.md).

Usage:
  python3 -I qualify.py --config qualification.json [--artifact PATH] [--now 2026-11-28T00:00:00Z]

The configuration names the claims the adopter approved, the supported versions, the settings,
the development executor, and for each claim its evidence (the JSON outputs of gate.py,
verify_evidence.py, check_run_record.py, ...) and the verdict of a separate evaluator. Relative
evidence paths are resolved against the configuration's directory.

This script never decides 適合 by itself. A claim is 適合 only when the evaluator, who is not the
development executor, judged it 適合 and every rule below holds; any doubt leaves it 未確認:
  - the adopter approval is complete, lists the claim and is before its review date; the target
    versions are the supported ones;
  - every evidence file is present, matches its recorded sha256, passed, is about the same artifact
    digest as the target, is within its validity window (at most 90 days), and was taken in a real
    environment (a fixture is reported as fixture and never counts);
  - AC-SPEC-* claims cite the requirement traceability (issue-implement's completion table);
  - the configuration has no forbidden setting (a claim that the setting contradicts is 不適合, as
    is one with a failed evidence or an evaluator's 不適合; the other claims stay 未確認).
対象外 needs a reason and an approver who is not the development executor.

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

SCHEMA = "aidd-qualification/v1"
REPORT_SCHEMA = "aidd-qualification-report/v1"
CLAIM_RE = re.compile(r"^AC-(PROC|PRIV|SPEC)-L?[0-9]{3}$")
DIGEST_RE = re.compile(r"^sha256:[0-9a-f]{64}$")
HEX_RE = re.compile(r"^[0-9a-f]{64}$")
VERSION_KEYS = ("model", "os", "platform", "harness", "policy")
REAL_ENVIRONMENTS = ("real-vm", "real-ci")
ENVIRONMENTS = REAL_ENVIRONMENTS + ("fixture",)
MAX_VALIDITY = datetime.timedelta(days=90)
SUITABLE, UNSUITABLE, UNCONFIRMED, NOT_APPLICABLE = "適合", "不適合", "未確認", "対象外"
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


def sha256_file(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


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
        for key in ("owner", "approver", "approved_at", "review_by"):
            if not text(approval.get(key)):
                reasons.append("missing-field:adopter_approval.%s" % key)
        if text(approval.get("approver")) and approval.get("approver") == executor:
            reasons.append("approver-is-executor")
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
    digest = target.get("artifact_digest") if isinstance(target, dict) else None
    if not isinstance(digest, str) or not DIGEST_RE.match(digest):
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


def judge_evidence(item, base_dir, digest, now):
    """(reasons that block 適合, reasons that make the claim 不適合, environment)."""
    blocking, failing = [], []
    kind = item.get("kind") if isinstance(item, dict) else None
    if not text(kind):
        return ["missing-field:evidence.kind"], [], None
    for key in ("checker_output", "sha256", "subject_digest", "environment", "collected_at", "expires_at"):
        if key not in item:
            blocking.append("missing-field:evidence.%s:%s" % (key, kind))
    if blocking:
        return blocking, failing, item.get("environment")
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
    if item["subject_digest"] != digest:
        blocking.append("digest-mismatch:%s" % kind)
    path = item["checker_output"]
    if not isinstance(path, str):
        raise InvalidInput("checker_output is not a path")
    path = os.path.join(base_dir, path)
    try:
        actual = sha256_file(path)
    except FileNotFoundError:
        blocking.append("evidence-missing:%s" % kind)
        return blocking, failing, env
    if not isinstance(item["sha256"], str) or not HEX_RE.match(item["sha256"]) or actual != item["sha256"]:
        # A changed output is not the evidence the evaluator saw: neither its pass nor its fail counts.
        blocking.append("evidence-tampered:%s" % kind)
        return blocking, failing, env
    with open(path, encoding="utf-8") as fh:
        output = json.load(fh)
    verdict = output.get("verdict") if isinstance(output, dict) else None
    if verdict == "fail":
        failing.append("evidence-failed:%s" % kind)
    elif verdict != "pass":
        blocking.append("evidence-invalid:%s" % kind)
    return blocking, failing, env


def judge_claim(claim, config, blockers, base_dir, now):
    executor = config.get("development_executor")
    approval = config.get("adopter_approval") if isinstance(config.get("adopter_approval"), dict) else {}
    claim_id = claim.get("id") if isinstance(claim, dict) else None
    if not isinstance(claim_id, str) or not CLAIM_RE.match(claim_id):
        raise InvalidInput("claim without a valid id")
    result = {"id": claim_id, "environments": [], "reasons": []}

    if claim.get("applicable") is False:
        na = claim.get("not_applicable")
        if not isinstance(na, dict) or not text(na.get("reason")) or not text(na.get("approver")):
            result["reasons"].append("missing-field:not_applicable")
        elif na["approver"] == executor:
            result["reasons"].append("approver-is-executor")
        result["state"] = UNCONFIRMED if result["reasons"] else NOT_APPLICABLE
        return result

    failing = []
    settings = config.get("settings") if isinstance(config.get("settings"), dict) else {}
    for key, forbidden, affected in FORBIDDEN:
        if key in settings and claim_id in affected and forbidden(settings[key]):
            failing.append("forbidden-config:%s" % key)
    blocking = [r for r in blockers if r not in failing]
    if claim_id not in (approval.get("claims") or []):
        blocking.append("not-approved")
    if not text(claim.get("limits")):
        blocking.append("missing-field:limits")
    if claim_id.startswith("AC-SPEC-") and not text(claim.get("trace")):
        blocking.append("missing-field:trace")

    digest = (config.get("target") or {}).get("artifact_digest")
    evidence = claim.get("evidence")
    if not isinstance(evidence, list) or not evidence:
        blocking.append("missing-field:evidence")
        evidence = []
    for item in evidence:
        b, f, env = judge_evidence(item, base_dir, digest, now)
        blocking += b
        failing += f
        if env is not None:
            result["environments"].append(env)

    verdict = claim.get("verdict")
    if not isinstance(verdict, dict) or not text(verdict.get("evaluator")) or not text(verdict.get("evaluated_at")):
        blocking.append("missing-field:verdict")
    else:
        if verdict["evaluator"] == executor:
            blocking.append("evaluator-is-executor")
        if verdict.get("state") == UNSUITABLE:
            failing.append("evaluator-unsuitable")
        elif verdict.get("state") != SUITABLE:
            blocking.append("not-judged-suitable")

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
        approved = (config.get("adopter_approval") or {}).get("claims") if isinstance(config.get("adopter_approval"), dict) else None
        if isinstance(approved, list):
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
