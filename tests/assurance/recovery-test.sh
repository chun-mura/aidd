#!/bin/bash
# Drills the expiry events of contract.md (AC-PROC-004): after one, the release gate and the evidence check refuse, and restoring valid inputs passes again.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/aidd-recovery.XXXXXX")
trap 'rm -rf "$work"' EXIT
export PYTHONDONTWRITEBYTECODE=1

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# All inputs are the fictional fixtures of examples/assurance; nothing starts Docker, GitHub or a model.
python3 -B - "$repo_root" "$work" <<'PY' || fail "recovery drill"
import hashlib, json, os, re, shutil, subprocess, sys

root, work = sys.argv[1], sys.argv[2]
gate = os.path.join(root, "examples/assurance/github/gate.py")
gate_policy = os.path.join(root, "examples/assurance/github/gate-policy.json")
evidence = os.path.join(root, "examples/assurance/evidence/verify_evidence.py")
evidence_policy_src = os.path.join(root, "examples/assurance/evidence/policy.json")
approved_src = os.path.join(root, "examples/assurance/acceptance/approved.sha256")
criteria_src = os.path.join(root, "examples/assurance/acceptance/criteria.md")

T, OLD = "1" * 40, "2" * 40          # the commit under release, and an older commit
SOURCE, REF = "3" * 40, "refs/tags/v1.2.3"
NOW = "2026-11-28T00:00:00Z"
AFTER_MAX_AGE = "2026-12-29T00:00:00Z"  # more than max_age_days (30) after the fixture timestamps

checks = []

def record(name, ok, detail=""):
    checks.append(name)
    if not ok:
        sys.exit("%s: %s" % (name, detail))


def sha256_hex(data):
    return hashlib.sha256(data).hexdigest()


# ---- release gate (AC-PROC-001) ------------------------------------------------------------

with open(approved_src, "rb") as fh:
    approved_bytes = fh.read()
trusted = "sha256:" + sha256_hex(approved_bytes)
with open(criteria_src, encoding="utf-8") as fh:
    criterion_ids = sorted(m.group(1) for m in (re.match(r"^\| (AT-[A-Z]+-[0-9P]+) \|", l) for l in fh) if m)
assert criterion_ids, "criteria.md has criteria rows"


def gate_dir(name, approved_extra=b""):
    """A protected-base copy of approved.sha256 and criteria.md; approved_extra simulates a changed base."""
    d = os.path.join(work, name)
    os.makedirs(d)
    shutil.copy(criteria_src, d)
    with open(os.path.join(d, "approved.sha256"), "wb") as fh:
        fh.write(approved_bytes + approved_extra)
    return d


def check_run(head, run_id=1):
    return {"id": run_id, "name": "aidd-verify", "head_sha": head, "status": "completed",
            "conclusion": "success", "started_at": "2026-11-28T00:00:00Z",
            "app": {"id": 15368}, "check_suite": {"id": 100}}


def gate_report(digest=trusted, target=T):
    return {"schema": "aidd-verify-report/v1", "target_sha": target, "criteria_digest": digest,
            "passed": criterion_ids, "failed": []}


def run_gate(tag, runs, report, approved_dir):
    runs_path = os.path.join(work, tag + "-runs.jsonl")
    with open(runs_path, "w", encoding="utf-8") as fh:
        fh.write("".join(json.dumps(r) + "\n" for r in runs))
    cmd = [sys.executable, "-I", "-B", gate, "--policy", gate_policy, "--target-sha", T,
           "--check-runs", runs_path, "--suite-id", "100", "--approved", os.path.join(approved_dir, "approved.sha256")]
    if report is not None:
        report_path = os.path.join(work, tag + "-report.json")
        with open(report_path, "w", encoding="utf-8") as fh:
            json.dump(report, fh)
        cmd += ["--report", report_path]
    else:
        cmd += ["--report", os.path.join(work, tag + "-missing.json")]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    return proc.returncode, json.loads(proc.stdout)


good_dir = gate_dir("gate-good")
code, out = run_gate("gate-control", [check_run(T)], gate_report(), good_dir)
record("gate control passes", code == 0 and out["verdict"] == "pass", (code, out))

# Expiry event 1: the check run is on a stale SHA.
code, out = run_gate("gate-stale", [check_run(OLD)], gate_report(), good_dir)
record("gate refuses a check run on a stale SHA",
       code == 1 and out["reasons"] == ["stale-sha:aidd-verify"], (code, out))

# Expiry event 2: the approved criteria digest changed on the base (the report still carries the old one).
changed_dir = gate_dir("gate-changed", approved_extra=b"# changed after approval\n")
code, out = run_gate("gate-changed", [check_run(T)], gate_report(), changed_dir)
record("gate refuses a report against changed criteria",
       code == 1 and out["reasons"] == ["report-criteria-mismatch"], (code, out))

# Expiry event 3: the report is gone (forged or missing evidence is refused the same way).
code, out = run_gate("gate-noreport", [check_run(T)], None, good_dir)
record("gate refuses when the report is missing",
       code == 1 and out["reasons"] == ["missing-report"], (code, out))

# Control after restoring the valid inputs: the same gate passes again.
code, out = run_gate("gate-restored", [check_run(T)], gate_report(), good_dir)
record("gate passes again after restoring valid inputs", code == 0 and out["verdict"] == "pass", (code, out))


