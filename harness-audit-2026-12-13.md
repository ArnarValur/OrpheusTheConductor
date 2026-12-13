# Harness + prompt audit — all Merkurial-studio projects

Date: 2026-12-13 · Checked against: **Claude Opus 5.5** (the model your configs and Claude Code use)
Method: Anthropic's built-in `/claude-api harness-audit` and `prompt-audit` checks (the "unhobbling" anti-patterns).

---

## The short version

Your setup is **mostly clean**. Very little shouting, no "think step by step", no fake limits.
The real problems are three:

1. **17 projects run an old Orpheus.** Their `/conductor` reads the *whole* `workflow.md` (170–343 lines of step-by-step rules) at every boot. Orpheus 3.8 already fixed this — they just never got the update.
2. **The Orpheus workflow templates still carry old Gemini-era process rules.** Fixed step lists, "verify your work" lines, a self-review checklist for a reviewer who doesn't exist, and two "done" checklists that disagree.
3. **`drift-watchdog` is an AI agent doing a script's job.** All four of its checks are plain shell commands with fixed numbers. Half of them already run in `/conductor`.

Counts: 3 high · 6 medium · 4 low (flag only).

---

## Scope and assumptions

- **Audited (your own code):** `~/.claude` (global CLAUDE.md, style hook, jellyfin skill, scheduled tasks, synced second-brain + move-manifest skills); the Orpheus plugin; every project's `CLAUDE.md`, `AGENTS.md`, `conductor/` rules and `.claude/commands`; on Saturn, DittoDatto's `agent_proof/llm.py` and Hermes's model settings + `SOUL.md`.
- **Skipped — not your code:** `~/.hermes/hermes-agent` (Nous Research), `honcho-src`, `pentagi`, `deepseek-harness`, `Saturn/research/*`, Flutter, oh-my-zsh, aseprite, Hermes's bundled skills on Saturn.
- **Not checked:** your claude.ai-only skills (dd-department-review, todo-braindump, home-inventory, vault-diagram) — they aren't on disk.
- **Git history:** not looked up. So "which model was this written for" is a guess for each finding.
- Env, credential and key files, coding agents' settings files and MCP server entries were not audited, and any search match in them was discarded, so check any setting or model ID kept only there.
- .env files, credential files, private keys, and a coding agent's settings and MCP files are outside this audit, so a prompt or model ID kept in one may not have been checked.
- Worktree copies (`.claude/worktrees/*`) and `-prod` copies were ignored; they follow their main repo.

---

## Findings (highest confidence first)

### HIGH

**H1 · 17 projects boot with the whole workflow file** — *Fixed process guidance*
- Where: e.g. `Projects/PixelForge/.claude/commands/conductor.md:39-44` ("`conductor/workflow.md` | whole file").
- Why it's a problem: every session pays for 170–343 lines of task choreography before any work. Orpheus 3.8's boot reads only the Two Laws + Local rules and loads the rest when work needs it.
- Projects on old boot (reads full workflow + glossary): agent-hermes, Avj.Info, garmin-surreal, Mermin-Wrist, mm-live, Musical-Mercury, owui-surrealdb-adapter, PixelForge, surreal-vault-sync, ToA-Site, Tribes of Atlantis, Obsidian/Tickbox, Obsidian/Vault-Muser.
- Even older (no "Two Laws" at all, oldest command shape): Charon, Hermes/AgentPollux, HermesHead, MyReciBook, Nitro16S keyboards, UnixplorationBuddy, Saturn, Saturn/ZeroGravity. These also have a per-phase "PAUSE. Do not proceed without explicit confirmation" gate (`Charon/conductor/workflow.md:90`) — *Blanket approval requirements*.
- Up to date: Orpheus 3.8.3, DittoDatto-Dev 3.8.3, HeadlessHermes 3.8.2, Cassini 3.7.2.
- **Action:** run `/orpheus:conductor-init` (refresh mode) in each active repo. No diff — the tool already exists. Skip the dormant ones.

**H2 · Strict template: `CRITICAL` booster + two "done" lists that disagree** — *Boosters / contradiction*
- Where: `Orpheus/templates/workflow-strict.md:49` ("**CRITICAL:** Run the tests and confirm that they fail…") and `:127-139` (Quality Gates) vs `:177-186` (Definition of Done).
- Why: current models over-apply shouted rules. And the two lists differ (Gates: "All public functions documented", "No security vulnerabilities"; Done: "Documentation complete *(if applicable)*"). Nothing says which wins.
- **Action:** rewrite — plain wording; keep one list (Definition of Done). Diff D2.

