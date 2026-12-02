#!/usr/bin/env bash
# Template: Orpheus v3.8 | Emitted into consumer repos at .claude/hooks/conductor-boot.sh. SessionStart hook. Self-contained, read-only.
# Local session: one reminder line. Cloud session (CLAUDE_CODE_REMOTE=true, e.g. a project thread): a read-only
# snapshot of the conductor's hot set plus the thread rules, so the session starts oriented without /conductor.
# Project threads open in the folder ABOVE the repos, where no repo's hook fires. There, run it by hand
# (the project instructions say so): for f in */.claude/hooks/conductor-boot.sh; do [ -f "$f" ] && bash "$f"; done
# Then this script boots the repo it lives in. Works for conductor/ in the repo and for an own-repo conductor (pulse.md at the root).

# Which repo: the session's project dir when it holds a conductor, else the repo this script lives in.
has_conductor() { [ -f "$1/conductor/pulse.md" ] || { [ -f "$1/pulse.md" ] && [ -f "$1/workflow.md" ]; }; }
root="${CLAUDE_PROJECT_DIR:-$PWD}"
has_conductor "$root" || root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." 2>/dev/null && pwd)"
[ -n "$root" ] && has_conductor "$root" && cd "$root" || exit 0
if [ -f conductor/pulse.md ]; then C=conductor; else C=.; fi

# Update notice: this conductor's stamp vs the latest Orpheus release. Read-only, 2 s cap, silent when
# offline or when ORPHEUS_UPDATE_CHECK=off.
update_notice() {
  [ "${ORPHEUS_UPDATE_CHECK:-on}" = "off" ] && return 0
  have=$(head -n 1 "$C/.orpheus-version" 2>/dev/null | tr -d '[:space:]')
  latest=$(curl -fsS -m 2 "https://raw.githubusercontent.com/ArnarValur/OrpheusTheConductor/main/.claude-plugin/plugin.json" 2>/dev/null \
    | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)
  [ -n "$latest" ] && [ "$have" != "$latest" ] || return 0
  [ -n "$have" ] && [ "$(printf '%s\n%s\n' "$have" "$latest" | sort -V | tail -n 1)" = "$have" ] && return 0
  echo "🔔 Orpheus $latest is out (this conductor: ${have:-before 3.7}). Run /conductor-update when it suits; it keeps this project's own rules and ships a PR."
}

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  echo "🎵 $(basename "$root") has a conductor — run /conductor to boot, /checkpoint to end."
  update_notice
  exit 0
fi

section() { awk -v h="$2" '/^## /{a=(index($0,h)==4)} a' "$1" 2>/dev/null; }
{
  echo "# Conductor snapshot: $(basename "$root") (cloud session, read-only)"
  echo
  update_notice
  section "$C/pulse.md" "📍 Now"
  section "$C/pulse.md" "📋 Next"
  echo
  echo "## Last session"
  awk '/^## /{n++} n==2{exit} n==1' "$C/relay.md" 2>/dev/null
  echo
  section "$C/tracks.md" "Active"
  echo
  section "$C/workflow.md" "The Two Laws"
  section "$C/workflow.md" "Local rules"
  [ -s "$C/inbox.md" ] && { echo; echo "## Inbox (waiting for /checkpoint)"; tail -n +2 "$C/inbox.md"; }
  echo
  echo "## Thread mode (this is a cloud session)"
  echo "- Work on this session's branch and ship by pull request. Never push to main."
  echo "- /checkpoint here commits pulse and relay on this branch and pushes the branch; it does not fold to main. The PR carries it."
  echo "- Put the session story in the PR body as well."
  echo "- Load anything else (track plans, ADRs, full workflow) only when the work needs it."
} | head -n 160
exit 0
