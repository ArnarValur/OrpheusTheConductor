# Orpheus

> A conductor, not a copilot.

Orpheus is a Claude Code plugin that runs the workflow around your code: **spec → plan → implement → review → checkpoint**. It doesn't write the code. It keeps each project's plans, decisions and progress in a `conductor/` folder that lives in git.

Pure markdown and shell. No dependencies.

## Install

```
/plugin marketplace add ArnarValur/OrpheusTheConductor
/plugin install orpheus@merkurial-studio
```

## Commands

| Command | What it does |
|---------|--------------|
| `/conductor-init` | Sets up `conductor/` in a project, or upgrades an old one without losing anything. Also links it as an Obsidian vault at `~/Documents/10 Projects/<project>/conductor` if `~/Documents/10 Projects/` exists. |
| `/conductor` | Starts a session: loads the current state and reports where things stand. |
| `/grill` | Sharpens the project's vocabulary, decisions and requirements. |
| `/new-track` | Starts a new feature with a spec and a step-by-step plan. |
| `/checkpoint` | Saves the session: updates state, logs what happened, merges to main, and updates this project's row on the fleet board. |
| `/conductor-update` | Brings a project's conductor up to the latest Orpheus release as a pull request. Keeps the project's own rules; asks only about real conflicts. Boot shows a 🔔 line when one is out. |

Plus a **boot hook** that prints one line at session start, and warns when the conductor has fallen behind the code (unticked commits, finished tracks still listed as active, pulse or relay over their caps). Plain shell, read-only.

## The `conductor/` folder

| File | Holds |
|------|-------|
| `pulse.md` | Where things stand right now. Its `Captain:` line says what needs you |
| `relay.md` | A short log of each session |
| `tracks/` | One folder per feature: spec and plan |
| `adr/` | Decisions and why they were made |
| `context.md` | The project's vocabulary |
| `prd.md` | What the product should do |
| `agent-rules/` | Lessons learned |
| `workflow.md` | How work is done. Its `## Local rules` section holds the project's own rules, which updates never touch |
| `.orpheus-version` | The Orpheus release this conductor matches |

Want the notes private? Make `conductor/` its own git repo and ignore it in the main one. Orpheus then commits there instead.

## The fleet board

Running several projects at once? `Fleet.md` at the root of your vault (`~/Documents/Fleet.md`) lists every project on one line: 🔴 blocked until you act, 🟡 when you have time, ⚪ nothing for you. Each `/checkpoint` rewrites only its own row; `/conductor-init` adds a missing one. Fill it once for every project with `skills/conductor-init/scripts/fleet-row.sh --seed ~/Projects`. Set `ORPHEUS_FLEET` to move it, or to `off` to turn it off.

## Credits

Orpheus started out inspired by the Conductor extension for gemini-cli, and grew its own way from there.

## License

MIT. See [LICENSE](./LICENSE).
