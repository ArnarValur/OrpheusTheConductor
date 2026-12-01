---
description: Boots a conductor session — reads the slim hot set (pulse, last relay entry, active tracks, the Two Laws, local rules, behavioral rules, inbox) and reports where things stand. Use when the user wants to start or resume a session in a repo with a conductor/ folder, or asks where things stand, what's next, or what happened last session.
---

<!-- Plugin copy — keep in sync with templates/commands/conductor.md (the version /conductor-init emits into consumer repos). Deliberate divergences, and ONLY these: (1) Step 0 may point an uninitialized project at /conductor-init; (2) Step 4 flags old-shape conductors and suggests the init upgrade. Emitted copies must never reference /conductor-init. -->

# Conductor — Boot

When the user invokes `/conductor`, restore working context from `conductor/` and report status. Boot is a **read ceremony** — it writes nothing.

---

## Step 0: Pre-flight

- If `conductor/` does not exist, halt:
  > "Conductor is not initialized. Run `/conductor-init` to set up the project."
- If `conductor/pulse.md` does not exist, halt:
  > "`conductor/pulse.md` is missing — recover it from git history: `git log --oneline --all -- conductor/pulse.md`, then `git checkout <sha> -- conductor/pulse.md`."
- **Halt on nothing else.** Every other file is optional — skip what's absent, silently.

---

## Step 1: Freshness — shared state comes from origin/main

`pulse.md`, `relay.md`, and `tracks.md` are shared across sessions and machines; `/checkpoint`'s fold-to-main flow keeps their truth on `main`.

1. `git fetch origin main` — skip silently if there is no remote named `origin`. If the fetch fails (no network, no credentials), don't retry: read the working tree and add the offline warning in Step 4.
2. If `origin/main` is ahead of the local copies, read the three shared files from it (`git show origin/main:conductor/pulse.md`, `git show origin/main:conductor/relay.md | awk '/^## /{n++} n==2{exit} n==1'`, `git show origin/main:conductor/tracks.md`). Otherwise read the working tree.

3. **Pick up edits from chat agents.** Run `git status --short -- conductor/` (own-repo conductor: `git -C conductor status --short`). Chat agents on the phone write into `conductor/` through the vault sync, so uncommitted or untracked files there are usually their work, not a mistake. Read every changed file that is in the hot set from the working tree (it overrides `origin/main` for that file), list the others by name, and report them all in Step 4 under **Edited outside Code**. Don't revert, delete or commit them at boot; `/checkpoint` commits them with the session.

4. **Orpheus version.** Read this conductor's stamp, `conductor/.orpheus-version` (one line; absent means before 3.7), and the latest release: `curl -fsS -m 3 https://raw.githubusercontent.com/ArnarValur/OrpheusTheConductor/main/.claude-plugin/plugin.json` (its `"version"`). Skip silently when offline. If the release is newer, add the 🔔 line in Step 4. Never update at boot; mention it once and let the human pick the moment.

**Own-repo conductor:** if `conductor/.git` exists, `conductor/` is its own repo — run both steps inside it (`git -C conductor fetch origin main`, then `git -C conductor show origin/main:pulse.md`, `git -C conductor show origin/main:relay.md | awk '/^## /{n++} n==2{exit} n==1'`, etc.).

---

## Step 2: Load the hot set — and nothing else

| Read | How much |
|------|----------|
| `conductor/pulse.md` | whole file (~60 lines) |
| `conductor/relay.md` | **last entry only** — `awk '/^## /{n++} n==2{exit} n==1' conductor/relay.md` |
| `conductor/tracks.md` | `## Active` only — `awk '/^## /{a=($0=="## Active")} a' conductor/tracks.md` |
| `conductor/workflow.md` | `## The Two Laws` and `## Local rules` only — `awk '/^## /{a=($0=="## The Two Laws"||$0=="## Local rules")} a' conductor/workflow.md`. If the file has no `## The Two Laws` heading (older file), read the whole file and add a warning in Step 4 |
| `conductor/agent-rules/behavioral.md` | whole file, when present |
| `conductor/inbox.md` | whole file, when present — notes from chat agents waiting for `/checkpoint` |

