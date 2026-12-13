# Changelog

Newest first. One entry per released version; the version matches `.claude-plugin/plugin.json`. Each release is tagged `v{version}` on `main`. Back-filled from commit subjects for 3.0.0 to 3.5.9.

## 3.9.0 — 2026-12-13
From an audit against Anthropic's harness and prompt anti-patterns (target: Claude Opus 5.5):
- **drift-watchdog agent retired.** Its checks were fixed shell commands with fixed thresholds, so they now run as plain shell in the boot hook: code commits since the conductor was touched (3), finished or missing track plans, pulse over 72 lines, relay over 12 entries. Silent when nothing is off; no model call. A stale pulse and an oversized hot set stay `/conductor`'s Step 4 warnings. Reaches projects with the next `/conductor-init` refresh or `/conductor-update`.
- **Light workflow template:** the "Plan Approach" step and the generic "verify it works / check for obvious regressions" lines are gone (current models plan and check unprompted); running the existing tests stays.
- **Strict workflow template:** no `CRITICAL:` shout; the miscounted "11-step" line, the "write the plan back" micro-steps, the Quality Gates list (it disagreed with Definition of Done; style and type checks moved into Done), the self-review checklist, and the generic Testing Requirements and Deployment Workflow sections are gone. Projects keep their own deploy flow under Local rules.
- Workflow templates reach new projects only; existing `workflow.md` files are project state and stay as they are.

## 3.8.3 — 2026-12-02
- **Boot hook in project threads.** Verified: a repo's SessionStart hook fires only when the session opens inside that repo. claude.ai project threads open in the folder above the repos, so the hook stayed silent there. The script now boots the repo it lives in when the session folder holds no conductor, so one line in the project instructions (`for f in */.claude/hooks/conductor-boot.sh; do [ -f "$f" ] && bash "$f"; done`) boots every repo in a thread. `/conductor-init` Step 11c tells the human the line.
- The boot script also reads an own-repo conductor (`pulse.md` at the repo root), and init copies it into a private conductor repo, which cloud sessions clone beside the code repo. Snapshots name their repo.

## 3.8.2 — 2026-12-01
- README: the fleet board, the Captain line and the seed command. ADR 0012 in the conductor repo.
- Upgrade reference: a missing comma in the Step 13b/13d/13e line.

## 3.8.1 — 2026-12-01
- `/conductor-init` Step 13e (fresh init, refresh, upgrade) adds this project's row to the fleet board when it has none, from the pulse's Captain line, and creates `Fleet.md` when missing. It never overwrites a row.
- `fleet-row.sh --seed ~/Projects` fills the board once for every conductor in a folder.

## 3.8.0 — 2026-12-01
- **Captain line.** Pulse gets one header line, `> **Captain:** 🔴/🟡/⚪ …`: what needs the human, if anything. 🔴 the work cannot move until they act, 🟡 when they have time, ⚪ nothing. `/checkpoint` derives it from Blockers, Next queue and open PRs, and never asks.
- **Fleet board.** New `/checkpoint` Step 6b writes this project's row in `Fleet.md` at the vault root (`~/Documents/Fleet.md`; `ORPHEUS_FLEET` overrides, `off` disables). It rewrites only its own row and creates the note when missing. Cloud sessions write through the vault connector when it is there, else put the row in the PR body. One page shows every project at a glance.

## 3.7.3 — 2026-12-01
Fixes from the first live run (Cassini):
- `/conductor-update` works in git worktrees (temp dir from `git rev-parse --git-dir`) and does its writes in its own worktree from `origin/main`, never in the human's checkout.
- Unstamped conductors: the shape is estimated from what is present and every CHANGELOG entry newer than it is read (Cassini was 3.1-shaped and lacked all of 3.6).
- Stops and asks when the pulse, relay or recent commits mention a rules change that is in no file yet.
- Step 4 table: `CLAUDE.md` fallback row; `index.md` handled line by line; `conductor/.gitignore` created when absent and treated as ❓ when a project rule governs ignore files.
- Quieter hands-off check; literal commit paths (zsh); template headers say v3.7.

## 3.7.2 — 2026-12-01
- **`/conductor-update`**, a third self-contained command emitted by `/conductor-init`. It reads the project's own rules first (Local rules, agent rules, local blocks, pulse) and stops when the moment is wrong, fetches the release and the stamp's base from the public repo by tag, and sorts every change into ✅ Safe (applied), 🔒 Local (kept) and ❓ Conflict (asked, one question each). It writes on a branch, stamps the new version and opens a PR; it never merges and never touches state files. Works in cloud sessions.
- The 🔔 boot line now points at `/conductor-update`.

## 3.7.1 — 2026-12-01
- **Local rules.** `workflow.md` gets a `## Local rules` section under the Two Laws: the project's own rules, each with a "Since" date. They win over the rest of the workflow, boot reads them with the Two Laws, and no refresh or update edits them. Refresh offers to add the empty section and to move existing custom rules in.
- **Local blocks in commands.** Lines between `<!-- local:start -->` and `<!-- local:end -->` in an emitted command belong to the project. Refresh no longer reports them as drift and carries them over on an overwrite.

## 3.7.0 — 2026-12-01
- **Version stamp.** `/conductor-init` writes `conductor/.orpheus-version` (the release this conductor matches) at the end of every fresh init, refresh and upgrade.
- **Update notice.** The boot hook (local and cloud) and `/conductor` compare the stamp with the latest release on GitHub and print one 🔔 line when a newer one is out. Read-only, 2–3 s cap, silent when offline; `ORPHEUS_UPDATE_CHECK=off` turns it off. Boot never updates anything.

