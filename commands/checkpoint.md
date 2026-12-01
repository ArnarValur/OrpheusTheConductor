---
description: Save session state — rewrite pulse, append one relay entry, graduate lessons, fold to main
---

<!-- Plugin copy — keep in sync with templates/commands/checkpoint.md (the version /conductor-init emits into consumer repos). Deliberate divergences, and ONLY these: (1) Step 0 may point an uninitialized project at /conductor-init; (2) the old-shape guard before Step 1. Emitted copies must never reference /conductor-init. -->

# Checkpoint — Save Session State

When the user invokes `/checkpoint`, persist the session in five writes, a git fold and one fleet row. Each fact lands in exactly one home — never retell, point.

---

## Step 0: Pre-flight

- If `conductor/` does not exist, halt:
  > "Conductor is not initialized. Run `/conductor-init` to set up the project."
- If `conductor/pulse.md` does not exist, halt:
  > "`conductor/pulse.md` is missing — recover it from git history: `git log --oneline --all -- conductor/pulse.md`, then `git checkout <sha> -- conductor/pulse.md`."

**Old-shape guard:** if `pulse.md` carries `Session Focus`, `Session Memory`, or `Recently Completed` sections, pause and ask:
> "This pulse is old-shape. Rewriting it now migrates it to the v3.1 skeleton — history moves out of pulse (story → relay, lessons → agent-rules, decisions → ADRs/track plans). Proceed with the migration as part of this checkpoint, or run `/conductor-init` first for the guided upgrade + checklist?"

On consent, proceed — Steps 1–5 naturally perform the migration with you reviewing each write.

---

## Step 0b: Read the inbox

If `conductor/inbox.md` has entries (dated notes from chat agents on the phone or in the vault), read them now. Treat each as a report from this session and route it in the steps below: live state → pulse, what happened → relay, a lesson → Step 3 (a behavioral one counts as approved only if the human wrote it), a decision → ADR only if the human approved it, otherwise a 📋 Next-queue line. After Step 5, empty the file back to its two header lines:

```markdown
# Inbox

Notes from chat agents, waiting for the next /checkpoint.
```

---

## Step 1: REWRITE `conductor/pulse.md` — never append

Rewrite the file from scratch. **State only, cap ~60 lines.** Exactly these sections:

```markdown
# Pulse — {project}

> **Updated:** {YYYY-MM-DD HH:MM} by checkpoint
> **Captain:** {🔴/🟡/⚪} {what needs the human, or "Nothing for you"}

## 📍 Now — what runs where
## 🚀 Active tracks
## ⚠️ Blockers
## 📋 Next queue
## 📌 Parked
```

- **Captain:** one line, ≤80 characters, for a human who runs many projects at once. 🔴 the work cannot move until they act (a PR to merge, a question, a decision). 🟡 something for them when they have time (a test, a review that blocks nothing). ⚪ "Nothing for you". Name the action, not the topic: "Merge PR #12 (export fix)", never "Export work". Add the link (PR, thread) in Step 6b when there is one. Derive it from Blockers, Next queue and open PRs; never ask.
- **📍 Now:** enumerate live at write time — services, environments, branches in flight. Never copy the previous pulse's claims forward unverified.
- **🚀 Active tracks:** one line each + pointer to the track plan.
- **⚠️ Blockers:** real and current only. Empty is healthy.
- **📋 Next queue:** ordered, actionable — include any ADR candidates the human deferred this session (they exist nowhere else).
- **📌 Parked:** one pointer line per item.

**Forbidden:** Session Focus, Session Memory, Recently Completed, or any narrative/history section. The story goes to relay (Step 2), lessons to rules files (Step 3), decisions to ADRs or track plans (Steps 4–5).

---

## Step 2: Prepend ONE relay entry — ≤10 lines

Add one entry at the top of `conductor/relay.md` (newest first):

```markdown
## {YYYY-MM-DD} — {short title}
- **What happened:** {plain language — and what it means for the human}
- **Status:** {where things stand}
- **Decisions:** {ADR titles / track-plan D-numbers, or "none"}
- **Next:** {suggested next moves}
```

