#!/usr/bin/env bash
# Orpheus /conductor-init — ship the ADR 0005 secrets ignore in conductor/.gitignore.
# Run from the project root. Idempotent. Append only: adds the rules that are missing, never replaces the file.
# Commits only conductor/.gitignore (pathspec), so nothing the human staged rides along.
set -u

[ -d conductor ] || { echo "⚠️ No conductor/ in $PWD — run this from the project root"; exit 1; }

f=conductor/.gitignore
added=""
for rule in 'docs/keys/' '*.env' '.obsidian/'; do
  if ! grep -qxF "$rule" "$f" 2>/dev/null; then
    [ -z "$added" ] && printf '\n# Secrets and local convenience files, never committed (Orpheus, ADR 0005)\n' >> "$f"
    printf '%s\n' "$rule" >> "$f"
    added="${added:+$added }$rule"
  fi
done

if [ -z "$added" ]; then
  echo "🔒 Secrets ignore: already in place"
else
  if [ -d conductor/.git ]; then   # private conductor repo: the ignore lives inside it
    git -C conductor add .gitignore && git -C conductor commit -qm "chore: gitignore secrets (ADR 0005)" -- .gitignore
  elif git rev-parse --git-dir >/dev/null 2>&1; then
    git add conductor/.gitignore && git commit -qm "chore: gitignore conductor secrets (ADR 0005)" -- conductor/.gitignore
  fi
  echo "🔒 Secrets ignore: added $added to $f"
fi

# Files already committed stay in history: list them so the human can decide. Never rewrite history here.
if [ -d conductor/.git ]; then
  tracked=$(git -C conductor ls-files -ci --exclude-from=.gitignore 2>/dev/null)
else
  tracked=$(git ls-files -ci --exclude-from=conductor/.gitignore -- conductor 2>/dev/null)
fi
[ -n "$tracked" ] && printf '⚠️ Already committed and now ignored (still in git history — rotate any real secrets):\n%s\n' "$tracked"
exit 0
