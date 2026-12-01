#!/usr/bin/env bash
# Orpheus /conductor-init Step 13e — make sure this project has a row on the fleet board.
#   fleet-row.sh                 run from a project root: add its row if missing
#   fleet-row.sh --seed [dir]    one-time: add a row for every conductor in dir (default ~/Projects)
# The board is ${ORPHEUS_FLEET:-~/Documents/Fleet.md}. Skips quietly when ORPHEUS_FLEET=off or its folder is absent.
# Never overwrites an existing row: /checkpoint owns each project's row after this.
set -u

fleet="${ORPHEUS_FLEET:-$HOME/Documents/Fleet.md}"
[ "$fleet" = off ] && { echo "🚀 Fleet board skipped — ORPHEUS_FLEET=off"; exit 0; }
[ -d "$(dirname "$fleet")" ] || { echo "🚀 Fleet board skipped — $(dirname "$fleet") not present"; exit 0; }

if [ ! -f "$fleet" ]; then
  printf '%s\n' '---' 'tags: [meta/index]' 'status: index' "created: $(date +%F)" 'source: claude' '---' '# Fleet' '' \
    '> [!summary] One row per project: what needs you. Each conductor rewrites only its own row at /checkpoint.' '' \
    '| | Project | Needs you | Link | Updated | Where |' '|---|---|---|---|---|---|' > "$fleet"
  echo "🚀 Created $fleet"
fi

has_row() {  # exact project-name match in column 2
  P="$1" awk '{split($0,f,"|"); x=f[3]; gsub(/^[ \t]+|[ \t]+$/,"",x); if (x==ENVIRON["P"]) {found=1; exit}} END{exit !found}' "$fleet"
}

add_row() {  # $1 = project root
  local root="$1" P pulse cap S A U R
  P="$(basename "$root")"
  pulse="$root/conductor/pulse.md"
  [ -f "$pulse" ] || return 0
  has_row "$P" && { echo "   $P: row exists"; return 0; }
  cap="$(sed -n 's/^> \*\*Captain:\*\* *//p' "$pulse" | head -n 1)"
  case "$cap" in
    🔴*|🟡*|⚪*) S="${cap%% *}"; A="${cap#* }" ;;
    *) S="⚪"; A="Not reported yet: the next /checkpoint fills this" ;;
  esac
  A="$(printf '%s' "$A" | tr '|\n' '/ ')"
  U="$(sed -n 's/^> \*\*Updated:\*\* *\([0-9-]\{10\}\( [0-9:]\{5\}\)\{0,1\}\).*/\1/p' "$pulse" | head -n 1)"
  [ -n "$U" ] || U="$(date -r "$pulse" '+%Y-%m-%d %H:%M' 2>/dev/null)"
  R="| $S | $P | $A |  | ${U:-$(date '+%Y-%m-%d %H:%M')} | 🏠 |"
  P="$P" R="$R" awk '{L[++n]=$0; if ($0 ~ /^\|/) last=n}
    END{for(i=1;i<=n;i++){print L[i]; if(i==last) print ENVIRON["R"]} if(!last) print ENVIRON["R"]}' "$fleet" > "$fleet.tmp.$$" \
    && mv "$fleet.tmp.$$" "$fleet"
  echo "   $P: row added ($S)"
}

if [ "${1:-}" = "--seed" ]; then
  dir="${2:-$HOME/Projects}"
  echo "🚀 Seeding the fleet board from $dir"
  for d in "$dir"/*/; do add_row "${d%/}"; done
else
  add_row "$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
fi
exit 0