**Guardrail:** if relay now exceeds **12 entries**, keep the newest **8** and move the rest to `conductor/pulse-archive/relay-pre-{YYYYMMDD}.md`, named with today's date (create the file; append if it exists).

---

## Step 3: Graduate lessons to permanent rules files

A lesson that stays in the transcript is lost — only repo files bind.

- **Technical lesson** (about the code, stack, or tooling): write to `conductor/agent-rules/technical.md` — create the file on first use and flip its plain-path line in `conductor/index.md` into a link. **Automatic, no confirmation needed.**
- **Behavioral lesson** (how the human wants the agent to work): **never ask at checkpoint** — a checkpoint asks no questions, because the human often switches away while it runs. Raise a lesson with the human when it happens, mid-session, never at the end; at checkpoint write only the ones the human approved then, otherwise skip silently. Write them to `conductor/agent-rules/behavioral.md` — create the file on first use and flip its plain-path line in `conductor/index.md` into a link.
- **One fact, one home:** when a new lesson supersedes an existing rule, replace that rule in place instead of appending. Backstop cap: `behavioral.md` ≤ **10 rules**, `technical.md` ≤ **15 rules** — when `technical.md` is at cap, consolidate or retire a stale rule before adding another. When `behavioral.md` is at cap, write nothing: its rules were approved by the human, so add a Next-queue line naming the waiting lesson, and the human picks what to retire.

No lessons this session → skip silently.

---

## Step 4: Track upkeep

For each track touched this session:

1. Update its `plan.md` — check off completed tasks, note real deviations.
2. Refresh its one-liner in `conductor/tracks.md` (move to **Done** when finished).

**Do NOT create or update `metadata.json`** — it is retired. Never write one, even if old tracks still carry them.

---

## Step 5: ADRs — only proposed-and-approved in-session

Write `conductor/adr/{NNNN}-{slug}.md` **only** for decisions that were explicitly proposed as an ADR *and* approved by the human during this session. Number from the highest existing ADR.

No sweep, no batch quiz, no "while we're here". Nothing proposed → skip.

---

## Step 6: Fold to main

Shared truth lives on `main`. **Cloud session** (`CLAUDE_CODE_REMOTE=true`, e.g. a project thread): do step 1, then push the current branch (`git push -u origin HEAD`) and stop — no fold to `main`; the pull request carries the checkpoint there. Put the relay entry's story in the PR body as well. **Own-repo conductor:** if `conductor/.git` exists, `conductor/` is its own (usually private) repo and the parent ignores it: run every step below inside it (`git -C conductor …`, paths relative to `conductor/`).

1. **Stage by pathspec, never the whole folder.** The set is: every file this checkpoint wrote (pulse, relay, archive, rules, `tracks.md`, track plans, ADRs, `index.md`, `inbox.md`) **plus** the files `/conductor` listed under **Edited outside Code** at boot (phone and vault edits). Anything else changed in `conductor/` since boot is the human's live work: leave it out and name it in Step 7.

   ```bash
   git add -- <files>
   git commit -m "checkpoint: {≤50-char summary}" -- <files>
   ```

2. **Fetch first:** `git fetch origin main` (skip silently without a remote named `origin`; if it fails, skip the push in step 4 and report it).

3. **Bring the commit to `main`:**
   - **On `main`:** if `origin/main` is ahead, `git merge --no-edit origin/main` — never rebase. If only `pulse.md` conflicts, keep yours (`git checkout --ours conductor/pulse.md`): it was just rewritten from live state. If `relay.md` conflicts, keep both sides' entries, newest first. Any other conflict: `git merge --abort`, stop, and report it.
   - **On a work branch or in a worktree:** cherry-pick the checkpoint commit onto `main` where `main` is checked out, never merge the branch (that would pull unfinished code onto `main`):

     ```bash
     sha=$(git rev-parse HEAD)
     wt=$(git worktree list --porcelain | awk '/^worktree /{p=substr($0,10)} $0=="branch refs/heads/main"{print p}')
     if [ -z "$wt" ]; then wt=$(mktemp -d)/main; git worktree add -q "$wt" main; tmp=1; fi
     git -C "$wt" merge --ff-only -q origin/main 2>/dev/null   # catch up when it can fast-forward
     git -C "$wt" cherry-pick "$sha" || { git -C "$wt" cherry-pick --abort; echo "conflict: checkpoint stays on the branch"; }
     ```

     On a conflict, stop and report it; the checkpoint commit stays safe on the branch. Remove a temporary worktree afterwards (`git worktree remove "$wt"`).

