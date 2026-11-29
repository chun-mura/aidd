#!/bin/bash
# Qualification (docs/assurance/adoption.md): a disposable-repo demo through the publish gate to qualify.py, and its fail-closed rules.
set -euo pipefail

repo_root=$(cd "$(dirname "$0")/../.." && pwd)
work=$(mktemp -d "${TMPDIR:-/tmp}/aidd-qualification.XXXXXX")
trap 'rm -rf "$work"' EXIT
export PYTHONDONTWRITEBYTECODE=1

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

# 1. Disposable repository: one commit and its release artifact. No remote, no GitHub, no real settings.
repo="$work/repo"
git init -q "$repo"
git -C "$repo" config user.name "Fictional Developer"
git -C "$repo" config user.email "dev@example.invalid"
printf '%s\n' "fictional app" > "$repo/app.txt"
git -C "$repo" add app.txt
git -C "$repo" commit -q -m "fictional change"
git -C "$repo" archive --format=tar.gz -o "$work/app.tar.gz" HEAD
head_sha=$(git -C "$repo" rev-parse HEAD)
[ -z "$(git -C "$repo" remote)" ] || fail "the demo repository must have no remote"

# 2. The publish gate on that commit and artifact, then qualify.py on the collected outputs.
python3 -B - "$repo_root" "$work" "$head_sha" <<'PY' || fail "qualification"
import copy, hashlib, json, os, re, shutil, subprocess, sys

root, work, T = sys.argv[1], sys.argv[2], sys.argv[3]
ex = os.path.join(root, "examples/assurance")
qualify = os.path.join(ex, "qualification/qualify.py")
NOW = "2026-11-28T00:00:00Z"
checks = []


def record(name, ok, detail=""):
    checks.append(name)
    if not ok:
        sys.exit("%s: %s" % (name, detail))


def sha256_file(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read()).hexdigest()


def run(cmd):
    proc = subprocess.run([sys.executable, "-I", "-B"] + cmd, capture_output=True, text=True)
    return proc.returncode, proc.stdout


ARTIFACT = os.path.join(work, "app.tar.gz")
DIGEST = "sha256:" + sha256_file(ARTIFACT)
evidence_dir = os.path.join(work, "qual", "evidence")
os.makedirs(evidence_dir)

# Release gate (AC-PROC-001, AC-SPEC-001): the fictional check run and report are about the demo commit.
approved_dir = os.path.join(work, "base")
os.makedirs(approved_dir)
for name in ("approved.sha256", "criteria.md"):
    shutil.copy(os.path.join(ex, "acceptance", name), approved_dir)
trusted = "sha256:" + sha256_file(os.path.join(approved_dir, "approved.sha256"))
with open(os.path.join(approved_dir, "criteria.md"), encoding="utf-8") as fh:
    criterion_ids = sorted(m.group(1) for m in (re.match(r"^\| (AT-[A-Z]+-[0-9P]+) \|", l) for l in fh) if m)


def gate(head, out_name):
    runs = os.path.join(work, out_name + "-runs.jsonl")
    with open(runs, "w", encoding="utf-8") as fh:
        fh.write(json.dumps({"id": 1, "name": "aidd-verify", "head_sha": head, "status": "completed",
                             "conclusion": "success", "started_at": "2026-11-27T12:00:00Z",
                             "app": {"id": 15368}, "check_suite": {"id": 100}}) + "\n")
    report = os.path.join(work, out_name + "-report.json")
    with open(report, "w", encoding="utf-8") as fh:
        json.dump({"schema": "aidd-verify-report/v1", "target_sha": T, "criteria_digest": trusted,
                   "passed": criterion_ids, "failed": []}, fh)
    code, out = run([os.path.join(ex, "github/gate.py"), "--policy", os.path.join(ex, "github/gate-policy.json"),
                     "--target-sha", T, "--check-runs", runs, "--suite-id", "100", "--report", report,
                     "--approved", os.path.join(approved_dir, "approved.sha256")])
    path = os.path.join(evidence_dir, out_name + ".json")
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(out)
    return code, json.loads(out)


code, out = gate(T, "release-gate")
record("demo: release gate passes on the demo commit", code == 0 and out["verdict"] == "pass", (code, out))

# Distribution evidence (AC-PROC-002): attestations that gh would have verified, about the demo artifact.
with open(os.path.join(ex, "evidence/policy.json"), encoding="utf-8") as fh:
    policy = json.load(fh)
