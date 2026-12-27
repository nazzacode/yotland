#!/usr/bin/env bash
# scrub-check [--staged | --commits RANGE] [--extra FILE]: fail if the tree holds a personal string. Binary files are searched too.
#   default   every tracked + untracked, not ignored file
#   --staged  only what is about to be committed (pre-commit hook), read from the index
#   --commits every commit of a range (main..HEAD): its files and its message
#   --extra   more patterns, one per line (kept outside this repo)
# Patterns use [x] brackets so this file passes its own check. Allowed strings are cut out first, then the line is searched again.
set -euo pipefail
export LC_ALL=C # binary files: bytes, not letters
cd "$(git rev-parse --show-toplevel)"

patterns=(
  'n[a]than'                                   # a name; the GitHub handle nazzacode is fine
  '/h[o]me/[a-z]'                              # home directories (you, yotland, nixos allowed below)
  't[s]\.net' '\b10[0]\.[0-9]+\.[0-9]+\.[0-9]+\b' '192\.16[8]\.' '\b10\.[0-9]+\.[0-9]+\.[0-9]+\b'
  '[a-z0-9._%+-]+@[a-z0-9.-]+\.(com|net|org|ai|io|co|uk|dev|me|eu|de)\b'
  'h[o]meserver' 't[h]inkpad' '\.config/n[i]xos'
  'dot[f]iles/' 'live[w]all' 'colon[n]ade' 'vox[c]lean' 'vox[c]aret' 'vox[a]sk' 'claude[C]hats' '\bfile[S]ync' '\bnix[S]ync' 'leadg[e]n' # names from the private configuration this comes from
  'gh[pousr]_[A-Za-z0-9]{20}' 's[k]-[A-Za-z0-9_-]{20}' 'lin_ap[i]_' 'tske[y]-' 'BEGIN [A-Z ]*PRIVATE KE[Y]' 'ps[k]='
)
allowed='/h[o]me/(you|yotland|nixos)\b|noreply@anthropic\.com|git@github\.com'

staged=0 range='' where=''
while [ $# -gt 0 ]; do
  case $1 in
    --staged) staged=1 ;;
    --commits) range=$2; shift ;;
    --extra) while IFS= read -r l; do [ -n "$l" ] && patterns+=("$l"); done < "$2"; shift ;;
    *) echo "usage: scrub-check [--staged | --commits RANGE] [--extra FILE]" >&2; exit 2 ;;
  esac
  shift
done
re=$(IFS='|'; echo "${patterns[*]}")
# a pattern grep cannot parse would match nothing and look clean
grep -qiE "$re" /dev/null || [ $? = 1 ] || { echo "scrub-check: bad pattern" >&2; exit 2; }

check() { # reads $names, searches with grep_in
  hits=$(grep_in "$re" | tr -d '\000' | sed -E "s#$allowed##gI" | grep -aiE "$re" || true)
  files=$(printf '%s\n' "$names" | grep -iE "$re|\.(age|pem|key|kdbx|py[co])$|(^|/)(secrets?|\.env|__pycache__)(/|$)" || true)
  if [ -n "$hits$files" ]; then
    [ -z "$hits" ] || printf '%s\n' "$hits" | tr -cd '[:print:]\n' | cut -c1-200 >&2
    [ -z "$files" ] || printf 'file name: %s\n' "$files" >&2
    echo "scrub-check: personal strings found (above)$where" >&2
    exit 1
  fi
  echo "scrub-check: clean ($(printf '%s\n' "$names" | grep -c .) files)$where"
}
each() { [ -z "$names" ] || printf '%s\n' "$names" | tr '\n' '\0' | xargs -0 "$@"; }

if [ -n "$range" ]; then
  commits=$(git rev-list --reverse "$range")
  for c in $commits; do
    where=" in $(git log -1 --format='%h %s' "$c")"
    names=$(git ls-tree -r --name-only "$c")
    grep_in() { git log -1 --format=%B "$c" | grep -aniE "$1"; git grep -aniE "$1" "$c" --; }
    check
  done
elif [ "$staged" = 1 ]; then
  names=$(git diff --cached --name-only --diff-filter=ACMR)
  grep_in() { each git grep --cached -naiE "$1" -- ; }
  check
else
  names=$(git ls-files -co --exclude-standard | while IFS= read -r f; do [ -f "$f" ] && echo "$f"; done)
  grep_in() { each grep -nHaiE "$1" -- ; }
  check
fi
