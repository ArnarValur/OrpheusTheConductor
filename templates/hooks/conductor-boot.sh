#!/usr/bin/env bash
# Template: Orpheus v3.1 | Emitted into consumer repos at .claude/hooks/conductor-boot.sh. SessionStart hook. Self-contained, read-only.
# Local session: one reminder line. Cloud session (CLAUDE_CODE_REMOTE=true, e.g. a project thread): a read-only
# snapshot of the conductor's hot set plus the thread rules, so the session starts oriented without /conductor.
cd "${CLAUDE_PROJECT_DIR:-$PWD}" 2>/dev/null || exit 0
[ -f conductor/pulse.md ] || exit 0

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  echo "🎵 This repo has a conductor/ — run /conductor to boot, /checkpoint to end."
  exit 0
fi

section() { awk -v h="$2" '/^## /{a=(index($0,h)==4)} a' "$1" 2>/dev/null; }
{
  echo "# Conductor snapshot (cloud session, read-only)"
  echo
  section conductor/pulse.md "📍 Now"
  section conductor/pulse.md "📋 Next"
  echo
  echo "## Last session"
  awk '/^## /{n++} n==2{exit} n==1' conductor/relay.md 2>/dev/null
  echo
  section conductor/tracks.md "Active"
  echo
  section conductor/workflow.md "The Two Laws"
  [ -s conductor/inbox.md ] && { echo; echo "## Inbox (waiting for /checkpoint)"; tail -n +2 conductor/inbox.md; }
  echo
  echo "## Thread mode (this is a cloud session)"
  echo "- Work on this session's branch and ship by pull request. Never push to main."
  echo "- /checkpoint here commits pulse and relay on this branch and pushes the branch; it does not fold to main. The PR carries it."
  echo "- Put the session story in the PR body as well."
  echo "- Load anything else (track plans, ADRs, full workflow) only when the work needs it."
} | head -n 160
exit 0