REF = "refs/tags/v1.2.3"
cert = {"issuer": policy["oidc_issuer"],
        "buildSignerURI": "https://github.com/%s@%s" % (policy["signer_workflow"], policy["signer_digest"]),
        "buildSignerDigest": policy["signer_digest"], "runnerEnvironment": policy["runner_environment"],
        "sourceRepositoryURI": "https://github.com/%s" % policy["source_repository"],
        "sourceRepositoryDigest": T, "sourceRepositoryRef": REF,
        "runInvocationURI": "https://github.com/example-org/example-app/actions/runs/1001/attempts/1"}


def attestation(ptype, predicate):
    return [{"verificationResult": {
        "statement": {"_type": "https://in-toto.io/Statement/v1",
                      "subject": [{"name": "app.tar.gz", "digest": {"sha256": DIGEST.split(":", 1)[1]}}],
                      "predicateType": ptype, "predicate": predicate},
        "signature": {"certificate": dict(cert)},
        "verifiedTimestamps": [{"type": "Tlog", "uri": "https://rekor.example.invalid", "timestamp": "2026-11-27T12:00:00Z"}]}}]


paths = {}
for name, data in (
        ("provenance", attestation(policy["required_predicates"]["provenance"],
                                   {"buildDefinition": {"buildType": "https://actions.github.io/buildtypes/workflow/v1"}, "runDetails": {}})),
        ("test-result", attestation(policy["required_predicates"]["test-result"],
                                    {"result": "PASSED",
                                     "configuration": [{"name": "app.tar.gz", "digest": {"sha256": DIGEST.split(":", 1)[1]}},
                                                       {"name": "approved.sha256", "digest": {"sha256": trusted.split(":", 1)[1]}}],
                                     "url": "https://github.com/example-org/example-app/actions/runs/1001",
                                     "passedTests": criterion_ids, "warnedTests": [], "failedTests": []})),
        ("compare", {"status": "behind", "merge_base_commit": {"sha": T}})):
    paths[name] = os.path.join(work, name + ".json")
    with open(paths[name], "w", encoding="utf-8") as fh:
        json.dump(data, fh)
code, out = run([os.path.join(ex, "evidence/verify_evidence.py"), "--policy", os.path.join(ex, "evidence/policy.json"),
                 "--artifact", ARTIFACT, "--source-digest", T, "--source-ref", REF, "--now", NOW,
                 "--default-branch-compare", paths["compare"], "--attestations", paths["provenance"], paths["test-result"]])
with open(os.path.join(evidence_dir, "distribution-evidence.json"), "w", encoding="utf-8") as fh:
    fh.write(out)
record("demo: distribution evidence passes for the demo artifact", code == 0 and json.loads(out)["verdict"] == "pass", (code, out))

# Run record (AC-PROC-003, AC-PRIV-005): the fixture limits.json and stage squid.conf.
with open(os.path.join(root, "tests/assurance/fixtures/runtime-record-cases.json"), encoding="utf-8") as fh:
    limits = json.load(fh)["base"]
limits_path = os.path.join(work, "limits.json")
with open(limits_path, "w", encoding="utf-8") as fh:
    json.dump(limits, fh)
code, out = run([os.path.join(ex, "runtime/check_run_record.py"), "--limits", limits_path,
                 "--squid-conf", os.path.join(root, "tests/assurance/fixtures/runtime-squid-stage.conf")])
with open(os.path.join(evidence_dir, "run-record.json"), "w", encoding="utf-8") as fh:
    fh.write(out)
record("demo: run record passes", code == 0 and json.loads(out)["verdict"] == "pass", (code, out))

# The sample configuration, with the digests of this demo filled in.
with open(os.path.join(ex, "qualification/qualification.json"), encoding="utf-8") as fh:
    sample = json.load(fh)
sample["target"]["artifact_digest"] = DIGEST
sample["target"]["source_sha"] = T
for claim in sample["claims"]:
    for item in claim.get("evidence", []):
        item["sha256"] = sha256_file(os.path.join(work, "qual", item["checker_output"]))
        item["subject_digest"] = DIGEST
config_path = os.path.join(work, "qual", "qualification.json")


def qualify_with(config, now=NOW, artifact=ARTIFACT):
    with open(config_path, "w", encoding="utf-8") as fh:
        json.dump(config, fh, ensure_ascii=False)
    cmd = [qualify, "--config", config_path, "--now", now]
    if artifact:
        cmd += ["--artifact", artifact]
    code, out = run(cmd)
    return code, json.loads(out)


