# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repository is

`aidd` is a Claude Code **plugin** (not an app): a knowledge base of task-specific slash commands, subagent
definitions, skills, hooks, and templates for AI-driven development (design review, ADR, test perspectives,
etc.). There is no build step and no application runtime — the "product" is the Markdown/JSON/shell assets
themselves, consumed by another Claude Code session that installs this plugin. `README.md` is the canonical
index of every asset; when you add or remove an agent/skill/hook, update that index, bump `version` in
`.claude-plugin/plugin.json`, and add a `CHANGELOG.md` entry (operating rule 3, see README "運用ルール").

## Commands (verified against `.github/workflows/validate.yml`)

CI keeps the following four checks in the Ubuntu-only `validate` job, in order (after checkout):

```bash
bash templates/check-local-paths.sh              # fail if a tracked file holds a local home path (/Users/<name>/, -Users-<name>-); the same file consumers copy, so aidd's CI runs what it ships
shellcheck hooks/scripts/*.sh templates/*.sh
npm install -g @anthropic-ai/claude-code       # install the claude CLI
claude plugin validate . --strict              # validates .claude-plugin/marketplace.json + plugin.json
```

The separate `contract-tests` job runs all four scripts below on `ubuntu-latest`, and the two that run the
hook scripts (`hook-contract`, `consumer-path-leak`) also on `macos-latest` (BSD tools, `/private`
symlinks), with Python 3.12. Its matrix reports 6 independent results, has a 10-minute limit per job,
and uses `fail-fast: false` so a failed test does not cancel the other combinations. A script's nonzero
exit fails its job. Each job uses a fresh temporary root for HOME, TMPDIR and CLAUDE_CONFIG_DIR, unsets CLAUDE_PROJECT_DIR, ignores global/system Git configuration, and removes
only its own root on exit. Tests need Bash, Python, Git and standard Unix tools; they use fake hook
events, throwaway repositories/settings and their own child processes, without invoking a
model CLI or writing to GitHub.

There is no `package.json`/Makefile/test runner. The contract tests are plain bash scripts run directly
in CI and locally:

```bash
bash tests/command-contract-test.sh      # grep-asserts short core phrases (and phrases that must stay absent) in skills/design-review/SKILL.md, agents/refuter.md, agents/source-verifier.md, skills/adr/SKILL.md, skills/issue-implement/SKILL.md (and its references/ambiguity-severity.md), skills/design-doc/SKILL.md, skills/test-perspectives/SKILL.md (and its references/derivation-table.md), skills/issue-split/SKILL.md
bash tests/hook-contract-test.sh         # feeds fake hook-event JSON into hooks/scripts/*.sh via stdin, asserts output
bash tests/redundancy-contract-test.sh   # asserts removed assets stay removed and de-duplication boundaries hold
bash tests/consumer-path-leak-test.sh   # throwaway consumer repo: files under .aidd/ and aidd docs with a local path are denied by tool-reminder.sh; <USER>/~ pass; templates/check-local-paths.sh catches a committed one
```

For local runs, isolate HOME, TMPDIR and CLAUDE_CONFIG_DIR as CI does; unset
CLAUDE_PROJECT_DIR and ignore global/system Git configuration. Never point tests at another session's
state. On macOS, bare `mktemp -d` may ignore TMPDIR and use `/var/folders`; if the sandbox disallows that
directory, use an allowed execution environment rather than treating the sandbox restriction as a test failure.

These are **not** a general-purpose test framework — some grep for literal strings that must appear in specific
prompt files (pin a rule by a short core phrase, not a whole sentence, so rewording does not fail CI; pin a removed
rule with a "fails if present" check); `hook-contract` and `consumer-path-leak` execute the scripts. If you edit
`skills/design-review/SKILL.md`, `agents/refuter.md`, `agents/source-verifier.md`, `skills/adr/SKILL.md`,
`skills/issue-implement/SKILL.md`, `skills/issue-implement/references/ambiguity-severity.md`, `skills/design-doc/SKILL.md`,
`skills/test-perspectives/SKILL.md`, `skills/test-perspectives/references/derivation-table.md`, `skills/issue-split/SKILL.md`,
`templates/design-perspectives.md.template`,
`templates/CLAUDE.md.template`, `templates/check-local-paths.sh` (also run by `consumer-path-leak-test.sh`), `hooks/hooks.json`, `hooks/scripts/*.sh`,
or any command/skill/agent frontmatter, run the matching test script — a wording
change can silently break the contract. CI runs these four scripts automatically; still run the matching
tests locally before committing. When adding a test script, update the workflow matrix and this list together.

`claude plugin validate . --strict` requires the `claude` CLI on PATH (`npm install -g @anthropic-ai/claude-code`
if missing) and validates both `.claude-plugin/marketplace.json` and `.claude-plugin/plugin.json`.

## Adding a user-invoked skill

There is no `commands/` directory. A user-invoked task goes in `skills/<name>/SKILL.md`.
Do not add a `commands/` file, not even a stub. Claude Code invokes it as `/aidd:<name>` through
the skill's `name:` frontmatter.

- Frontmatter: `name: <name>`, `description`, `disable-model-invocation: true`, and
  `argument-hint` if it takes arguments.
- Do not add a `skills` key to `.claude-plugin/plugin.json`; Claude Code reads `skills/` by default.
- Auto-trigger skills (`adr-recall` and the others) keep auto-start; do not give them
  `disable-model-invocation`.
