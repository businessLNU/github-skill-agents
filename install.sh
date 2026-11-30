#!/usr/bin/env bash
# Installiert Skill und Agenten ohne Plugin-System.
#   ./install.sh                  → ~/.claude (für alle Projekte)
#   ./install.sh --projekt PFAD   → PFAD/.claude (nur dieses Projekt, legt die Konfig-Vorlage an)
set -euo pipefail
quelle="$(cd "$(dirname "$0")" && pwd)"
ziel="$HOME/.claude"; projekt=""
case "${1:-}" in
  --projekt)
    [ -n "${2:-}" ] || { echo "Pfad fehlt: --projekt PFAD (z. B. --projekt .)" >&2; exit 2; }
    [ -d "$2" ] || { echo "Ordner nicht gefunden: $2 (Platzhalter durch echten Pfad ersetzen, z. B. --projekt .)" >&2; exit 2; }
    projekt="$(cd "$2" && pwd)"; ziel="$projekt/.claude" ;;
  -h|--help) sed -n '2,4p' "$0"; exit 0 ;;
  "") ;;
  *) echo "unbekannte Option: $1 (Kommentare mit # nicht mitkopieren)" >&2; exit 2 ;;
esac

mkdir -p "$ziel/skills" "$ziel/agents"
for s in "$quelle/skills/"*/; do
  n="$(basename "$s")"
  rm -rf "$ziel/skills/$n"
  cp -R "${s%/}" "$ziel/skills/"
  if [ -d "$ziel/skills/$n/scripts" ]; then chmod +x "$ziel/skills/$n/scripts/"*.sh; fi
done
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
# Hooks: nur vorschlagen, nicht in fremde Einstellungen schreiben.
hook="$ziel/skills/uebergabe/scripts/neues-fenster.sh"
stil="$ziel/skills/uebergabe/scripts/antwortstil.sh"
cat <<EOF
Optional – zwei Hooks: Übergabe nach /clear melden, kurzer Antwortstil in jeder Sitzung.
In $ziel/settings.json unter "hooks" eintragen:
  "SessionStart": [
    { "matcher": "clear", "hooks": [{ "type": "command",
      "command": "\\"$hook\\"", "timeout": 10 }] },
    { "matcher": "startup|resume|clear|compact", "hooks": [{ "type": "command",
      "command": "\\"$stil\\"", "timeout": 10 }] }
  ]

EOF
(cd "${projekt:-$HOME}" && "$ziel/skills/nachtlauf/scripts/pruefe-umgebung.sh") || true