def states(report):
    return {c["id"]: (c["state"], c["reasons"]) for c in report["claims"]}


# 3. The demo itself: every piece of evidence is a fixture and the model was not measured, so nothing
# is 適合 and each claim says why.
code, report = qualify_with(sample)
NM = "version-not-measured:model"
want = {"AC-PROC-001": ("未確認", [NM, "fixture-only:release-gate"]),
        "AC-PROC-002": ("未確認", [NM, "fixture-only:distribution-evidence"]),
        "AC-PROC-003": ("未確認", [NM, "fixture-only:run-record"]),
        "AC-PRIV-005": ("未確認", [NM, "fixture-only:run-record"]),
        "AC-SPEC-001": ("未確認", [NM, "fixture-only:release-gate"]),
        "AC-SPEC-002": ("対象外", [])}
record("demo: fixture evidence leaves every claim 未確認, never 適合",
       code == 1 and report["overall"] == "未確認" and report["reasons"] == [NM] and states(report) == want, (code, report))
record("demo: the report names the fixture environment",
       all(c["environments"] == ["fixture"] for c in report["claims"] if c["id"] != "AC-SPEC-002"), report)
print("demo report: " + json.dumps(report, ensure_ascii=False, sort_keys=True))

# 4. The rules. "real" below is a synthetic label to exercise the rule, not a run in a real VM or CI.
real = copy.deepcopy(sample)
# A fictional measured model version, in this synthetic input only.
for versions in (real["supported_versions"], real["target"]["versions"]):
    versions["model"] = "fictional-model-1 (synthetic measured value)"
for claim in real["claims"]:
    for item in claim.get("evidence", []):
        item["environment"] = "real-ci"
code, report = qualify_with(real)
record("rule: same digest, verified evidence and a separate evaluator give 適合",
       code == 0 and report["overall"] == "適合" and report["reasons"] == []
       and all(s == ("適合", []) for i, s in states(report).items() if i != "AC-SPEC-002"), (code, report))


def variant(change):
    config = copy.deepcopy(real)
    change(config)
    return config


def claim(config, claim_id):
    return next(c for c in config["claims"] if c["id"] == claim_id)


def expect(name, config, claim_id, state, reason, overall=None, **kw):
    code, report = qualify_with(config, **kw)
    got = states(report).get(claim_id)
    ok = (code == 1 and report["overall"] == (overall or ("不適合" if state == "不適合" else "未確認"))
          and got is not None and got[0] == state and reason in got[1])
    record(name, ok, (code, report))
    return report


expect("rule: evaluator is the development executor",
       variant(lambda c: claim(c, "AC-PROC-001")["verdict"].update(evaluator=c["development_executor"])),
       "AC-PROC-001", "未確認", "evaluator-is-executor")
expect("rule: missing limits",
       variant(lambda c: claim(c, "AC-PROC-003").pop("limits")), "AC-PROC-003", "未確認", "missing-field:limits")
report = expect("rule: missing adopter approver blocks every claim",
                variant(lambda c: c["adopter_approval"].pop("approver")),
                "AC-PROC-002", "未確認", "missing-field:adopter_approval.approver")
record("rule: a global blocker leaves no claim 適合", all(c["state"] != "適合" for c in report["claims"]), report)
expect("rule: expired evidence", real, "AC-PROC-001", "未確認", "expired:release-gate", now="2027-02-26T00:00:00Z")
expect("rule: the adopter approval is past its review date", real, "AC-PROC-001", "未確認",
       "approval-review-overdue", now="2027-02-25T06:00:00Z")
expect("rule: validity window over 90 days",
       variant(lambda c: claim(c, "AC-PROC-002")["evidence"][0].update(expires_at="2027-03-01T12:00:00Z")),
       "AC-PROC-002", "未確認", "validity-too-long:distribution-evidence")
report = expect("rule: open egress is forbidden", variant(lambda c: c["settings"].update(egress="open")),
                "AC-PRIV-005", "不適合", "forbidden-config:egress")
record("rule: a forbidden setting blocks the other claims too",
       states(report)["AC-PROC-001"] == ("未確認", ["forbidden-config:egress"]), report)
expect("rule: a forbidden setting that no adopted claim names still blocks 適合",
       variant(lambda c: c["settings"].update(push_to_default_branch=True)),
       "AC-PROC-001", "未確認", "forbidden-config:push_to_default_branch")
expect("rule: a missing setting is not taken as allowed",
       variant(lambda c: c["settings"].pop("auto_merge")), "AC-PROC-001", "未確認", "missing-field:settings.auto_merge")
