---
description: Updates this repo's conductor to the latest Orpheus release with judgement — reads the project's own rules first, applies the safe changes, keeps what is local, asks only about real conflicts, and ships a small pull request. Use when boot shows the 🔔 update line, or the user asks to update, refresh or upgrade the conductor.
---

<!-- Template: Orpheus v3.7 | Emitted into consumer repos at .claude/commands/conductor-update.md by /conductor-init. Self-contained: needs only git, curl and the public Orpheus repo. Must never reference /conductor-init or any plugin path. -->

# Conductor — Update

When the user invokes `/conductor-update`, bring the Orpheus-owned files in this repo up to the latest release. The project's own rules are read first and always win. Nothing is merged here: the result is a branch and a pull request for the human.

**Never touched, whatever the release says:** `pulse.md`, `relay.md`, `tracks.md`, track folders, `adr/`, `agent-rules/`, `project-context.md`, `prd.md`, `context.md`, `docs/`, `inbox.md`, the `## Local rules` section of `workflow.md`, and any `<!-- local:start -->` … `<!-- local:end -->` block.

---

## Step 0: Pre-flight

- `conductor/` missing → halt: "No conductor in this repo."
- `grep -qi 'orpheus: hands-off' conductor/agent-rules/behavioral.md 2>/dev/null` → halt: "⛔ This conductor is marked hands-off. Update it by hand, or remove that line first."
- Run this only when the human asked for it, or said yes after you mentioned the 🔔 line. Never start it on your own in the middle of other work.

---

## Step 1: Versions

```bash
repo=https://raw.githubusercontent.com/ArnarValur/OrpheusTheConductor
have=$(head -n 1 conductor/.orpheus-version 2>/dev/null | tr -d '[:space:]')
latest=$(curl -fsS -m 5 "$repo/main/.claude-plugin/plugin.json" | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
echo "have=${have:-none} latest=${latest:-unreachable}"
```

- `latest` empty → halt: "Couldn't reach the Orpheus repo. Nothing changed."
- `have` equals `latest` → "✅ Already on {latest}." Halt.
- `have` newer than `latest` → say so and halt.
- `have` empty → this conductor predates the stamp. Carry on without a base (Step 4 explains), and estimate its real shape from what is present: no `.claude/hooks/conductor-boot.sh` → before 3.6.0; no `inbox.md` line in `index.md` → before 3.5.12; when unsure, treat it as 3.1.0. Step 3 reads every CHANGELOG entry newer than that estimate, not just the 3.7 ones.

---

## Step 2: Read the project's own rules first

Before looking at the release, read and keep in mind:

1. `## Local rules` in `conductor/workflow.md` (each rule and its "Since" date).
2. `conductor/agent-rules/behavioral.md` and `technical.md`, when present.
3. Every `<!-- local:start -->` block in `.claude/commands/*.md` and `.claude/hooks/conductor-boot.sh`.
4. `conductor/pulse.md` § Now and § Blockers, the last relay entry, and `git log --oneline -15`.

**Rules that live only in chat.** If the pulse, the relay or recent commits mention a rules change (a switch to strict mode, new testing rules, "from now on…") that you can't find in any repo file, stop and ask the human to write it into `## Local rules` first, or to say it doesn't matter. By the second law it doesn't bind yet, and an update would quietly ignore it.

**Is now a good time?** Stop and tell the human, without changing anything, when: a local or behavioral rule says to hold tooling changes; the pulse shows a freeze, a release in flight or a blocker the update could disturb; or `git status --short -- .claude conductor` shows uncommitted edits in files the update would write. The human can say "go anyway".

---

## Step 3: Fetch the release

```bash
tmp="$(git rev-parse --git-dir)/orpheus-update"   # inside the git dir (works in worktrees too): never committed
get() { mkdir -p "$tmp/$1/$(dirname "$3")"; curl -fsS -m 10 "$repo/$2/$3" > "$tmp/$1/$3.part" 2>/dev/null && command mv -f "$tmp/$1/$3.part" "$tmp/$1/$3"; }
files="CHANGELOG.md templates/commands/conductor.md templates/commands/checkpoint.md templates/commands/conductor-update.md templates/hooks/conductor-boot.sh templates/hooks/settings.json templates/index.md templates/workflow-light.md templates/workflow-strict.md"
for g in conductor/code_styleguides/*.md; do [ -f "$g" ] && files="$files templates/code_styleguides/$(basename "$g")"; done
for f in $files; do get new "v$latest" "$f"; [ -n "$have" ] && get base "v$have" "$f"; done
[ -s "$tmp/new/CHANGELOG.md" ] || for f in $files; do get new main "$f"; done   # release not tagged yet
```