4. `git push origin main` when a remote exists. If the push fails (no network, no credentials), don't retry and don't touch the remote config — report it in Step 7 and leave the push to the human.

---

## Step 6b: Report to the fleet

The fleet board is one note, `Fleet.md`, at the root of the human's vault: one row per project saying what needs the human. This project rewrites **its own row only**, from the pulse's `Captain:` line. Never touch another project's row, never ask a question here, never fail the checkpoint over it.

Row: `| {🔴/🟡/⚪} | {project} | {ask} | {https link or empty} | {YYYY-MM-DD HH:MM} | {🏠 or ☁️} |`. The project is the repo folder's name. Strip `|` from the ask.

**Local session:** the board is `${ORPHEUS_FLEET:-$HOME/Documents/Fleet.md}`. Skip silently when `ORPHEUS_FLEET=off` or when the folder holding it does not exist. Otherwise fill `S` (dot), `A` (ask) and `L` (link) and run:

```bash
fleet="${ORPHEUS_FLEET:-$HOME/Documents/Fleet.md}"
if [ "$fleet" != off ] && [ -d "$(dirname "$fleet")" ]; then
  P="$(basename "$(git rev-parse --show-toplevel)")"
  A="$(printf '%s' "$A" | tr '|\n' '/ ')"
  R="| $S | $P | $A | $L | $(date '+%Y-%m-%d %H:%M') | 🏠 |"
  [ -f "$fleet" ] || printf '%s\n' '---' 'tags: [meta/index]' 'status: index' "created: $(date +%F)" 'source: claude' '---' '# Fleet' '' '> [!summary] One row per project: what needs you. Each conductor rewrites only its own row at /checkpoint.' '' '| | Project | Needs you | Link | Updated | Where |' '|---|---|---|---|---|---|' > "$fleet"
  P="$P" R="$R" awk '{L[++n]=$0; split($0,f,"|"); x=f[3]; gsub(/^[ \t]+|[ \t]+$/,"",x); if (x==ENVIRON["P"] && !hit) hit=n; if ($0 ~ /^\|/) last=n}
    END{for(i=1;i<=n;i++){if(i==hit){print ENVIRON["R"]; continue} print L[i]; if(!hit && i==last) print ENVIRON["R"]}}' "$fleet" > "$fleet.tmp.$$" && mv "$fleet.tmp.$$" "$fleet"
fi
```

**Cloud session** (`CLAUDE_CODE_REMOTE=true`): when vault tools are connected (a `vault_read` / `vault_edit` pair), follow the vault's own rules call first, read `Fleet.md`, and replace this project's row (or add it under the table) with `🏠` swapped for `☁️` and the time in UTC with a `Z` (`2026-12-01 20:40Z`). Create `Fleet.md` with the header above only if it is missing. No vault tools: add the row to the PR body under `### Fleet row` instead.

---

## Step 7: Confirm — ≤6 lines

```text
✅ Checkpoint {YYYY-MM-DD HH:MM}
- pulse rewritten ({N} lines) · relay +1 ({M} entries) · inbox folded: {N entries, or "empty"}
- lessons graduated: {T technical / B behavioral, or "none"}
- ADRs: {titles, or "none"} · tracks: {ids, or "none"}
- folded to main: {yes / conflict, stays on branch} · pushed: {yes / no remote / failed — run `git push`} · fleet: {🔴/🟡/⚪ row written, or "skipped"}
- left out (your live edits): {files, or omit the line}
```