expect("rule: evidence about another artifact digest",
       variant(lambda c: claim(c, "AC-PROC-003")["evidence"][0].update(subject_digest="sha256:" + "1" * 64)),
       "AC-PROC-003", "未確認", "digest-mismatch:run-record")
other = os.path.join(work, "other.tar.gz")
with open(other, "wb") as fh:
    fh.write(b"another artifact\n")
expect("rule: the artifact on disk is not the target digest", real, "AC-PROC-001", "未確認",
       "artifact-digest-mismatch", artifact=other)
expect("rule: target versions differ from the supported versions",
       variant(lambda c: c["target"]["versions"].update(harness="Claude Code 2.0.0")),
       "AC-PROC-001", "未確認", "version-mismatch:harness")
expect("rule: AC-SPEC claim without the requirement trace",
       variant(lambda c: claim(c, "AC-SPEC-001").pop("trace")), "AC-SPEC-001", "未確認", "missing-field:trace")
expect("rule: 対象外 approved by the development executor",
       variant(lambda c: claim(c, "AC-SPEC-002")["not_applicable"].update(approver=c["development_executor"])),
       "AC-SPEC-002", "未確認", "approver-is-executor")
expect("rule: the evaluator did not judge 適合",
       variant(lambda c: claim(c, "AC-PROC-002")["verdict"].update(state="未確認")),
       "AC-PROC-002", "未確認", "not-judged-suitable")
expect("rule: the evaluator judged 不適合",
       variant(lambda c: claim(c, "AC-PROC-002")["verdict"].update(state="不適合")),
       "AC-PROC-002", "不適合", "evaluator-unsuitable")
expect("rule: a claim the adopter did not approve",
       variant(lambda c: c["adopter_approval"]["claims"].remove("AC-PRIV-005")),
       "AC-PRIV-005", "未確認", "not-approved")

# A checker output changed after the evaluator recorded it is not that evidence, pass or fail.
tampered = os.path.join(evidence_dir, "run-record.json")
with open(tampered, encoding="utf-8") as fh:
    original = fh.read()
with open(tampered, "w", encoding="utf-8") as fh:
    fh.write(original.replace('"pass"', '"pass" '))
expect("rule: evidence changed after it was recorded", real, "AC-PROC-003", "未確認", "evidence-tampered:run-record")
with open(tampered, "w", encoding="utf-8") as fh:
    fh.write(original)

# A failed gate (its check run is on another commit) is 不適合, not 未確認.
code, out = gate("2" * 40, "release-gate-stale")
record("rule: the gate refuses a check run on another commit", code == 1, out)
stale = variant(lambda c: claim(c, "AC-PROC-001")["evidence"][0].update(
    checker_output="evidence/release-gate-stale.json",
    sha256=sha256_file(os.path.join(evidence_dir, "release-gate-stale.json"))))
expect("rule: failed evidence is 不適合", stale, "AC-PROC-001", "不適合", "evidence-failed:release-gate")
expect("rule: missing evidence file",
       variant(lambda c: claim(c, "AC-PROC-001")["evidence"][0].update(checker_output="evidence/none.json")),
       "AC-PROC-001", "未確認", "evidence-missing:release-gate")

# mid1: evidence must be a known kind, may back only its own claims, and must have its checker's shape.
expect("rule: unknown evidence kind",
       variant(lambda c: claim(c, "AC-PROC-001")["evidence"][0].update(kind="made-up")),
       "AC-PROC-001", "未確認", "evidence-invalid:made-up")
expect("rule: a run record does not back AC-PROC-001",
       variant(lambda c: claim(c, "AC-PROC-001")["evidence"].__setitem__(0, copy.deepcopy(claim(c, "AC-PROC-003")["evidence"][0]))),
       "AC-PROC-001", "未確認", "evidence-not-for-claim:run-record")


def bare_output(name, content):
    path = os.path.join(evidence_dir, name)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(content)
    return {"checker_output": "evidence/" + name, "sha256": sha256_file(path)}


bare = bare_output("bare.json", '{"verdict": "pass", "reasons": []}')
for cid in ("AC-PROC-001", "AC-PROC-002", "AC-PROC-003"):
    kind = claim(real, cid)["evidence"][0]["kind"]
    expect("rule: a bare pass is not %s output" % kind,
           variant(lambda c, cid=cid: claim(c, cid)["evidence"][0].update(bare)), cid, "未確認", "evidence-invalid:" + kind)
