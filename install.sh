#!/usr/bin/env bash
# Installiert Skill und Agenten ohne Plugin-System.
#   ./install.sh                  → ~/.claude (für alle Projekte)
#   ./install.sh --projekt PFAD   → PFAD/.claude (nur dieses Projekt, legt die Konfig-Vorlage an)
set -euo pipefail
quelle="$(cd "$(dirname "$0")" && pwd)"
ziel="$HOME/.claude"; projekt=""
case "${1:-}" in
  --projekt) projekt="$(cd "${2:?Pfad fehlt}" && pwd)"; ziel="$projekt/.claude" ;;
  -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
  "") ;;
  *) echo "unbekannte Option: $1" >&2; exit 2 ;;
esac

mkdir -p "$ziel/skills" "$ziel/agents"
rm -rf "$ziel/skills/nachtlauf"
cp -R "$quelle/skills/nachtlauf" "$ziel/skills/"
chmod +x "$ziel/skills/nachtlauf/scripts/"*.sh
for f in "$quelle/agents/"*.md; do
  z="$ziel/agents/$(basename "$f")"
  if [ -f "$z" ] && ! cmp -s "$f" "$z"; then cp "$z" "$z.bak"; echo "Sicherung: $z.bak"; fi
  cp "$f" "$z"
done
if [ -n "$projekt" ] && [ ! -f "$ziel/nachtlauf.env" ]; then
  cp "$quelle/skills/nachtlauf/vorlagen/nachtlauf.env" "$ziel/nachtlauf.env"
  echo "Konfig-Vorlage angelegt: $ziel/nachtlauf.env – bitte anpassen"
fi
echo "Installiert nach $ziel"
echo
(cd "${projekt:-$HOME}" && "$ziel/skills/nachtlauf/scripts/pruefe-umgebung.sh") || true
