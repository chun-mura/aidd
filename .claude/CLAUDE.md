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

The separate `contract-tests` job runs all five scripts below on both `ubuntu-latest` and `macos-latest`
with Python 3.12. Its OS × script matrix reports 10 independent results, has a 10-minute limit per job,
and uses `fail-fast: false` so a failed test does not cancel the other combinations. A script's nonzero
exit fails its job. Each job uses a fresh temporary root for HOME, TMPDIR, CLAUDE_CONFIG_DIR and
AIDD_TEST_STATE_DIR, unsets CLAUDE_PROJECT_DIR, ignores global/system Git configuration, and removes
only its own root on exit. Tests need Bash, Python, Git and standard Unix tools; they use fake hook
events, throwaway repositories/settings and their own child processes, without invoking a
model CLI or writing to GitHub.

There is no `package.json`/Makefile/test runner. The contract tests are plain bash scripts run directly
in CI and locally:

```bash
bash tests/command-contract-test.sh      # grep-asserts exact phrases exist in skills/design-review/SKILL.md, agents/reviewer.md, agents/refuter.md, skills/adr/SKILL.md, skills/issue-implement/SKILL.md, skills/design-doc/SKILL.md, skills/test-perspectives/SKILL.md, skills/issue-split/SKILL.md
bash tests/hook-contract-test.sh         # feeds fake hook-event JSON into hooks/scripts/*.sh via stdin, asserts output
bash tests/redundancy-contract-test.sh   # asserts removed assets stay removed and de-duplication boundaries hold
bash tests/consumer-path-leak-test.sh   # throwaway consumer repo: files under .aidd/ and aidd docs with a local path are denied by tool-reminder.sh; <USER>/~ pass; templates/check-local-paths.sh catches a committed one
bash tests/session-start-test.sh         # asserts session-start.sh injects its short nudges and honors the opt-out
```

For local runs, isolate HOME, CLAUDE_CONFIG_DIR and AIDD_TEST_STATE_DIR as CI does; unset
CLAUDE_PROJECT_DIR and ignore global/system Git configuration. Never point tests at another session's
state. On macOS, bare `mktemp -d` may ignore TMPDIR and use `/var/folders`; if the sandbox disallows that
directory, use an allowed execution environment rather than treating the sandbox restriction as a test failure.

These are **not** a general-purpose test framework — some grep for literal strings that must appear in specific
prompt files; `hook-contract`, `consumer-path-leak` and `session-start` execute the scripts. If you edit
`skills/design-review/SKILL.md`, `agents/reviewer.md`, `agents/refuter.md`, `skills/adr/SKILL.md`,
`skills/issue-implement/SKILL.md`, `skills/design-doc/SKILL.md`, `skills/test-perspectives/SKILL.md`, `skills/issue-split/SKILL.md`,
`templates/design-perspectives.md.template`,
`templates/CLAUDE.md.template`, `templates/check-local-paths.sh` (also run by `consumer-path-leak-test.sh`), `hooks/hooks.json`, `hooks/scripts/*.sh`,
or any command/skill/agent frontmatter, run the matching test script — a wording
change can silently break the contract. CI runs these five scripts automatically; still run the matching
tests locally before committing. When adding a test script, update the workflow matrix and this list together.

`claude plugin validate . --strict` requires the `claude` CLI on PATH (`npm install -g @anthropic-ai/claude-code`
if missing) and validates both `.claude-plugin/marketplace.json` and `.claude-plugin/plugin.json`.

## Adding a user-invoked skill

There is no `commands/` directory. A user-invoked task goes in `skills/<name>/SKILL.md` (same as reqd / stdd / uidd).
Do not add a `commands/` file, not even a stub. Claude Code invokes it as `/aidd:<name>` through
the skill's `name:` frontmatter.

- Frontmatter: `name: <name>`, `description`, `disable-model-invocation: true`, and
  `argument-hint` if it takes arguments.
- Do not add a `skills` key to `.claude-plugin/plugin.json`; Claude Code reads `skills/` by default.
- Auto-trigger skills (`adr-recall` and the others) keep auto-start; do not give them
  `disable-model-invocation`.