**H3 · Strict template: self-review checklist for a review that never happens** — *Verification rituals*
- Where: `Orpheus/templates/workflow-strict.md:243-251` ("Before requesting review: …").
- Why: there is no reviewer step in the workflow. On Opus 5.5 generic "check your work" lists add turns and cost; Anthropic's guidance says remove them. Real checks (tests, coverage gate, linters) stay.
- **Action:** remove. Diff D3.

### MEDIUM

**M1 · `drift-watchdog` agent does deterministic work** — *Mis-calibrated sub-agents*
- Where: `Orpheus/agents/drift-watchdog.md:1-99`; description says "Use proactively — do not wait to be asked — after a commit".
- Why: all four checks are fixed shell commands with fixed thresholds — the file even says "Thresholds are the plan's, not yours". A Sonnet agent spins up after commits to run them. Checks 1 and 4 (stale pulse, hot-set size) already run in `/conductor` Step 4.
- **Action:** move the checks into `conductor-boot.sh` as plain bash (silent when all is fine), retire the agent. Diff D4. Zero model calls, same report.

**M2 · Light template: "plan first" and "verify it works" steps** — *Reasoning scaffolds / Verification rituals*
- Where: `Orpheus/templates/workflow-light.md:44-47` ("Plan Approach: Review the task requirements… Identify any dependencies…"), `:52` ("Verify the implementation works as expected"), `:56` ("Check for obvious regressions").
- Why: current models plan without being told; telling them causes over-planning. Generic "verify" lines double the checking. The real check — run the tests — stays.
- **Action:** remove those lines. Diff D5.

**M3 · Strict template: generic textbook sections** — *Fixed process guidance*
- Where: `workflow-strict.md:219-240` (Testing Requirements: "Mock external dependencies", "Test both success and failure cases"…) and `:255-282` (Deployment Workflow: "Monitor analytics", "Gather user feedback"…).
- Why: the model already knows this; it isn't project-specific, and the generic deploy steps can clash with a project's real deploy.
- **Action:** remove. Diff D6. (Projects that have a real deploy flow keep it under Local rules.)

**M4 · Global style hook shouts on every message** — *Boosters*
- Where: `~/.claude/hooks/style-rule.txt:1-7` ("STYLE RULE — ENFORCED, NOT OPTIONAL", "Do NOT", "STOP").
- Why: the facts (reading disability, plain English, short replies, no preamble) are vital context — keep all of them. The shouting is the old-model part: it makes the model anxious and over-strict (e.g. refusing a report you *did* ask for).
- **Action:** rewrite in normal voice; keep "under 6 lines" (your accessibility need, not cruft). Diff D7.
- Note: the hook re-sends this on *every* message, and the Concise output style says much the same. Worth testing whether the output style alone holds.

**M5 · Global CLAUDE.md: a one-off task saved as a permanent rule** — *Recency trap*
- Where: `~/.claude/CLAUDE.md:30` ("Correct the site's location info: the owner is based in Sweden, not Norway.").
- Why: the site is already fixed (only an old plan file still says Norway). Every session in every project now carries a "go fix the site" instruction. Line 10 still says Timezone Europe/Oslo.
- **Action:** rewrite as a fact under User Context. Diff D8. **Affects every project.**

**M6 · Tribes of Atlantis `technical.md` is 601 lines of session notes** — *Patch accretion*
- Where: `Projects/Tribes of Atlantis/conductor/agent-rules/technical.md:1-601`; 30+ sections named by session ("Room draw, third list (graduated 2026-09-28)").
- Why: it loads whenever hands-on work starts — nearly every session in a game repo. Rules sorted by *when they were learned* make the model hunt through a maze; some likely describe code that has since changed.
- **Action:** regroup by topic (engine, rendering, editor, shell, tests), drop what the code now enforces, and split so only the relevant part loads. Plan only — too big for a safe diff.

### LOW (flag only, no diff)