gate_other = bare_output("gate-other.json", json.dumps({"verdict": "pass", "target_sha": "4" * 40, "reasons": []}))
expect("rule: a gate pass about another commit",
       variant(lambda c: claim(c, "AC-PROC-001")["evidence"][0].update(gate_other)),
       "AC-PROC-001", "未確認", "digest-mismatch:release-gate")
expect("rule: release-gate evidence needs the target commit SHA",
       variant(lambda c: c["target"].pop("source_sha")), "AC-PROC-001", "未確認", "missing-field:target.source_sha")
with open(os.path.join(evidence_dir, "distribution-evidence.json"), encoding="utf-8") as fh:
    dist = json.load(fh)
dist_other = bare_output("dist-other.json", json.dumps(dict(dist, artifact_digest="sha256:" + "5" * 64)))
expect("rule: a distribution pass about another artifact",
       variant(lambda c: claim(c, "AC-PROC-002")["evidence"][0].update(dist_other)),
       "AC-PROC-002", "未確認", "digest-mismatch:distribution-evidence")
inconsistent = bare_output("record-inconsistent.json", json.dumps({"verdict": "pass", "reasons": ["x"], "info": []}))
expect("rule: a pass with reasons is not a checker output",
       variant(lambda c: claim(c, "AC-PROC-003")["evidence"][0].update(inconsistent)),
       "AC-PROC-003", "未確認", "evidence-invalid:run-record")

# mid2: the approved claims must be a list of ids; a string would approve by substring.
code, report = qualify_with(variant(lambda c: c["adopter_approval"].update(claims=" ".join(c["adopter_approval"]["claims"]))))
record("rule: adopter_approval.claims as a string fails closed",
       code == 1 and report["overall"] == "未確認" and report["reasons"][0].startswith("invalid-input:"), (code, report))

# mid3: identities match regardless of case and surrounding spaces.
expect("rule: evaluator differs from the executor only in case and spaces",
       variant(lambda c: claim(c, "AC-PROC-001")["verdict"].update(evaluator="  " + c["development_executor"].upper() + " ")),
       "AC-PROC-001", "未確認", "evaluator-is-executor")
expect("rule: approver differs from the executor only in case",
       variant(lambda c: c["adopter_approval"].update(approver=c["development_executor"].upper())),
       "AC-PROC-001", "未確認", "approver-is-executor")

# mid4: 対象外 only from the adopter, for an approved claim, and never against a forbidden setting.
expect("rule: 対象外 approved by someone other than the adopter",
       variant(lambda c: claim(c, "AC-SPEC-002")["not_applicable"].update(approver="someone-else")),
       "AC-SPEC-002", "未確認", "not-applicable-not-by-adopter")
code, report = qualify_with(variant(lambda c: claim(c, "AC-SPEC-002")["not_applicable"].update(approver=" OWNER-A (FICTIONAL) ")))
record("rule: 対象外 approver matches the adopter regardless of case",
       code == 0 and states(report)["AC-SPEC-002"] == ("対象外", []), (code, report))
expect("rule: 対象外 for a claim the adopter did not approve",
       variant(lambda c: c["adopter_approval"]["claims"].remove("AC-SPEC-002")),
       "AC-SPEC-002", "未確認", "not-approved")


def egress_not_applicable(c):
    c["settings"]["egress"] = "open"
    entry = claim(c, "AC-PRIV-005")
    entry.clear()
    entry.update(id="AC-PRIV-005", applicable=False,
                 not_applicable={"reason": "no egress claim", "approver": "owner-a (fictional)"})


expect("rule: a forbidden setting makes the claim 不適合, not 対象外", variant(egress_not_applicable),
       "AC-PRIV-005", "不適合", "forbidden-config:egress")

# A claim ID with a trailing newline is not the same claim: it fails closed instead of escaping the
# forbidden-setting rule as 対象外.
def newline_id(c):
    egress_not_applicable(c)
    claim(c, "AC-PRIV-005")["id"] = "AC-PRIV-005\n"
    c["adopter_approval"]["claims"].remove("AC-PRIV-005")
    c["adopter_approval"]["claims"].append("AC-PRIV-005\n")


code, report = qualify_with(variant(newline_id))
record("rule: a claim id with a trailing newline fails closed",
       code == 1 and report["overall"] == "未確認" and report["reasons"][0].startswith("invalid-input:"), (code, report))

# 対象外 needs the settings and the adopter approval to be complete and current.
def na_without_settings(c):
    claim(c, "AC-SPEC-002")
    del c["settings"]["egress"]


