---
name: conductor-init
description: Sets up Orpheus's conductor/ folder in a project, or refreshes an existing one in place without touching its state — emits the self-contained /conductor and /checkpoint commands and links the conductor as an Obsidian vault when ~/Documents/10 Projects/ exists. Use when the user wants to initialize, set up or bootstrap the conductor (or Orpheus) in a repo, upgrade or refresh an existing conductor after an Orpheus plugin update, or migrate a TheOracle v2.x project.
---

# Conductor Init

Plugin root for this run: `${CLAUDE_PLUGIN_ROOT}` — the reference files write it as `<plugin-root>`. Every conductor read and write targets `conductor/` in the project root.

**Shape contract (v3.1):** init emits a state-only pulse, a story-only relay, a workflow carrying the two laws and a local-rules section, a static index, a version stamp, and self-contained `/conductor`, `/checkpoint` and `/conductor-update` commands. Emitted files never reference `/conductor-init` and never hold static live-state — they say "enumerate live".

If you loaded this skill on your own (the user didn't ask to set up, refresh or upgrade the conductor), confirm before the first write — init creates files and commits.

## Route

Copy this checklist into your reply and tick it as you go:

```text
- [ ] Step 0   Hands-off guard
- [ ] Step 1   Detect maturity
- [ ] Step 1b  Existing conductor/ → references/upgrade.md (refresh or upgrade) → report, halt
- [ ] Steps 2–13  No conductor/ → references/fresh-init.md
- [ ] Step 11b Emit the commands (both paths, below)
- [ ] Step 11c Boot hook for cloud sessions (both paths, below)
- [ ] Step 13b Vault link (both paths, below)
- [ ] Step 13c Secrets ignore (both paths, below)
- [ ] Step 13d Version stamp (both paths, below)
- [ ] Step 13e Fleet row (both paths, below)
```

- **Existing `conductor/`** → [references/upgrade.md](references/upgrade.md): retires v2.x remnants, refreshes a current conductor, or upgrades an old-shape one. It never rewrites state.
- **No `conductor/`** → [references/fresh-init.md](references/fresh-init.md): the product, guidelines and stack interview, then scaffolding.
- **v2.x remnants** (`.agents/workflows/`, a root `plugin.json` named `the-oracle`, `TheOracle`-headed files) → the [migrate protocol](${CLAUDE_PLUGIN_ROOT}/protocols/migrate.md) runs first, as upgrade.md Step 1b.0 says.

## Step 0: Hands-off guard

```bash
grep -qi 'orpheus: hands-off' conductor/agent-rules/behavioral.md 2>/dev/null && echo HANDS-OFF
```

- `HANDS-OFF` → halt before any write: *"⛔ `agent-rules/behavioral.md` marks this conductor `orpheus: hands-off` — init won't touch it. Change it by hand, or remove that line first."*
- No marker, but `behavioral.md` still says in other words that *this* repo's conductor must not be regenerated or written by tooling → stop and ask before any write. Rules that name a different repo don't count.

## Step 1: Detect project maturity

- **Existing conductor** — `conductor/` exists. Ask: "A `conductor/` directory already exists. **Refresh/upgrade in place** (all state is preserved; anything that needs judgment comes back to you as a checklist) or **abort**?" Abort → halt. Otherwise → Step 1b.
- **Brownfield** — no conductor, but any of: `.git` / `.svn` / `.hg`; a manifest (`package.json`, `pyproject.toml`, `requirements.txt`, `go.mod`, `Cargo.toml`, `pubspec.yaml`, `pom.xml`); `src/`, `app/` or `lib/` holding code. Announce it. If `git status` shows uncommitted changes, warn: "Commit or stash before proceeding." Run a read-only scan (README, manifests, directory layout; respect `.gitignore`) and summarize the inferred stack, architecture and goal. → Steps 2–13.
- **Greenfield** — none of the above. Ask "What are you building?", then `git init` if there is no `.git`. → Steps 2–13.

## Step 11b: Emit the commands

Both paths put the three self-contained commands in `.claude/commands/`. Compare first:

```bash
mkdir -p .claude/commands
for c in conductor checkpoint conductor-update; do
  src="${CLAUDE_PLUGIN_ROOT}/templates/commands/$c.md"; dst=".claude/commands/$c.md"
  if [ ! -s "$src" ]; then echo "$c: TEMPLATE UNREADABLE ($src) — stop, start a new session"
  elif [ ! -f "$dst" ]; then echo "$c: missing"
  elif grep -v '^<!-- Template:' "$src" | diff -q - "$dst" >/dev/null; then echo "$c: current"
  elif grep -v '^<!-- Template:' "$src" | diff -q - <(sed '/<!-- local:start -->/,/<!-- local:end -->/d' "$dst") >/dev/null; then echo "$c: current (+ local blocks)"
  else echo "$c: differs"; fi
done
```

- `missing` → write it. `current` → leave it. `differs` → show the `diff` and ask before overwriting (the human may have edited it). `TEMPLATE UNREADABLE` → write nothing; the plugin path is stale (usually a mid-session plugin update).
- **Local blocks.** A project keeps its own additions to an emitted command between `<!-- local:start -->` and `<!-- local:end -->` lines. They are the project's, never drift: `current (+ local blocks)` → leave the file. When you do overwrite a file that has local blocks, put each block back under the heading it sat under, then show the human the result. If that heading is gone from the new template, ask where the block goes.
- Write one file at a time, header comment stripped. The temp file + move means a failed read can never leave an empty command behind:

```bash
c=conductor   # or: c=checkpoint, c=conductor-update
src="${CLAUDE_PLUGIN_ROOT}/templates/commands/$c.md"; dst=".claude/commands/$c.md"
[ -s "$src" ] && grep -v '^<!-- Template:' "$src" > "$dst.tmp" && command mv -f "$dst.tmp" "$dst" && echo "$c: written" || { command rm -f "$dst.tmp"; echo "⚠️ $c not written"; }
```

This gives the repo `/conductor` (boot: hot set only, warm-load table, ~10-line status), `/checkpoint` (pulse rewrite, one relay entry, lesson graduation, fold to main) and `/conductor-update` (later releases, with judgement, as a PR) **with no plugin dependency**. `/conductor-update` fetches the release from the public Orpheus repo, so it works in cloud sessions too.

**Invariants for emitted files — hold them on every template edit:**

- Halt messages give the git-history recovery commands and never point at `/conductor-init` — consumer repos may not carry it.
- No plugin-root path, no dependency on the installed plugin, no file init does not emit. One exception: the read-only release check (`/conductor` Step 1.4, the boot hook) reads the public Orpheus repo and stays silent when offline.
- No static live-state — instructions say "enumerate live".
- `/checkpoint` carries no `disable-model-invocation` lock and no wording that limits when Claude may run it.

## Step 11c: Boot hook for cloud sessions

The plugin is not installed in cloud sessions (claude.ai project threads, Claude Code on the web), so the repo carries its own SessionStart hook. Locally it prints one reminder line; in a cloud session (`CLAUDE_CODE_REMOTE=true`) it prints a read-only snapshot of the hot set plus the thread rules (work on the session's branch, ship by PR, no fold to main).

1. **Hook script** — compare like Step 11b (missing → write; current → leave; differs → show the diff and ask):

   ```bash
   mkdir -p .claude/hooks
   src="${CLAUDE_PLUGIN_ROOT}/templates/hooks/conductor-boot.sh"; dst=".claude/hooks/conductor-boot.sh"
   [ -s "$src" ] && command cp -f "$src" "$dst.tmp" && command mv -f "$dst.tmp" "$dst" && chmod +x "$dst"
   ```

2. **`.claude/settings.json`** — if it doesn't exist, copy `${CLAUDE_PLUGIN_ROOT}/templates/hooks/settings.json`. If it exists and doesn't mention `conductor-boot.sh`, merge the hook in without touching anything else (`jq` when available: append the template's `hooks.SessionStart[0]` to `.hooks.SessionStart`), then show the human the result. Never replace an existing settings file.
3. **`CLAUDE.md` fallback** — if `CLAUDE.md` doesn't mention `conductor/`, append (never replace):

   ```markdown

   ## Conductor
   This repo keeps its plans and state in `conductor/` (Orpheus). Start a session with `/conductor` and end it with `/checkpoint`; in a cloud session, follow the snapshot printed at start (work on your branch, ship by PR).
   ```

4. Commit the three paths with a pathspec (`git commit -m "chore: conductor boot hook" -- .claude/hooks/conductor-boot.sh .claude/settings.json CLAUDE.md`), skipping any the parent repo ignores (`git check-ignore -q`). If `.claude/` is ignored, say so: cloud sessions then get only the `CLAUDE.md` line.
5. **Private conductor repo** — when `conductor/.git` exists, also copy the script to `conductor/.claude/hooks/conductor-boot.sh` (same compare rule) and commit it there: `git -C conductor commit -m "chore: conductor boot hook" -- .claude/hooks/conductor-boot.sh`. A cloud session clones the conductor repo beside the code repo, with `pulse.md` at its root, and the script boots that shape too.
6. **Project threads** open in the folder above the repos, where no repo's SessionStart hook fires (verified 3.8.3). Tell the human once, at the end of init, to add this line to the claude.ai project's instructions if they work there:

   > At thread start, run `for f in */.claude/hooks/conductor-boot.sh; do [ -f "$f" ] && bash "$f"; done` and follow each snapshot.

## Step 13b: Obsidian vault link

Run on fresh inits and on every refresh or upgrade, from the project root:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/conductor-init/scripts/vault-link.sh"
```

It skips quietly when `~/Documents/10 Projects/` doesn't exist (that folder is the opt-in). Otherwise it links `~/Documents/10 Projects/<project>/conductor → <repo>/conductor` (the vault IS the conductor — never a copy or sync; `<project>/` is a real folder for the human's own hub notes) and `conductor/memory → ~/.claude/projects/<slug>/memory`, gitignored and committed on its own. If it reports a real folder in the way, pass that message to the human as is — never move or delete the folder yourself.

## Step 13c: Secrets ignore (ADR 0005)

Run on fresh inits (Step 7) and on every refresh or upgrade, from the project root:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/conductor-init/scripts/secrets-gitignore.sh"
```

It appends any missing `docs/keys/`, `*.env` and `.obsidian/` rule to `conductor/.gitignore` (never replaces it) and commits only that file. If it lists files that are already committed, pass the list to the human as is: they stay in git history, and the human decides whether to rotate or purge them. Never rewrite history yourself.

## Step 13d: Version stamp

Last step of a fresh init and of every refresh or upgrade: write the plugin version this conductor now matches, so boot can tell when a newer release is out.

```bash
v=$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' "${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json" | head -n 1)
[ -n "$v" ] && printf '%s\n' "$v" > conductor/.orpheus-version
```

Write it only after the commands and hook are current (a refresh where the human kept a differing command still stamps: kept edits are the project's choice). Commit with a pathspec: `git commit -m "chore: orpheus version stamp" -- conductor/.orpheus-version` (`git -C conductor … -- .orpheus-version` when `conductor/.git` exists).

## Step 13e: Fleet row

Run on fresh inits and on every refresh or upgrade, from the project root, after the version stamp:

```bash
bash "${CLAUDE_PLUGIN_ROOT}/skills/conductor-init/scripts/fleet-row.sh"
```

It makes sure this project has a row on the fleet board, `${ORPHEUS_FLEET:-~/Documents/Fleet.md}` (one note listing every project and what needs the human), and creates the note when missing. It never overwrites a row: `/checkpoint` Step 6b owns it from then on. It skips quietly when `ORPHEUS_FLEET=off` or the folder is absent. Nothing to commit: the board lives in the vault, not the repo.

One-time, when the human asks to fill the board for every project at once: `bash "${CLAUDE_PLUGIN_ROOT}/skills/conductor-init/scripts/fleet-row.sh" --seed ~/Projects`.

## Gotchas

- **Plugin updates reach new sessions only.** After updating Orpheus, run `/conductor-init` in a fresh session, or you run the old copy.
- **Interactive shell aliases hang tool-run copies.** Some shells alias `cp`/`mv`/`rm` to `-i`, and a tool-run `cp` over an existing file then waits forever for "y". Use `command cp -f` / `command mv -f`; the snippets here already do.
- **Private conductor repo** — when `conductor/.git` exists, commit conductor changes with `git -C conductor`. The parent repo ignores `conductor/` and gets only `.claude/commands/`, and only if it tracks them.
- **Append to `.gitignore` files, never replace them.** A replaced `conductor/.gitignore` once dropped its secrets rules for a commit.

Ask every multiple-choice question with `AskUserQuestion`; fall back to plain-text options only if the tool fails.
