---
description: Opens a new conductor track — a short interview grounded in the glossary, ADRs and PRD, then spec.md and a phased plan.md under conductor/tracks/{domain}/ and a one-liner in tracks.md. Use when the user says "new track", or wants to start a feature, bug fix, chore or spike as tracked work with a spec and plan.
---

# New Track — Create a Domain-Aware Track

When the user invokes `/new-track`, execute this sequence to create a new track with full spec and plan artifacts, informed by the project's domain glossary, ADRs, and PRD.

---

## Step 1: Gather Track Information

Ask the user for:

1. **Track description** — What does this track accomplish? (e.g., "Add user authentication with OAuth2")
2. **Track type** — Select one:
   - `feature` — New functionality
   - `bug` — Defect fix
   - `chore` — Maintenance, refactoring, tooling
   - `spike` — Research or investigation (no deliverable code)

If the user provides a description inline (e.g., `/new-track add rate limiting`), use that as the description and infer the type. Only ask for clarification if the type is ambiguous.

---

## Step 1b: Load Domain Context

Before any domain-related question or spec interview, load all context documents that exist. Lazy files may be absent — that is a valid state.

| File | Use during this command |
|------|-------------------------|
| `conductor/project-context.md` | Identity + operational guardrails |
| `conductor/context.md` | Domain glossary — use these terms verbatim in questions / suggestions |
| `conductor/prd.md` | Product scope — surface relevant in-scope features when proposing track scope; surface out-of-scope items to avoid relitigating |
| `conductor/adr/` | Settled decisions — read titles only (`head -1 conductor/adr/*.md`), then open in full every ADR whose title or text touches this track's area (`grep -li '<key term>' conductor/adr/*.md`; when unsure, open it). Propose ADR-consistent options; never re-litigate without an explicit user request |
| `conductor/workflow.md` | Strict vs Light — drives plan-generation rules in Step 4 |

If `conductor/` does not exist, halt with:
> "Conductor is not initialized in this project. Run `/conductor-init` first."

If `conductor/project-context.md` does not exist, halt with:
> "`conductor/project-context.md` is missing — recover it from git history: `git log --oneline --all -- conductor/project-context.md`, then `git checkout <sha> -- conductor/project-context.md`."

Other files (`context.md`, `prd.md`, `adr/*`) are LAZY — their absence is fine. Note absences internally and proceed.

---

## Step 2: Domain Selection

Existing domains are the directory names under `conductor/tracks/` (enumerate live — there is no domain table to maintain). Caution levels come from the **Caution Levels** section of `conductor/project-context.md`.

Present the existing domains to the user:

> "Which domain does this track belong to?"
>
> {list of existing domains, annotated with caution levels where project-context defines them}
>
> Or: **Create a new domain**

If the user creates a new domain:

- Ask for: domain name (lowercase, kebab-case). The domain exists once its first track folder is created — no registry row anywhere.
- If the domain warrants a caution level, suggest the user add a row to the Caution Levels table in `project-context.md`.

For any domain marked 🔴 (Critical / Tread Carefully) in project-context, warn:

> "⚠️ This domain is marked as sensitive. Extra caution will be applied during implementation."

---

## Step 3: Create Track Folder

Generate a track ID and create the folder:

```text
conductor/tracks/{domain}/{snake_case_name}_{YYYYMMDD}/
```

**Track ID format:** `{snake_case_name}_{YYYYMMDD}`

Example: `conductor/tracks/api/rate_limiting_20260525/`

**Duplicate check:** Before creating, verify no existing track directory shares the same short name (the part before the date). If a duplicate exists, inform the user and ask them to choose a different name or resume the existing track.

---

## Step 4: Generate Track Files (Domain-Aware)

Create the following files in the new track folder.

> **No `metadata.json`.** It is retired — type, status, and dates live in the plan header and the `tracks.md` one-liner. Never write one.

### `spec.md` (domain-aware interview)

Run an interactive specification interview. Ask 3–5 clarifying questions (sequentially, one at a time) to flesh out the standard spec sections.

**Domain-awareness rules:**

1. **Use glossary terms verbatim.** When `context.md` exists, the entity / relationship / terminology terms in it are the project's ubiquitous language. Phrase every question using those terms.
2. **Respect ADRs.** When proposing options, default to choices consistent with `adr/*`. If a proposed option would conflict with an ADR, surface the ADR title in the question and ask the user whether they want to revisit it (an ADR superseder is a separate decision — see Step 6).
3. **Anchor scope to PRD.** When `prd.md` exists, cite the in-scope item this track delivers, and explicitly check the out-of-scope list to avoid feature-creep.

**Sections to populate:**

