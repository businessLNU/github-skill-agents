#!/usr/bin/env bash
# SessionStart-Hook (Matcher "clear"): meldet dem neuen Fenster eine frische Uebergabe_Sitzung.md.
# Sucht im Projektordner und, falls .claude/nachtlauf.env existiert, in <NL_BASIS>/aktuell/.
# Liest die Konfiguration nur (kein source: ein globaler Hook führt keinen Code fremder Repos aus).
# Ohne frische Datei: keine Ausgabe, Exit 0. Frisch = jünger als NL_UEBERGABE_STUNDEN (Standard 24).
set -u
stunden="${NL_UEBERGABE_STUNDEN:-24}"
case "$stunden" in ''|*[!0-9]*) stunden=24 ;; esac
projekt="${CLAUDE_PROJECT_DIR:-$PWD}"

kandidaten=("$projekt/Uebergabe_Sitzung.md")
env="$projekt/.claude/nachtlauf.env"
if [ -f "$env" ]; then
  basis="$(sed -n 's/^[[:space:]]*NL_BASIS=//p' "$env" | tail -n 1)"
  basis="${basis%%#*}"
  basis="$(printf '%s' "$basis" | sed -e 's/[[:space:]]*$//' -e 's/^"\(.*\)"$/\1/' -e "s/^'\(.*\)'\$/\1/")"
  basis="${basis//\$\{HOME\}/$HOME}"
  basis="${basis//\$HOME/$HOME}"
  case "$basis" in "~"/*) basis="$HOME/${basis#\~/}" ;; esac
  case "$basis" in /*) kandidaten+=("$basis/aktuell/Uebergabe_Sitzung.md") ;; esac
fi

beste=""
for f in "${kandidaten[@]}"; do
  [ -f "$f" ] || continue
  [ -n "$(find "$f" -mmin "-$((stunden * 60))" 2>/dev/null)" ] || continue
  if [ -z "$beste" ] || [ "$f" -nt "$beste" ]; then beste="$f"; fi
done
[ -n "$beste" ] || exit 0

stand="$(date -r "$beste" '+%Y-%m-%d %H:%M' 2>/dev/null || echo unbekannt)"
echo "Frische Übergabe: $beste (Stand $stand). Das ist eine normale Sitzungsübergabe (Skill uebergabe), kein Nachtlauf. Zuerst diese Datei lesen, dann \`git status -sb\` prüfen und beim Punkt „Zuerst“ weitermachen. Entscheidungen des Nutzers nicht neu verhandeln."
exit 0