- One exception: `test-perspectives`, `design-doc` and `design-review` have no
  `disable-model-invocation` and no gate. `issue-implement` and the
  `session-start.sh` / `tool-reminder.sh` nudges tell the model to run them, and a gate's `ask`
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
  everything else is advisory text a model can ignore. `hooks.json` wires 4 entries across 3 events to 3 scripts:
  - `session-start.sh` (SessionStart): injects a one-time short nudge and detects missing `superpowers` plugin
  - `tool-reminder.sh` (PreToolUse + PostToolUse, matcher `Bash`): the single Bash dispatcher.
    It splits the command (quotes, `&&`/`;`, comments, control keywords, `cd`, `git -C`, wrappers incl. `xargs`,
    `sh -c`/`bash -c`/`eval` strings, git aliases), collects every
    matching check, and emits one JSON: the original nudges (test-perspectives, Japanese PR/issue text, post-push
    PR sync; the Japanese nudge stays quiet only when every given `--title`/`--body`/`--body-file`/heredoc body
    holds kana or kanji, and it reads a body file — a regular file, the first 64 KiB, at most 3, 1 s in all —
    only when the run has no denial, so a hanging read cannot drop a denial), denial of work-losing git operations and unnamed
    staging, denial of a force push to / remote delete of the default branch (the remote's `HEAD` if it
    exists, plus `main`/`master` always; a destination with `$`/backquote is denied; work-branch force pushes pass), main-tree sharing warning, search-before-`gh issue create` gate, optional required-label gate, one listing of the files a commit can take
    (`git commit`, the `--continue` of cherry-pick/revert/merge/rebase/am, `git am <patch>`; staged files and those the
    same command's `git add`/`git commit -a`/paths will stage, read in full, links by their target text, submodules
    skipped) feeding a deny of the hook user's own home path in any file (`$HOME`, its
    realpath, or Claude Code's temp dir form with `/` and `.` as `-`; skipped when HOME is `/` or one level deep) and of
    local temp paths / any `/Users/<name>` in the files aidd writes (`.aidd/`, `docs/design|adr|test-perspectives|requirements/`);
    reasons give file:line only; fails closed, with a reason naming the cause, on a directory or path it cannot expand
    (`$`, backquote, `~user`, braces), a separately named repository/index (`--git-dir`, `GIT_DIR` and the like set for
    the command), arguments it cannot see (`xargs`, `git am` from stdin), interactive staging, a git failure or 20 s). A denial of a command that joins more
    than one operation ends with a note that none of them ran (reflux #219). Commands without a `git`/`gh` word exit
    before python starts. Don't split it back out without checking `docs/superpowers/specs/2026-07-18-token-optimization-design.md`
  - `write-guard.sh` (PreToolUse, matcher `Write|Edit|NotebookEdit`): acts only on files that don't exist yet —
    denies names the sandbox usually can't read back
  `tool-reminder.sh` and `write-guard.sh` resolve paths from the hook input's `cwd`, not `CLAUDE_PROJECT_DIR` (which
  stays on the main checkout inside a worktree); `session-start.sh` uses `${CLAUDE_PROJECT_DIR:-$PWD}`.
  All hook writes are confined to `~/.claude/aidd/` — no network calls, no writes elsewhere.
- **Templates** (`templates/*.template`) are copied into a *consumer* project (e.g.
  `.aidd/design-perspectives.md.template` → consumer's `.aidd/design-perspectives.md`), not used in this repo
  directly, except that `tests/redundancy-contract-test.sh` asserts invariants about their content (e.g. no
  `## セキュリティ` section, since security perspectives were centralized into Agent 6 / `security-reviewer`),
  and `templates/check-local-paths.sh` is shellchecked and run by CI.

### The design-review pipeline (`skills/design-review/SKILL.md`)

This is the most structurally complex asset — read the file itself before modifying it, but the shape is:

1. **Flag parsing**: `--depth=standard|deep` (default `standard`), `--review-delta=<range>` (re-review limited to
   the diff since the last review), `--verify-sources`, `--security`/`--no-security` are stripped from `$ARGUMENTS`
   before anything is dispatched to agents.
2. **Dismissed-findings intake**: reads consumer's `.aidd/review-dismissed.md` if present, passes it to every
   reviewer so previously user-approved dismissals aren't re-reported.
3. **Parallel dispatch, single message**: up to 6 `aidd:reviewer`/specialist agents fire together —
   Agent 1 (structure), Agent 2 (data/error handling), Agent 3 (pragmatism/YAGNI/ops), Agent 4 (project-specific,
   only if consumer has `.aidd/design-perspectives.md` — never carries security perspectives), Agent 5
   (`aidd:source-verifier`, only with `--verify-sources`), Agent 6 (`aidd:security-reviewer`, STRIDE, only if the
   design crosses a trust boundary or stores sensitive data in files, logs, or caches — decided semantically by the main loop, not by keyword match; forced/suppressed
   by `--security`/`--no-security`).
   Only a small target (1 file, or a summary under 100 lines) may shortcut to a direct in-context review — except
   when `--verify-sources` is set, which always forces the full parallel path (to guarantee Agent 5 runs). The shortcut
   skips only the reviewer dispatch: a target that meets the Agent 6 condition still gets Agent 6 (#200). A large
   target (over 5 files or 3000 lines total) is instead split across multiple agents per perspective group.
4. **Refutation stage**: `aidd:refuter` (sonnet) runs only if any high/mid findings exist, and only receives the
   findings + citations + minimal related paths (not the whole target again). `low` findings and Agent 5 output
   skip refutation entirely.
5. **Arbitration**: `aidd:design-arbiter` (opus, fixed regardless of main-loop model). In `standard`, high/mid
   surviving refutation are reported directly; the arbiter runs only on cross-agent contradiction or when Agent 5
   ran. In `deep`, it also runs whenever high/mid survive refutation. Skipping the arbiter for surviving high/mid is
   the main token-saving mechanism of `standard` vs `deep`.
6. Findings needing a code-level security audit after implementation are pointed at `/security-review` (a
   *different*, code-diff-focused tool) — Agent 6 only covers the design document, not implementation.

## Dependency on `superpowers`

`.claude-plugin/plugin.json` declares `superpowers@superpowers-marketplace` as a hard dependency (auto-installed
on `/plugin install aidd@aidd`, requires Claude Code v2.1.110+). The split of responsibility (see
`docs/tips/superpowers-usage.md` and README's scope-boundary bullets) is: **aidd owns design/review/ADR/process
enforcement; superpowers owns implementation-phase skills** (brainstorming, TDD, debugging, plan-writing). Do not
duplicate superpowers skills here — if a superpowers skill is renamed/removed upstream, `session-start.sh`'s
best-effort detection (checking `~/.claude/plugins/installed_plugins.json` for a `superpowers@` entry, non-blocking)
is the only fallback.

## Design docs

`docs/superpowers/specs/*.md` hold the design rationale for major changes (dated filenames). Check the most
recent one before restructuring the design-review pipeline, hooks consolidation, or the redundancy-removal work —
they explain *why* something was consolidated/removed, which the code/prompts alone don't show.