`$tmp/new` is the release; `$tmp/base` is what this conductor was built from (a missing file, or a leftover `.part`, means it did not exist in that version). Read the CHANGELOG entries newer than `have` (newer than the Step 1 shape estimate when `have` is empty): they say what changed and why.

---

## Step 4: Sort every change into three buckets

Pairs to compare (strip the `<!-- Template:` line from a template before comparing; ignore local blocks on the project side):

| Project file | Release file |
|---|---|
| `.claude/commands/{conductor,checkpoint,conductor-update}.md` | `templates/commands/…` |
| `.claude/hooks/conductor-boot.sh` (and `conductor/.claude/hooks/conductor-boot.sh` when `conductor/.git` exists) | `templates/hooks/conductor-boot.sh` |
| `.claude/settings.json` | only the SessionStart hook entry from `templates/hooks/settings.json` (merge in when missing; never replace the file) |
| `conductor/code_styleguides/<lang>.md` (only guides already here) | `templates/code_styleguides/<lang>.md` |
| `conductor/index.md` | line by line, never re-rendered: a missing line → add it; a line whose wording the release changed → take the new wording unless the project edited that line (compare with the base, or with older template wording when there is no base) |
| `conductor/workflow.md` | only missing structure: the `## The Two Laws` section, an empty `## Local rules` section |
| `conductor/.gitignore` | append any missing of `docs/keys/`, `*.env`, `.obsidian/` (create the file when absent). A Local or behavioral rule about ignore files (e.g. "no new exclusions without asking") makes this ❓ |
| `CLAUDE.md` | append the `## Conductor` fallback paragraph when no line mentions `conductor/` (create the file when absent); never edit what is there |

For each pair, decide:

- **✅ Safe** — the project file equals the base (nobody edited it), or the release only adds something the project lacks. Take the release version. Also safe: project edits and release changes that sit in different parts of the file. Keep both.
- **🔒 Local** — the difference is the project's own: a local block, a `(learned)` line in a style guide, a line a Local rule or behavioral rule explains, or a human edit the release does not touch. Keep the project's version. When a release change disagrees with a Local rule (the release loosens what the project made strict, or the other way round), the Local rule wins: keep the project's behaviour and note it.
- **❓ Conflict** — the project edited the same lines the release changes and no rule says which is right, or the release removes or renames something a Local rule depends on. Do not guess.

No base (`have` empty): a project file that differs from the release is ✅ Safe only when its differing lines are plainly older template wording (the CHANGELOG describes the change); anything that reads like a project's own addition is 🔒 Local or ❓ Conflict.

Show the result before writing:

```text
🔔 Orpheus {have} → {latest}
✅ Safe ({n}):      {file — what changes, one line each}
🔒 Local ({n}):     {file — what is kept and which rule or block explains it}
❓ Conflict ({n}):  {file — the two versions in one line each}
```

Ask the human about each ❓ only (one multiple-choice question per conflict: keep ours / take the release / merge like this). ✅ and 🔒 need no question: the pull request is the review.

---

## Step 5: Apply on a branch

1. Branch: in a cloud session stay on the session's branch. Otherwise work in a separate worktree from `origin/main`, so the human's checkout and uncommitted files are never touched: `git fetch origin main && git worktree add -b orpheus-update-{latest} ../$(basename "$PWD")-orpheus-update origin/main`, and do Steps 5.2–5.5 there.
2. Write the ✅ changes and the answered ❓ ones, one file at a time (temp file, then `command mv -f`). Put every local block back under the heading it sat under. `chmod +x .claude/hooks/conductor-boot.sh`.
3. Stamp: `printf '%s\n' "$latest" > conductor/.orpheus-version`.
4. Commit only the files you wrote, by pathspec, each path written out literally (a path list held in a variable does not split in zsh): `git commit -m "chore: update conductor to Orpheus {latest}" -- .claude/commands/conductor.md conductor/.orpheus-version …`. Skip paths the repo ignores (`git check-ignore -q`). **Own-repo conductor** (`conductor/.git` exists): commit the `conductor/` files inside it on a same-named branch (`git -C conductor …`) and the `.claude/` files in the parent.
5. Push the branch and open a pull request (`gh pr create`, or print the compare link when `gh` is absent). Body: the three-bucket list from Step 4 and the CHANGELOG entries applied. Never merge it and never push to `main`.
6. Clean up: `command rm -rf "$(git rev-parse --git-dir)/orpheus-update"`, and `git worktree remove` the update worktree once the branch is pushed.

---

## Step 6: Report (≤8 lines)

```text
🔔 Conductor updated: Orpheus {have} → {latest}
✅ Applied: {n} — {files}
🔒 Kept local: {n} — {what}
❓ Decided with you: {n}
🌿 Pull request: {link}. Review and merge when ready.
```

New commands and the hook take effect in the next session after the merge.
