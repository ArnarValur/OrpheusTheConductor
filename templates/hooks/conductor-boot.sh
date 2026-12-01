#!/usr/bin/env bash
# Template: Orpheus v3.1 | Emitted into consumer repos at .claude/hooks/conductor-boot.sh. SessionStart hook. Self-contained, read-only.
# Local session: one reminder line. Cloud session (CLAUDE_CODE_REMOTE=true, e.g. a project thread): a read-only
# snapshot of the conductor's hot set plus the thread rules, so the session starts oriented without /conductor.
cd "${CLAUDE_PROJECT_DIR:-$PWD}" 2>/dev/null || exit 0
[ -f conductor/pulse.md ] || exit 0

# Update notice: this conductor's stamp vs the latest Orpheus release. Read-only, 2 s cap, silent when
# offline or when ORPHEUS_UPDATE_CHECK=off.
update_notice() {
  [ "${ORPHEUS_UPDATE_CHECK:-on}" = "off" ] && return 0
  have=$(head -n 1 conductor/.orpheus-version 2>/dev/null | tr -d '[:space:]')
  latest=$(curl -fsS -m 2 "https://raw.githubusercontent.com/ArnarValur/OrpheusTheConductor/main/.claude-plugin/plugin.json" 2>/dev/null \
    | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$latest" ] && [ "$have" != "$latest" ] || return 0
  [ -n "$have" ] && [ "$(printf '%s\n%s\n' "$have" "$latest" | sort -V | tail -n 1)" = "$have" ] && return 0
  echo "🔔 Orpheus $latest is out (this conductor: ${have:-before 3.7}). Run /conductor-update when it suits; it keeps this project's own rules and ships a PR."
}

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  echo "🎵 This repo has a conductor/ — run /conductor to boot, /checkpoint to end."
  update_notice
  exit 0
fi

section() { awk -v h="$2" '/^## /{a=(index($0,h)==4)} a' "$1" 2>/dev/null; }
{
  echo "# Conductor snapshot (cloud session, read-only)"
  echo
  update_notice
  section conductor/pulse.md "📍 Now"
  section conductor/pulse.md "📋 Next"
  echo
  echo "## Last session"
  awk '/^## /{n++} n==2{exit} n==1' conductor/relay.md 2>/dev/null
  echo
  section conductor/tracks.md "Active"
  echo
  section conductor/workflow.md "The Two Laws"
  section conductor/workflow.md "Local rules"
  [ -s conductor/inbox.md ] && { echo; echo "## Inbox (waiting for /checkpoint)"; tail -n +2 conductor/inbox.md; }
  echo
  echo "## Thread mode (this is a cloud session)"
  echo "- Work on this session's branch and ship by pull request. Never push to main."
  echo "- /checkpoint here commits pulse and relay on this branch and pushes the branch; it does not fold to main. The PR carries it."
  echo "- Put the session story in the PR body as well."
  echo "- Load anything else (track plans, ADRs, full workflow) only when the work needs it."
} | head -n 160
exit 0