Budget: the hot set should land around **150–250 lines**, and never past **400**. If it does, name the file that grew (pulse cap ~60 lines, relay entry ≤10, behavioral ≤10 rules) in the status report.

**Do NOT read at boot:** the rest of `workflow.md`, the glossary, track plans, ADRs, `docs/`, `project-context.md`, `prd.md`, `agent-rules/technical.md`, archives. Those are warm loads (Step 3).

---

## Step 3: Warm loads — triggered by work, never by boot

| When work enters… | Load |
|-------------------|------|
| Starting or ticking a task, or committing | the whole `conductor/workflow.md` (task lifecycle, commit format) |
| Naming things, specs, or a domain question | `conductor/context.md` (glossary), when present |
| A specific track | the `plan.md` its `tracks.md` one-liner points to (+ `spec.md` beside it, when present) |
| An architecture or design question in a domain | the `conductor/adr/` entries for that domain, when any exist |
| Hands-on technical work in an area with rules | `conductor/agent-rules/technical.md`, when present |
| Product identity, guidelines, or tech-stack questions | `conductor/project-context.md` (+ `prd.md` when present) |
| Long-form background | the specific file in `conductor/docs/` |
| History ("when/why did we…") | older `relay.md` entries, then `conductor/pulse-archive/` |

---

## Step 4: Status report (~10 lines)

```text
🎵 Conductor online — {project}

📍 Now: {one line from pulse § Now}
🚀 Tracks: {N active} — {one-liners, max 3}
⚠️ Blockers: {count, or "none"}
📋 Next: {top of pulse § Next queue}
🧠 Last session: {relay last entry — one-line what + status}
✏️ Edited outside Code: {changed conductor/ files from Step 1.3, or omit the line when none}
📥 Inbox: {N entries waiting for /checkpoint, or omit the line when inbox.md is absent or empty}
🔔 Update: Orpheus {latest} is out (this conductor: {stamp}) — run /conductor-update when it suits {omit the line when current or offline}

Ready. What's our heading?
```

Add a warning line only when true — one per condition:

- Hot set over budget, or `origin/main` ahead of the working tree.
- **Offline** — the Step 1 fetch failed: *"⚠️ Couldn't reach origin — showing local state, which may be behind."*
- **No Two Laws heading** — `workflow.md` has no `## The Two Laws` section: *"⚠️ workflow.md has no `## The Two Laws` heading — read in full this time; add the heading (copy it from a current workflow template) to slim the boot."*
- **Pulse stale** — the `> **Updated:**` date in `pulse.md` is more than **14 days** before today (check with `date +%F`): *"⚠️ Pulse last updated {date} ({N} days ago) — § Now and § Next may be stale; verify before acting, and end with `/checkpoint`."*
- **Old-shape or unrefreshed conductor** (pulse carries `Session Memory` / `Recently Completed`, or `.claude/commands/conductor.md` is absent): *"⚠️ Conductor needs an upgrade or refresh — run `/conductor-init` (preserves all state; anything needing judgment comes back as a checklist)."*

---

## Session behavior

- The two laws in `conductor/workflow.md` govern every write: one fact one home; a ruling binds only when it lands in a repo file.
- `## Local rules` in `conductor/workflow.md` are this project's own rules. Where one differs from the rest of the workflow, the local rule wins from its "Since" date on. Only the human adds or changes them.
- **Only `/checkpoint` writes `pulse.md` and `relay.md`.** Never patch the pulse or add a relay entry mid-session — carry live state to the checkpoint.
- **Raise a lesson when it happens**, mid-session, never at the end. A technical lesson needs no question. A behavioral lesson (how the human wants you to work) gets one short question then: "Keep this as a rule?" Only a yes makes it a rule, and `/checkpoint` writes it without asking again.
- When a decision crystallizes mid-session, put it where it lives **now** (propose an ADR for approval, add a D-number to the track plan, or note live state for the pulse rewrite) — don't hold it for checkpoint.
- End sessions with `/checkpoint`.