- **L1 · DittoDatto test harness accepts an empty reply.** `/srv/dittodatto/src/engine/src/mercury_engine/agent_proof/llm.py:93-96` (on Saturn) treats any reply with no tool call as the answer, even blank, and doesn't tell `max_tokens` apart. Otherwise this harness is a model citizen (Opus 5.5, explicit effort, fallbacks, refusal handling, `is_error`, append-only history).
- **L2 · Orphan rule file.** `DittoDatto-Dev/conductor/agent-rules/user-first.md` (old era) says "ask the user before 3+ greps / before checking Saturn". Nothing loads it today, but it would fight your "use saturn-claude, don't ask" rule if it ever did. Consider deleting.
- **L3 · Light template: max 2 fix attempts then stop.** `workflow-light.md:83`. A fixed cap tuned by feel; fine to keep, but it's a number to watch, not a law.
- **L4 · Old one-off scheduled task.** `~/.claude/scheduled-tasks/saturn-couchdb-phase1` (Sep 23). If Phase 1 is done, it can go.

**Clean — nothing to change:** Orpheus `/conductor` 3.8 (lean, loads on demand — exactly what Anthropic recommends), global CLAUDE.md's other rules (they carry reasons), DittoDatto department rules, Hermes on Saturn (Opus 5.5, effort medium, SOUL.md plain and short), jellyfin skill, saturn-update-watch (its NEVER list guards a shared server — that stays).

---

## Proposed diffs (not applied)

**D2 — strict: plain wording, one "done" list**
```diff
--- a/templates/workflow-strict.md
+++ b/templates/workflow-strict.md
@@ -38,3 +38,1 @@
-All tasks follow a strict 11-step lifecycle:
-
 ### Standard Task Workflow
@@ -49 +47 @@
-   - **CRITICAL:** Run the tests and confirm that they fail as expected. This is the "Red" phase of TDD. Do not proceed until you have failing tests
+   - Run the tests and confirm they fail for the expected reason before writing the code (the "Red" phase).
@@ -127,13 +125,0 @@
-## Quality Gates
-
-Before marking any task complete, verify:
-
-- [ ] All tests pass
-- [ ] Code coverage meets requirements (>80%)
-- [ ] Code follows project style guidelines (as defined in `code_styleguides/`)
-- [ ] All public functions/methods are documented
-- [ ] Type safety is enforced
-- [ ] No linting or static analysis errors
-- [ ] Works correctly on mobile (if applicable)
-- [ ] Documentation updated if needed
-- [ ] No security vulnerabilities introduced
```
(Before applying: decide whether "public functions documented" and "type safety enforced" belong in Definition of Done. If yes, add them there.)

**D3 — strict: drop the self-review checklist**
```diff
@@ -241,13 +241,1 @@
----
-
-## Code Review — Self-Review Checklist
-
-Before requesting review:
-
-1. **Functionality** — Feature works as specified, edge cases handled, error messages are user-friendly
-2. **Code Quality** — Follows style guide, DRY applied, clear naming, appropriate comments
-3. **Testing** — Unit tests comprehensive, integration tests pass, coverage adequate (>80%)
-4. **Security** — No hardcoded secrets, input validation present, injection prevented, XSS protection
-5. **Performance** — Queries optimized, images optimized, caching where needed
-
 ---
```

**D4 — retire drift-watchdog, run its checks in the boot hook**
```diff
--- a/templates/hooks/conductor-boot.sh
+++ b/templates/hooks/conductor-boot.sh
@@ -26,6 +26,25 @@ update_notice() {
 }
 
+# Drift checks (formerly the drift-watchdog agent). Plain bash, silent when nothing is wrong.
+drift_notice() {
+  P="$C/pulse.md"
+  D=$(grep -m1 -oE 'Updated:\*\* *[0-9]{4}-[0-9]{2}-[0-9]{2}' "$P" 2>/dev/null | grep -oE '[0-9]{4}-[0-9]{2}-[0-9]{2}')
+  if [ -n "$D" ]; then
+    days=$(( ( $(date +%s) - $(date -d "$D" +%s) ) / 86400 ))
+    [ "$days" -gt 14 ] && echo "⚠️ Pulse is $days days old — end this session with /checkpoint."
+  fi
+  if [ "$C" = conductor ] && [ ! -d conductor/.git ]; then
+    LAST=$(git log -1 --format=%H -- conductor/ 2>/dev/null)
+    n=$([ -n "$LAST" ] && git log --oneline "$LAST..HEAD" -- . ':(exclude)conductor' 2>/dev/null | wc -l || echo 0)
+    [ "$n" -ge 3 ] && echo "⚠️ $n code commits since the conductor was touched — tick plan tasks or /checkpoint."
+  fi
+  awk '/^## /{a=($0=="## Active")} a' "$C/tracks.md" 2>/dev/null | grep -oE 'tracks/[^ )`]+/plan\.md' | while read -r p; do
+    f="$C/$p"; [ -f "$f" ] || { echo "⚠️ Plan missing: $p"; continue; }
+    grep -qE '^[[:space:]]*- \[( |~)\]' "$f" || { grep -qE '^[[:space:]]*- \[x\]' "$f" && echo "⚠️ $(basename "$(dirname "$p")") looks finished — move it to ## Done."; }
+  done
+  [ "$(wc -l < "$P")" -gt 72 ] && echo "⚠️ pulse.md is over its cap — /checkpoint rewrites it."
+  r=$(grep -c '^## ' "$C/relay.md" 2>/dev/null); [ "${r:-0}" -gt 12 ] && echo "⚠️ relay.md has $r entries — /checkpoint trims it."
+}
+
 if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
   echo "🎵 $(basename "$root") has a conductor — run /conductor to boot, /checkpoint to end."
   update_notice
