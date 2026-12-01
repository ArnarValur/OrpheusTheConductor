# Releasing Orpheus

One release = one small version bump = one PR. Never merge or publish without Arnar's go.

1. **Bump** the version in `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`.
2. **CHANGELOG** — add `## {version} — {YYYY-MM-DD}` at the top with one line per change.
3. **Emitted commands** — an edit to `/conductor` or `/checkpoint` goes into `templates/commands/` and `commands/` (plugin copy), and the local self-host copy in `.claude/commands/` (template minus its header line). `/conductor-update` has no plugin copy: edit `templates/commands/conductor-update.md` and the self-host copy. Consumer repos learn about the release from `main`'s `plugin.json` and fetch it by tag, so tag right after the merge.
4. **Check** — `sh scripts/check.sh` exits 0.
5. **PR** for review. Test the branch on PlutoII first: `claude --plugin-dir ~/Projects/Orpheus`, then a `/conductor-init` refresh in a scratch project.
6. **After merge** — tag the merge: `git tag v{version} && git push origin v{version}`.
7. **Install** on PlutoII: `claude plugin marketplace update merkurial-studio && claude plugin update orpheus@merkurial-studio`.
8. **`/checkpoint`** in Orpheus so the pulse and relay record the release.