expect("rule: 対象外 while a setting is missing", variant(na_without_settings),
       "AC-SPEC-002", "未確認", "missing-field:settings.egress")
expect("rule: 対象外 after the approval review date",
       variant(lambda c: c["adopter_approval"].update(review_by="2026-11-01T00:00:00Z")),
       "AC-SPEC-002", "未確認", "approval-review-overdue")

# Identities match after Unicode normalization: full-width and zero-width variants are the executor.
for name, spoof in (("full-width", lambda ex: "\uff41" + ex[1:]), ("zero-width", lambda ex: ex[:3] + "\u200b" + ex[3:])):
    expect("rule: evaluator spoofs the executor with a %s character" % name,
           variant(lambda c, spoof=spoof: claim(c, "AC-PROC-001")["verdict"].update(evaluator=spoof(c["development_executor"]))),
           "AC-PROC-001", "未確認", "evaluator-is-executor")

# mid5: a version that says it was not measured cannot support 適合.
for value in ("not measured", "未確認", "unknown", "NOT  MEASURED", "not_measured", "n/a", "TBD", "-", "??",
              "未実施", "不明", "\uff55\uff4e\uff4b\uff4e\uff4f\uff57\uff4e", "unk\u200bnown"):
    def unmeasured(c, value=value):
        c["supported_versions"]["os"] = c["target"]["versions"]["os"] = value
    expect("rule: a %r version" % value, variant(unmeasured), "AC-PROC-001", "未確認", "version-not-measured:os")

# low: timestamps and evidence paths.
expect("rule: evaluated in the future",
       variant(lambda c: claim(c, "AC-PROC-001")["verdict"].update(evaluated_at="2026-12-01T00:00:00Z")),
       "AC-PROC-001", "未確認", "evaluated-in-future")
expect("rule: evaluated before the evidence was collected",
       variant(lambda c: claim(c, "AC-PROC-001")["verdict"].update(evaluated_at="2026-11-27T11:00:00Z")),
       "AC-PROC-001", "未確認", "evaluated-before-evidence:release-gate")
expect("rule: approval dated in the future",
       variant(lambda c: c["adopter_approval"].update(approved_at="2026-12-01T00:00:00Z")),
       "AC-PROC-001", "未確認", "approval-in-future")
for value in ("yesterday", "yesterdayZ"):
    code, report = qualify_with(variant(lambda c, value=value: claim(c, "AC-PROC-001")["verdict"].update(evaluated_at=value)))
    record("rule: a non-ISO evaluated_at %r fails closed" % value,
           code == 1 and report["reasons"][0].startswith("invalid-input:"), (code, report))
outside = os.path.join(work, "outside.json")
shutil.copy(os.path.join(evidence_dir, "release-gate.json"), outside)
# The last two stay inside the directory once resolved, but are refused as written.
for path in (outside, "../outside.json", "evidence/../../outside.json",
             "evidence/../evidence/release-gate.json", os.path.join(evidence_dir, "release-gate.json")):
    expect("rule: evidence path %s leaves the configuration's directory" % path,
           variant(lambda c, path=path: claim(c, "AC-PROC-001")["evidence"][0].update(checker_output=path)),
           "AC-PROC-001", "未確認", "evidence-path-outside:release-gate")
os.symlink(outside, os.path.join(evidence_dir, "link.json"))
expect("rule: evidence symlinked out of the configuration's directory",
       variant(lambda c: claim(c, "AC-PROC-001")["evidence"][0].update(checker_output="evidence/link.json")),
       "AC-PROC-001", "未確認", "evidence-path-outside:release-gate")

# Unreadable input fails closed: 未確認 with an invalid-input reason, never a traceback or 適合.
with open(config_path, "w", encoding="utf-8") as fh:
    fh.write('{"schema": "aidd-qualification/v1", "claims": [')
code, out = run([qualify, "--config", config_path, "--now", NOW])
report = json.loads(out)
record("rule: unreadable configuration fails closed",
       code == 1 and report["overall"] == "未確認" and report["reasons"][0].startswith("invalid-input:"), (code, out))
dup = variant(lambda c: c["claims"].append(copy.deepcopy(c["claims"][0])))
code, report = qualify_with(dup)
record("rule: a duplicated claim fails closed",
       code == 1 and report["overall"] == "未確認" and report["reasons"][0].startswith("invalid-input:"), (code, report))

print("qualification-test: %d checks ok" % len(checks))
PY

echo "qualification-test: ok"