- **Overview** — What problem does this solve?
- **Functional Requirements** — What must it do?
- **Non-Functional Requirements** — Performance, security, etc. (if applicable)
- **Acceptance Criteria** — How do we know it's done?
- **Edge Cases & Constraints** — What could go wrong?
- **Dependencies** — Other tracks or systems this depends on
- **Out of Scope** — What this track explicitly does NOT cover

For each question, provide 2–3 suggested answers (defaulting to ADR-consistent choices) plus a write-in option. Tailor questions based on track type:

- **Feature:** user-facing behavior, UI, data flow
- **Bug:** reproduction steps, expected vs actual, severity
- **Chore:** scope, affected systems, success criteria
- **Spike:** research questions, time-box, deliverables

### Accumulation during the interview

Maintain two internal lists. **Do NOT write to disk during the interview** — only at command end (Steps 6–7).

| List | Triggers | Example |
|------|----------|---------|
| **New domain terms** | A noun comes up that's not in `context.md` and seems to be a real domain concept | "`RateLimitPolicy` — a per-route configuration governing throttle behavior" |
| **ADR candidates** | A decision passes the ADR test ([conductor-writes W3](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md)) | "Use token-bucket over leaky-bucket for the limiter algorithm" |

Present the drafted `spec.md` for user review and approval before writing.

### `plan.md`

Generate a phased implementation plan based on the approved spec and `conductor/workflow.md`. Open with a short header (type, status, created date — the facts `metadata.json` used to carry), then the phases:

1. **Research & Design** phase
2. **Implementation** phase (with test-first sub-tasks if strict workflow)
3. **Integration & Polish** phase
4. **Wrap-up** phase — docs and cleanup. No manual sign-off task: Claude verifies its own work; the human speaks up if something is wrong

Close the plan with a `## Decisions` section for **track-scoped** decisions, numbered `D1`, `D2`, … — one line each. Decisions that meet the three-criteria ADR test go to `conductor/adr/` instead (Step 7); D-numbers are for the rest, and relay entries cite them.

Each task uses checkbox format:

```markdown
- [ ] Task: {description}
    - [ ] {sub-task}
    - [ ] {sub-task}
```

If the workflow is **strict mode**, each implementation task must follow TDD:

```markdown
- [ ] Task: Implement {feature}
    - [ ] Write tests for {feature}
    - [ ] Implement {feature} to pass tests
```

Present the drafted `plan.md` for user review and approval before writing.

### `index.md`

```markdown
# Track: {track_id}

- [Specification](./spec.md)
- [Implementation Plan](./plan.md)
```

---

## Step 5: Update `conductor/tracks.md`

Add ONE line under the `## Active` section — boot reads only these one-liners, so detail stays in the track folder:

```markdown
- ▶️ **{track_id}** — {type}: {one-line state} → tracks/{domain}/{track_id}/plan.md
```

---

## Step 6: Domain Glossary Update

For the **New domain terms** accumulated in Step 4, run the glossary batch: [conductor-writes W2](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md). Ask: "These terms came up during the spec interview that aren't yet in the glossary. Should I add them?"

---

## Step 7: ADR Batch (Command-End)

Run the ADR batch once, at command end: [conductor-writes W3](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md). Ask: "These architectural decisions surfaced while specifying this track. Which should be recorded as ADRs?"

---

## Step 8: Index Touch

If `context.md` was created this run: [conductor-writes W4](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md).

---

## Step 9: Git Commit

Commit only what this run wrote (the track folder, `tracks.md`, `context.md`, new ADR files, `index.md`): [conductor-writes W5](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md). Message: `track: create {track_id} ({N glossary terms}, {M ADRs})`, or `track: create {track_id}` when neither glossary nor ADRs were touched.

---

## Step 10: Confirm

Tell the user:

> "✅ Track `{track_id}` created at `conductor/tracks/{domain}/{track_id}/`.
>
> - Glossary updates: **{N terms}**
> - ADRs recorded: **{M}** ({titles if any})
> - Deferred ADR candidates: **{N}** — {only if N > 0: "they live only in this chat until `/checkpoint` carries them into pulse's Next queue"}
>
> **Next steps:**
>
> - Review the spec: `conductor/tracks/{domain}/{track_id}/spec.md`
> - Start implementation: run `/conductor` and select this track
> - Create another track: `/new-track`"

---

## Session Behavior

- Ask questions per [conductor-writes W1](${CLAUDE_PLUGIN_ROOT}/protocols/conductor-writes.md).
- `/new-track` writes only the new track folder, `tracks.md` (one line under `## Active`), approved glossary terms, approved ADRs, and the one-line link flip in `index.md` (Step 8). Never `pulse.md` or `relay.md` — those belong to `/checkpoint`.

## Gotchas

- **The one-liner's pointer must include the domain** — `→ tracks/{domain}/{track_id}/plan.md`. Boot and the boot hook's drift check follow that exact path; a pointer without the domain reads as a missing plan.
