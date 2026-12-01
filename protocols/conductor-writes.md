# Conductor writes — shared protocol

Loaded by `/grill`, `/new-track` and `/conductor-init` when they write into `conductor/`. One home for the blocks they share, so a fix lands once. Emitted `/conductor` and `/checkpoint` keep their own copies, because emitted files must be self-contained.

## W1 — Ask with `AskUserQuestion`

Ask every multiple-choice question and confirmation with `AskUserQuestion`; fall back to plain-text options only if the tool fails.

## W2 — Glossary batch

1. If `conductor/context.md` does NOT exist, create it from `${CLAUDE_PLUGIN_ROOT}/templates/context.md` (strip the header comment), but only once at least one term is approved.
2. Present all proposed terms as one batch, each with its proposed definition.
3. Append approved terms as rows to `## Entities` (and, when relevant, `## Relationships` and `## Terminology Boundaries`). Update the `> Last refined: {datetime}` line.
4. If `context.md` was created this run, do W4 for it.

## W3 — ADR batch (runs once, at command end)

**The ADR test** — record a decision only if it passes all three: **hard to reverse**, **surprising without context**, **a real trade-off**. This is the one definition; everything else points here.

1. Drop every candidate that fails the test.
2. Present the batch as a numbered list: proposed title + one-sentence summary each.
3. Per candidate the human picks **approve**, **reject** or **defer**. Deferred candidates live only in this conversation until `/checkpoint` writes them into pulse's 📋 Next queue. Say so in the command's confirm, every time.
4. Write each approved one to `conductor/adr/{NNNN}-{short-title-kebab}.md` from `${CLAUDE_PLUGIN_ROOT}/templates/adr.md` (strip the header comment), numbered from the highest existing `NNNN`.
5. **Settled ADRs are never edited.** A superseding ADR carries `## Supersedes` with a link to the old one; the old file stays untouched.
6. Settled here is settled: `/checkpoint` writes no ADRs beyond the ones approved in-session and runs no sweep.

## W4 — Index touch

`conductor/index.md` is a static map. The only permitted touch: when a lazy file listed as a plain path came into existence this run, flip that one line into a markdown link. Never append sections, never scan for drift, never write a dead link. ADRs need nothing: `adr/` is listed statically.

## W5 — Commit (and push)

Stage **only the files this command wrote**, by pathspec, so half-done human edits elsewhere in `conductor/` never ride along:

```bash
# conductor/ inside the project repo
git add -- conductor/<file> ...
git commit -m "<message>" -- conductor/<file> ...

# conductor/ is its own repo (conductor/.git exists)
git -C conductor add -- <file> ...
git -C conductor commit -m "<message>" -- <file> ...
git -C conductor push            # only when it has a remote
```

New files need the `git add` first; the pathspec on `commit` keeps anything the human already staged out of it. If the push fails (no network, no credentials), don't retry and don't touch the remote config: say so in the confirm. If nothing was written, skip the commit and say so.