- One exception: `test-perspectives`, `design-doc` and `design-review` have no
  `disable-model-invocation` and no gate. `issue-implement` tells the model to run them, and a gate's `ask`
  acts as a deny under `claude -p`, so a gate would keep non-interactive hosts stuck (#196). They only
  create new files (design-review writes nothing), so the reason other skills stay user-only — not
  letting the model start edits to existing canonical text on its own — does not apply. Their
  `description` says when not to use them.
  `tests/command-contract-test.sh` holds the allowlist of model-invocable skills. Design: `docs/superpowers/specs/2026-11-28-model-invocable-design-skills-design.md`.

## Architecture: how the asset types relate

- **Commands** (`commands/*.md`) are gone. User-invoked entry points are the skills listed
  below. Claude Code invokes them as `/aidd:<name>`. Most don't do the work themselves — they
  orchestrate **agents** (`agents/*.md`) via parallel `Task`/dispatch, one message per wave,
  passing only the target + assigned perspective (never the full agent/command definition
  text, to keep dispatch payloads small).
- **User-invoked skills** (`skills/design-review/`, `skills/issue-split/`, `skills/adr/`, `skills/design-doc/`, `skills/issue-implement/`, `skills/test-perspectives/`) are the same kind of entry point.
  They carry `disable-model-invocation: true`, except
  `test-perspectives` / `design-doc` / `design-review` (model-invocable), see above.
- **Auto-trigger skills** (`skills/adr-recall/` and the others) fire based on their `description`
  frontmatter matching the situation. They hold *reusable* judgment logic that would otherwise be
  duplicated across commands.
- **Hooks** (`hooks/hooks.json` + `hooks/scripts/*.sh`) are the only assets with actual enforcement power —
  everything else is advisory text a model can ignore. They only deny; they inject no context and write no
  files. `hooks.json` wires 2 PreToolUse entries to 2 scripts:
  - `tool-reminder.sh` (matcher `Bash`): the single Bash dispatcher. It splits the command (quotes, `&&`/`;`,
    comments, control keywords, `cd`, `git -C`, wrappers incl. `xargs`, `sh -c`/`bash -c`/`eval` strings, git
    aliases) and emits one JSON with every denial: work-losing git operations and unnamed staging; a force push to /
    remote delete of the default branch (the remote's `HEAD` if it exists, plus `main`/`master` always; a destination
    with `$`/backquote is denied; work-branch force pushes pass); and a `git commit` (incl. the `--continue` of
    cherry-pick/revert/merge/rebase/am and `git am <patch>`) whose files hold the hook user's own home path, or local
    temp paths / any `/Users/<name>` in the files aidd writes (`.aidd/`, `docs/design|adr|test-perspectives|requirements/`).
    The commit check fails closed on anything it cannot list or expand. A denial of a command that joins more than one
    operation ends with a note that none of them ran (reflux #219). Commands without a `git` word exit before python starts.
  - `write-guard.sh` (matcher `Write|Edit|NotebookEdit`): acts only on files that don't exist yet —
    denies names the sandbox usually can't read back
  Both resolve paths from the hook input's `cwd`, not `CLAUDE_PROJECT_DIR` (which stays on the main checkout
  inside a worktree).
- **Templates** (`templates/*.template`) are copied into a *consumer* project (e.g.
  `.aidd/design-perspectives.md.template` → consumer's `.aidd/design-perspectives.md`), not used in this repo
  directly, except that `tests/redundancy-contract-test.sh` asserts invariants about their content (e.g. no
  `## セキュリティ` section, since security perspectives were centralized into design-review's conditional security perspective),
  and `templates/check-local-paths.sh` is shellchecked and run by CI.

### The design-review pipeline (`skills/design-review/SKILL.md`)

Read the file itself before modifying it; the shape is (design: `docs/superpowers/specs/2026-12-13-slim-design-review-design.md`):

1. **Flags**: `--review-delta=<range>` and `--security`/`--no-security` are stripped from `$ARGUMENTS`. Any other
   `--` word (e.g. the removed depth and source-verification flags) is dropped and reported as a removed flag.
2. **Main-loop review**: the main loop reads the whole target and reviews it against the perspective list (構造,
   データとエラー, 実用性, the consumer's `.aidd/design-perspectives.md` if present — never security — and a
   conditional STRIDE security perspective, decided semantically, forced/suppressed by `--security`/`--no-security`).
   It also honours `.aidd/review-dismissed.md` and the re-review stop rule.
3. **External claims**: if the target makes claims about external services, APIs or libraries, `aidd:source-verifier`
   runs by default and checks them against the official source pages. A finding that calls such a claim wrong is
   withdrawn when source-verifier quotes the source and confirms the claim; an 未確認 claim does not withdraw it.
4. **Refutation**: `aidd:refuter` runs only if high/mid findings exist, with the findings, citations, minimal related
   paths and the source-verifier result. `low` findings and source-verifier verdicts skip refutation.
5. Findings needing a code-level security audit after implementation are pointed at `/security-review` (a
   *different*, code-diff-focused tool) — the security perspective only covers the design document.

## Dependency on `superpowers`

`.claude-plugin/plugin.json` declares `superpowers@superpowers-marketplace` as a hard dependency (auto-installed
on `/plugin install aidd@aidd`, requires Claude Code v2.1.110+). The split of responsibility (see
`docs/tips/superpowers-usage.md` and README's scope-boundary bullets) is: **aidd owns design/review/ADR/process
enforcement; superpowers owns implementation-phase skills** (brainstorming, TDD, debugging, plan-writing). Do not
duplicate superpowers skills here.

## Design docs

`docs/superpowers/specs/*.md` hold the design rationale for major changes (dated filenames). Check the most
recent one before restructuring the design-review pipeline, hooks consolidation, or the redundancy-removal work —
they explain *why* something was consolidated/removed, which the code/prompts alone don't show.
