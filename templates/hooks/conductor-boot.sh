#!/usr/bin/env bash
# Template: Orpheus v3.9 | Emitted into consumer repos at .claude/hooks/conductor-boot.sh. SessionStart hook. Self-contained, read-only.
# Local session: one reminder line, plus drift warnings when something is off. Cloud session (CLAUDE_CODE_REMOTE=true, e.g. a project thread): a read-only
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

# Drift notice: the checks the drift-watchdog agent used to run, as plain shell. Read-only, silent when
# nothing is off. A stale pulse and an oversized hot set are /conductor's warnings (Step 4), not repeated here.
# Thresholds: 3 code commits, 72 pulse lines, 12 relay entries.
drift_notice() {
  if [ "$C" = conductor ] && [ ! -d conductor/.git ]; then
    last=$(git log -1 --format=%H -- conductor/ 2>/dev/null)
    n=0; [ -n "$last" ] && n=$(git log --oneline "$last..HEAD" -- . ':(exclude)conductor' 2>/dev/null | wc -l)
    [ "$n" -ge 3 ] && echo "⚠️ $n code commits since the conductor was last touched — tick the plan's tasks, or /checkpoint."
  fi
  awk '/^## /{a=($0=="## Active")} a' "$C/tracks.md" 2>/dev/null | grep -oE 'tracks/[^ )`]+/plan\.md' | while read -r p; do
    if [ ! -f "$C/$p" ]; then echo "⚠️ Plan missing: $p"
    elif ! grep -qE '^[[:space:]]*- \[( |~)\]' "$C/$p" && grep -qE '^[[:space:]]*- \[x\]' "$C/$p"; then
      echo "⚠️ $(basename "$(dirname "$p")") looks finished — move its line to ## Done in tracks.md."
    fi
  done
  [ "$(wc -l < "$C/pulse.md" 2>/dev/null || echo 0)" -gt 72 ] && echo "⚠️ pulse.md is over its ~60-line cap — /checkpoint rewrites it."
  r=$(grep -c '^## ' "$C/relay.md" 2>/dev/null); [ "${r:-0}" -gt 12 ] && echo "⚠️ relay.md has $r entries — /checkpoint trims it to the newest 8."
  return 0
}

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  echo "🎵 $(basename "$root") has a conductor — run /conductor to boot, /checkpoint to end."
  update_notice
  drift_notice
  exit 0
fi

section() { awk -v h="$2" '/^## /{a=(index($0,h)==4)} a' "$1" 2>/dev/null; }
{
  echo "# Conductor snapshot: $(basename "$root") (cloud session, read-only)"
  echo
  update_notice
  drift_notice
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
