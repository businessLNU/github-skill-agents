#!/usr/bin/env bash
# Nachtlauf beginnen oder beenden.
#   start.sh [--fenster NAME] [--konfig DATEI]   legt <NL_BASIS>/<datum>/ an und setzt die Sperre LAUF-AKTIV
#   start.sh --ende [--konfig DATEI]             entfernt die Sperre
# Exit 3 = es läuft schon ein Nachtlauf.
set -euo pipefail
hier="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=gemeinsam.sh
. "$hier/gemeinsam.sh"

fenster="${HOSTNAME:-host}:$PPID"; ende=0
while [ $# -gt 0 ]; do
  case "$1" in
    --fenster) fenster="${2:?Name fehlt}"; shift 2 ;;
    --konfig)  NL_KONFIG="${2:?Datei fehlt}"; shift 2 ;;
    --ende)    ende=1; shift ;;
    -h|--help) sed -n '2,5p' "$0"; exit 0 ;;
    *) nl_fehler "unbekannte Option: $1" ;;
  esac
done
nl_konfig
sperre="$NL_BASIS/LAUF-AKTIV"

if [ "$ende" = 1 ]; then
  if [ -f "$sperre" ]; then rm -f "$sperre"; echo "Sperre entfernt: $sperre"; else echo "Keine Sperre: $sperre"; fi
  exit 0
fi

datum="$(date +%F)"
NL_DIR="$NL_BASIS/$datum"
mkdir -p "$NL_BASIS"
if ! ( set -o noclobber
       printf 'fenster=%s\nstart=%s\nordner=%s\n' "$fenster" "$(date '+%F %T %Z')" "$NL_DIR" > "$sperre" ) 2>/dev/null; then
  echo "NACHTLAUF LAEUFT BEREITS – nichts bauen, committen oder live schalten:" >&2
  cat "$sperre" >&2
  exit 3
fi

mkdir -p "$NL_DIR/bin" "$NL_DIR/belege" "$NL_DIR/vorlagen"
for f in gemeinsam.sh lauf.sh warte.sh kopie.sh pruefe-umgebung.sh; do cp "$hier/$f" "$NL_DIR/bin/"; done
chmod +x "$NL_DIR/bin/"*.sh
cp "$hier/../vorlagen/"*.md "$NL_DIR/vorlagen/"
cp "$hier/../referenz/proben.md" "$NL_DIR/"
for f in regeln-bauen.md Uebergabe_Sitzung.md; do
  [ -f "$NL_DIR/$f" ] || cp "$hier/../vorlagen/$f" "$NL_DIR/"
done
[ -f "$NL_DIR/agenten.txt" ] || echo "# Zeit | Agent-ID | Etappe | Modell | Grund (bei Opus) | Aufrufe | Token" > "$NL_DIR/agenten.txt"

repo="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
{
  cat "$NL_KONFIG"
  echo
  echo "# gesetzt von start.sh am $(date '+%F %T')"
  printf 'NL_DIR=%q\nNL_REPO=%q\n' "$NL_DIR" "$repo"
} > "$NL_DIR/nachtlauf.env"
ln -sfn "$datum" "$NL_BASIS/aktuell"

echo "NL=$NL_DIR"
echo "Repo: $repo · Sperre: $sperre"