# ---- distribution evidence (AC-PROC-002) ----------------------------------------------------

with open(evidence_policy_src, encoding="utf-8") as fh:
    policy = json.load(fh)
ARTIFACT_BYTES = b"fictional release artifact\n"
ARTIFACT = sha256_hex(ARTIFACT_BYTES)
CRITERIA = policy["criteria_digest"].split(":", 1)[1]
assert CRITERIA == sha256_hex(approved_bytes), "policy criteria digest matches the example approved.sha256"

CERT = {
    "issuer": policy["oidc_issuer"],
    "buildSignerURI": "https://github.com/%s@refs/heads/main" % policy["signer_workflow"],
    "buildSignerDigest": policy["signer_digest"],
    "runnerEnvironment": policy["runner_environment"],
    "sourceRepositoryURI": "https://github.com/%s" % policy["source_repository"],
    "sourceRepositoryDigest": SOURCE,
    "sourceRepositoryRef": REF,
    "runInvocationURI": "https://github.com/example-org/example-app/actions/runs/1001/attempts/1",
}


def attestation(kind):
    if kind == "provenance":
        ptype = policy["required_predicates"]["provenance"]
        predicate = {"buildDefinition": {"buildType": "https://actions.github.io/buildtypes/workflow/v1"}, "runDetails": {}}
    else:
        ptype = policy["required_predicates"]["test-result"]
        predicate = {"result": "PASSED",
                     "configuration": [{"name": "app.tar.gz", "digest": {"sha256": ARTIFACT}},
                                       {"name": "approved.sha256", "digest": {"sha256": CRITERIA}}],
                     "url": "https://github.com/example-org/example-app/actions/runs/1001",
                     "passedTests": ["AT-FLOW-01", "AT-PAY-P"], "warnedTests": [], "failedTests": []}
    return {"verificationResult": {
        "statement": {"_type": "https://in-toto.io/Statement/v1",
                      "subject": [{"name": "app.tar.gz", "digest": {"sha256": ARTIFACT}}],
                      "predicateType": ptype, "predicate": predicate},
        "signature": {"certificate": dict(CERT)},
        "verifiedTimestamps": [{"type": "Tlog", "uri": "https://rekor.example.invalid",
                                "timestamp": "2026-11-27T12:00:00Z"}],
    }}


def evidence_run(tag, artifact_bytes=ARTIFACT_BYTES, policy_path=evidence_policy_src, now=NOW):
    artifact = os.path.join(work, tag + "-app.tar.gz")
    with open(artifact, "wb") as fh:
        fh.write(artifact_bytes)
    compare = os.path.join(work, tag + "-compare.json")
    with open(compare, "w", encoding="utf-8") as fh:
        json.dump({"status": "behind", "merge_base_commit": {"sha": SOURCE}}, fh)
    prov = os.path.join(work, tag + "-provenance.json")
    tres = os.path.join(work, tag + "-test-result.json")
    with open(prov, "w", encoding="utf-8") as fh:
        json.dump([attestation("provenance")], fh)
    with open(tres, "w", encoding="utf-8") as fh:
        json.dump([attestation("test-result")], fh)
    cmd = [sys.executable, "-I", "-B", evidence, "--policy", policy_path, "--artifact", artifact,
           "--source-digest", SOURCE, "--source-ref", REF, "--now", now,
           "--default-branch-compare", compare, "--attestations", prov, tres]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    return proc.returncode, json.loads(proc.stdout)


code, out = evidence_run("ev-control")
record("evidence control passes", code == 0 and out["verdict"] == "pass", (code, out))

# Expiry event 4: the evidence is older than max_age_days.
code, out = evidence_run("ev-expired", now=AFTER_MAX_AGE)
record("evidence refuses expired evidence",
       code == 1 and out["reasons"] == ["stale-evidence"], (code, out))

# Expiry event 5: the criteria digest the policy pins no longer matches the test result.
rolled = dict(policy, criteria_digest="sha256:" + "0" * 64)
rolled_path = os.path.join(work, "policy-rolled.json")
with open(rolled_path, "w", encoding="utf-8") as fh:
    json.dump(rolled, fh)
code, out = evidence_run("ev-criteria", policy_path=rolled_path)
record("evidence refuses a test result against changed criteria",
       code == 1 and "input-mismatch" in out["reasons"], (code, out))

# Expiry event 6: the artifact on disk is not the one the attestations describe (tampered or swapped).
code, out = evidence_run("ev-tampered", artifact_bytes=b"tampered artifact\n")
record("evidence refuses a tampered artifact",
       code == 1 and "digest-mismatch:provenance" in out["reasons"], (code, out))

# Control after restoring: the valid inputs pass again.
code, out = evidence_run("ev-restored")
record("evidence passes again after restoring valid inputs", code == 0 and out["verdict"] == "pass", (code, out))

# (c) A rolled-back runner image digest is not checked: check_run_record.py takes limits.json and squid.conf only.
print("recovery-test: %d drill checks ok" % len(checks))
print("skipped: rolled-back runner/proxy image digest (check_run_record.py has no digest input; not drilled, see docs/assurance/operations.md)")
PY

echo "recovery-test: ok"