## 3.6.0 — 2026-12-01
- **Boot diet.** `/conductor` reads only `## The Two Laws` from `workflow.md` and only `## Active` from `tracks.md`; the full workflow loads when work starts and the glossary moved to warm (naming, specs, domain questions). Target 150–250 lines per boot, hard ceiling 400. Older `workflow.md` files without the heading are read whole, with a warning; refresh offers to insert the section.
- drift-watchdog counts the whole boot hot set against 400 lines.
- **Boot hook for cloud sessions.** `/conductor-init` writes `.claude/hooks/conductor-boot.sh`, a SessionStart entry in `.claude/settings.json` (merged, never replaced) and a `CLAUDE.md` fallback line. Locally: a one-line reminder. In a cloud session (`CLAUDE_CODE_REMOTE=true`): a read-only hot-set snapshot plus thread rules.
- `/checkpoint` in a cloud session commits on the session branch and pushes it; no fold to `main`, the PR carries it.
- Not yet verified: that a repo's `.claude/settings.json` loads when a session opens in the parent folder of several repos.

## 3.5.13 — 2026-12-01
- `/checkpoint` stages by pathspec: its own writes plus the phone/vault edits `/conductor` saw at boot. Your live mid-session edits stay out and are listed.
- Fetch before folding; on `main`, merge `origin/main` (never rebase), keeping the fresh pulse and both relay sides.
- Work branches and worktrees: the checkpoint commit is cherry-picked onto `main` where it is checked out (or a temporary worktree), never a branch merge. A conflict leaves it safely on the branch.

## 3.5.12 — 2026-12-01
- New `protocols/conductor-writes.md`: one home for the glossary batch, the ADR test and batch, the index touch, the commit step and the question rule. `/grill` and `/new-track` point to it.
- `/grill` and `/new-track` commit only the files they wrote (pathspec), never all of `conductor/`.
- Conductor inbox: chat agents append dated notes to `conductor/inbox.md`; `/conductor` reads it at boot and `/checkpoint` folds it into pulse, relay, rules and ADRs, then empties it. Refresh offers the new index line.

## 3.5.11 — 2026-12-01
- CHANGELOG (back-filled from 3.0.0) and `RELEASING.md` added. Releases are tagged `v{version}`.
- `scripts/check.sh` fails when the top CHANGELOG entry doesn't match `plugin.json`.
- `scripts/check.sh` compares plugin-copy divergences against an exact list of expected lines, instead of any line that mentions `/conductor-init`.

## 3.5.10 — 2026-12-01
- Secrets ignore (ADR 0005) ships on fresh init and on every refresh or upgrade (`skills/conductor-init/scripts/secrets-gitignore.sh`).
- `/conductor` raises lessons mid-session; `/checkpoint` writes only the approved ones and never asks.
- `/checkpoint`: `behavioral.md` is created on first use and linked in the index; at its cap nothing is retired silently. Relay entries are prepended; archives use today's date.
- One ADR supersede rule: the new ADR carries `## Supersedes`.
- `/grill` edits `prd.md` in place (no `## Update` blocks). Active tracks use ▶️.
- Removed the unused `context-map.md` gate.

## 3.5.9 — 2026-12-01
- Kotlin + Compose style guide (`kotlin.md`).

## 3.5.8 — 2026-11-24
- `/conductor` boot checks `git status` in `conductor/` to pick up edits made from phone or vault.
- Dropped the "no command writes" rules on `project-context.md`, `docs/` and the scratchpad.

## 3.5.7 — 2026-10-22
- `/checkpoint` never asks about behavioral lessons.

## 3.5.6 — 2026-10-20
- Dropped the leftover "never on its own" `/checkpoint` wording.

## 3.5.5 — 2026-10-15
- `/conductor-init` refresh checks `index.md` lazy-link drift.

## 3.5.4 — 2026-10-15
- Bounded relay read at boot, checkpoint lazy-link flip, rules cap.
- `scripts/check.sh` release and template-sync checker.

## 3.5.3 — 2026-10-13
- Vaults link under `~/Documents/10 Projects`.

## 3.5.2 — 2026-10-09
- Dropped manual sign-off, git notes and emergency boilerplate.

## 3.5.1 — 2026-10-09
- 3.5.0 work restored without the `/checkpoint` lock.

## 3.5.0 — 2026-10-09 (reverted the same day)
- Skill-rules audit, `/checkpoint` user-only, init refresh path.

## 3.4.1 — 2026-09-29
- `/conductor-init` handles a private conductor repo.

## 3.4.0 — 2026-09-29
- `conductor/` can be its own repo; Orpheus's own state moved private.

## 3.3.2 — 2026-09-29
- Plugin description refreshed.

## 3.3.1 — 2026-09-15
- The vault IS the conductor: flat link, memory inside `conductor/`.

## 3.3.0 — 2026-09-15
- Obsidian vault wrapper (conductor + memory symlinks).

## 3.2.0 — 2026-09-15
- drift-watchdog background agent. Boot warns when the pulse is older than 14 days.

## 3.1.0 — 2026-08-05
- v3.1 conductor rebuild (ADR 0008). Public release: MIT license, README.

## 3.0.0 — 2026-07-11
- TheOracle renamed to Orpheus and packaged as a Claude Code plugin, with the v2.x migration protocol.
