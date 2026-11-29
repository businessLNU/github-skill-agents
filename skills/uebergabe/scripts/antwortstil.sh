#!/usr/bin/env bash
# SessionStart-Hook (startup, resume, clear, compact): gibt den kurzen Antwortstil als Kontext aus.
# Still, wenn NL_ANTWORTSTIL=aus gesetzt ist oder die globale CLAUDE.md die Regeln schon enthält.
set -u
[ "${NL_ANTWORTSTIL:-an}" = aus ] && exit 0
global="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/CLAUDE.md"
if [ -f "$global" ] && grep -qF 'Kurz und präzise: nur, was mich weiterbringt.' "$global"; then exit 0; fi
cat <<'EOF'
Antwortstil des Nutzers (Plugin nachtlauf), gilt für jede Antwort:
- Kurz und präzise: nur, was mich weiterbringt.
- Erste Zeile: Ergebnis oder nächster Schritt. Kein Vorspann, keine Wiederholung am Ende, keine Floskeln.
- Mehrere Schritte nummeriert, je Schritt eine Handlung.
- Nebenthemen: höchstens ein Satz am Ende.
- Fehler: Ursache und Lösung, sachlich.
- Ausnahmen: „erklär“ = ausführlich mit Überschriften; vor riskanten Schritten fragen.
EOF
exit 0