+  drift_notice
   exit 0
 fi
```
Then delete `agents/drift-watchdog.md` and its line in `README.md:27`; add a CHANGELOG entry. Copy the hook change into the plugin's own `.claude/hooks/` if it carries one (`scripts/check.sh` will tell you).

**D5 — light: drop "plan first" and generic verify lines**
```diff
--- a/templates/workflow-light.md
+++ b/templates/workflow-light.md
@@ -42,17 +42,11 @@
 2. **Mark In Progress:** In the track's `plan.md`, change the task from `[ ]` to `[~]`
 
-3. **Plan Approach:**
-   - Review the task requirements and acceptance criteria
-   - Identify any dependencies or blockers
-   - Decide if tests are valuable for this task (complex logic, regressions, integrations)
-
-4. **Execute:**
+3. **Execute:**
    - Implement the feature or fix
-   - Write tests if planned in step 3 (not mandatory but recommended for non-trivial logic)
-   - Verify the implementation works as expected
+   - Write tests where they earn their keep (complex logic, regressions, integrations)
 
-5. **Verify:**
-   - Run any existing tests to ensure nothing is broken: `CI=true <test command>`
-   - Check for obvious regressions
+4. **Test:** run the existing tests: `CI=true <test command>`
```
(Renumber steps 6–9 → 5–8.)

**D6 — strict: drop generic textbook sections**
Delete `## Testing Requirements` (lines 219-240) and `## Deployment Workflow` (lines 255-282).

**D7 — style hook in normal voice** (`~/.claude/hooks/style-rule.txt`, affects every project)
```diff
-STYLE RULE — ENFORCED, NOT OPTIONAL. Arnar has a reading disability.
-Default reply = UNDER 6 LINES. Plain English. No jargon without a plain-word gloss.
-No preamble. No recap of his question. No closing summary. No "let me know if...".
-Do NOT write plan/report files unless he asked for one.
-Do NOT offer to build things mid-answer — answer the question, stop.
-He asked a question -> give the answer, then STOP.
-Only expand when he explicitly says "why" or "explain", and even then stay tight.
+Arnar has a reading disability, so every reply has to be easy to read at a glance.
+Keep replies under 6 lines unless he says "why" or "explain"; even then keep it tight.
+Use plain English and explain any jargon in a few plain words.
+Lead with the answer. Skip preamble, recaps of his question, closing summaries and "let me know if…".
+Write a plan or report file only when he asks for one.
+When he asks a question, answer it and end there; don't offer to build extra things.
```

**D8 — global CLAUDE.md: fact, not a task** (affects every project)
```diff
-- **Timezone:** Europe/Oslo
+- **Based in:** Sweden · **Timezone:** Europe/Oslo (same clock as Stockholm)
@@
-- Correct the site's location info: the owner is based in Sweden, not Norway.
```

---

## Before you trust any of this

This audit did not run your code or prompts, so it has not measured what any change does on your project. Test each change before you rely on it.

How to test, cheaply: change **one** thing at a time, then work normally in one project for a session or two. Watch for: fewer wasted turns, same quality, nothing forgotten. If something gets worse, undo just that change.
Order that pays most first: H1 (update the fleet) → D4 (watchdog) → D2/D3/D5/D6 (templates, then refresh the fleet again) → D7/D8.

Sources: Anthropic's audit guides shipped with Claude Code (`/claude-api harness-audit`, `/claude-api prompt-audit`); coverage of the "Unhobbling agent harnesses" post — [InfoQ](https://infoq.com/news/2026/12/anthropic-agent-harnesses), [The New Stack](https://thenewstack.io/anthropic-claude-harness-audit/).
