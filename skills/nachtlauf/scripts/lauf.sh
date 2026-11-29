#!/usr/bin/env bash
# Schweren Lauf (Tests, Wächter, Browser, Build) unter Sperre fahren: nice, Zeitgrenze, Ausgabe in Datei.
#   lauf.sh [-C ordner] <name> [befehl …]   läuft in ordner (sonst hier); ohne Befehl: NL_WAECHTER; ein Argument über bash -c
# Ergebnis: <NL>/belege/<name>/ergebnis.txt (WARTET → LAEUFT → EXIT=<n> … FERTIG). EXIT=124 = Zeitgrenze.
# Ausgabe: nur EXIT und die letzten 20 Zeilen. Exit-Code = der des Laufs.
set -uo pipefail
hier="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=gemeinsam.sh
. "$hier/gemeinsam.sh"
nl_konfig
nl_ordner

if [ "${1:-}" = "-C" ]; then
  cd "${2:?Ordner fehlt}" 2>/dev/null || nl_fehler "Ordner nicht gefunden: $2"; shift 2
fi
[ $# -ge 1 ] || { sed -n '2,5p' "$0"; exit 2; }
name="$1"; shift
case "$name" in ''|*/*|.*) nl_fehler "Name ohne / und ohne führenden Punkt angeben" ;; esac
if [ $# -eq 0 ]; then
  [ -n "${NL_WAECHTER:-}" ] || nl_fehler "NL_WAECHTER fehlt in der Konfiguration"
  set -- bash -c "$NL_WAECHTER"
elif [ $# -eq 1 ]; then
  set -- bash -c "$1"
fi

dir="$NL_DIR/belege/$name"
mkdir -p "$dir" || nl_fehler "Belegordner nicht anlegbar: $dir"
log="$dir/lauf-$(date +%H%M%S)-$$.log"
erg="$dir/ergebnis.txt"
sperre="$NL_DIR/waechter.lock"
: > "$log"

zeit=()
if command -v timeout >/dev/null 2>&1; then zeit=(timeout "$NL_TIMEOUT")
elif command -v gtimeout >/dev/null 2>&1; then zeit=(gtimeout "$NL_TIMEOUT")
else echo "Hinweis: kein timeout installiert – Lauf ohne Zeitgrenze" >> "$log"; fi

printf 'WARTET auf Sperre seit %s\nLOG=%s\n' "$(date '+%F %T')" "$log" > "$erg"
if command -v flock >/dev/null 2>&1; then
  exec 9>"$sperre"
  flock 9
else
  # Ersatz ohne flock (z. B. macOS): Verzeichnis-Sperre mit Erkennung verwaister Sperren.
  while ! mkdir "$sperre.d" 2>/dev/null; do
    alt="$(cat "$sperre.d/pid" 2>/dev/null || true)"
    if [ -n "$alt" ] && ! kill -0 "$alt" 2>/dev/null; then rm -rf "$sperre.d"; continue; fi
    sleep 5
  done
  echo $$ > "$sperre.d/pid"
  trap 'rm -rf "$sperre.d"' EXIT
fi

printf 'LAEUFT seit %s in %s\nLOG=%s\n' "$(date '+%F %T')" "$PWD" "$log" > "$erg"
# 9>&- : Kindprozesse erben die Sperre nicht (sonst hielte ein verwaister Server sie fest).
nice -n 19 ${zeit[@]+"${zeit[@]}"} "$@" >> "$log" 2>&1 9>&-
rc=$?

if command -v flock >/dev/null 2>&1; then exec 9>&-; else rm -rf "$sperre.d"; trap - EXIT; fi
printf 'EXIT=%s\nENDE=%s\nLOG=%s\nFERTIG\n' "$rc" "$(date '+%F %T')" "$log" > "$erg"
echo "EXIT=$rc in $PWD ($log)"
tail -n 20 "$log"
exit "$rc"
