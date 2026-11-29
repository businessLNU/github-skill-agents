#!/usr/bin/env bash
# Warten, bis eine Datei ein Muster enthält (Marke FERTIG, Endzeile eines Livegangs …). Im Hintergrund starten.
#   warte.sh <datei> [muster=FERTIG] [minuten=120]
# Exit 0 = gefunden (Treffer und ggf. EXIT-Zeile werden ausgegeben), 1 = Zeit abgelaufen.
set -u
[ $# -ge 1 ] || { sed -n '2,4p' "$0"; exit 2; }
datei="$1"; muster="${2:-FERTIG}"; minuten="${3:-120}"
ende=$(( $(date +%s) + minuten * 60 ))
while :; do
  if [ -f "$datei" ] && grep -qE -- "$muster" "$datei"; then
    grep -E -- '^EXIT=' "$datei" | tail -n 1
    grep -E -- "$muster" "$datei" | tail -n 1
    exit 0
  fi
  if [ "$(date +%s)" -ge "$ende" ]; then echo "Zeit abgelaufen ($minuten min): $datei" >&2; exit 1; fi
  sleep 30
done
