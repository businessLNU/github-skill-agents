#!/usr/bin/env bash
# Prüft, ob alles für den Nachtlauf da ist. Exit 1 = Pflichtteil fehlt.
set -u
fehlt=0
case "$(uname -s)" in
  Darwin) inst="brew install"; flockpaket="flock" ;;
  *)      inst="sudo apt-get install (oder dnf/apk)"; flockpaket="util-linux" ;;
esac

zeile() { printf '  %-6s %-14s %s\n' "$1" "$2" "${3:-}"; }
pruef() { # befehl pflicht|optional hinweis
  if command -v "$1" >/dev/null 2>&1; then zeile ok "$1"
  elif [ "$2" = pflicht ]; then zeile FEHLT "$1" "$3"; fehlt=1
  else zeile fehlt "$1" "(optional) $3"; fi
}

echo "Werkzeuge:"
pruef bash   pflicht  "Shell"
pruef git    pflicht  "$inst git"
pruef claude optional "Claude Code: npm install -g @anthropic-ai/claude-code"
pruef flock  optional "Sperre (Ersatz aktiv) – $inst $flockpaket"
if command -v timeout >/dev/null 2>&1 || command -v gtimeout >/dev/null 2>&1; then zeile ok timeout
else zeile fehlt timeout "(optional) Zeitgrenze – $inst coreutils"; fi
pruef pgrep  optional "$inst procps"
pruef awk    pflicht  "$inst gawk"
gv="$(git --version 2>/dev/null | sed -E 's/[^0-9]*([0-9]+)\.([0-9]+).*/\1 \2/')"
if [ -n "$gv" ] && [ "$(echo "$gv" | awk '{print ($1 > 2 || ($1 == 2 && $2 >= 17))}')" = 1 ]; then zeile ok "git >= 2.17"
else zeile FEHLT "git >= 2.17" "für worktree --no-track"; fehlt=1; fi

echo "Installation:"
gefunden=0
top="$(git rev-parse --show-toplevel 2>/dev/null || true)"
for d in "$HOME/.claude" ${top:+"$top/.claude"}; do
  if [ -f "$d/skills/nachtlauf/SKILL.md" ]; then zeile ok Skill "$d/skills/nachtlauf"; gefunden=1; fi
  for a in bau pruefer helfer; do
    [ -f "$d/agents/$a.md" ] && zeile ok "Agent $a" "$d/agents/$a.md"
  done
done
if command -v claude >/dev/null 2>&1 && claude plugin list 2>/dev/null | grep -q nachtlauf; then
  zeile ok Plugin nachtlauf; gefunden=1
fi
[ "$gefunden" = 1 ] || zeile fehlt Skill "./install.sh oder: claude plugin install nachtlauf@github-skill-agents"

echo "Projekt:"
if [ -n "$top" ] && [ -f "$top/.claude/nachtlauf.env" ]; then zeile ok Konfig "$top/.claude/nachtlauf.env"
else zeile fehlt Konfig "vorlagen/nachtlauf.env -> <repo>/.claude/nachtlauf.env"; fi

exit "$fehlt"
