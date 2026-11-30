#!/usr/bin/env bash
# Selbsttest der Nachtlauf-Skripte in einem Wegwerf-Repo (nichts außerhalb von mktemp wird berührt).
#   bash test/selbsttest.sh          Exit 0 = alles bestanden
# Prüft: start (Sperre, Doppelstart), kopie (Zweig, Lese-Kopie, Symlink, .env entschärft),
# lauf (-C, Exit-Codes, Zeitgrenze, Sperre, verwaiste Kindprozesse), warte, Schutz ohne start, --ende,
# Hook nach /clear (neues-fenster.sh), Hook Antwortstil (antwortstil.sh).
set -u
S="$(cd "$(dirname "$0")/../skills/nachtlauf" && pwd)"
T="$(mktemp -d "${TMPDIR:-/tmp}/nl-selbsttest.XXXXXX")"
T="$(cd "$T" && pwd -P)"
ok=0; fehl=0; waise=""
pass() { echo "  ok    $1"; ok=$((ok + 1)); }
fail() { echo "  FEHL  $1"; fehl=$((fehl + 1)); }
pruef() { if eval "$2"; then pass "$1"; else fail "$1"; fi; }
aufraeumen() {
  [ -n "$waise" ] && kill "$waise" 2>/dev/null
  git -C "$T/repo" worktree list --porcelain 2>/dev/null | awk '/^worktree /{print substr($0,10)}' | tail -n +2 |
    while IFS= read -r w; do git -C "$T/repo" worktree remove --force "$w" 2>/dev/null; done
  rm -rf "$T"
}
trap aufraeumen EXIT

echo "System: $(uname -sr) · bash $BASH_VERSION · $(git --version)"
for w in flock timeout gtimeout; do
  if command -v "$w" >/dev/null 2>&1; then echo "  $w: ja"; else echo "  $w: nein (Ersatz)"; fi
done

# Wegwerf-Repo mit getrackter .env und geteiltem Ordner
mkdir -p "$T/repo/.claude" "$T/repo/node_modules"
cd "$T/repo" || exit 2
git init -q -b main 2>/dev/null || { git init -q && git checkout -q -b main; }
git config user.email test@example.invalid; git config user.name test
printf 'node_modules/\n' > .gitignore
printf 'APP_NAME=demo\nSECRET_TOKEN=geheim123\n# API_KEY=kommentar\nDATABASE_URL=postgres://x\n' > .env
echo da > datei.txt
git add -f .gitignore .env datei.txt && git commit -qm start
cat > .claude/nachtlauf.env <<EOF
NL_BASIS="$T/basis"
NL_WAECHTER="test -f datei.txt"
NL_TIMEOUT=3
NL_TEILEN="node_modules"
EOF

echo "Schutz ohne start.sh:"
"$S/scripts/lauf.sh" x true >/dev/null 2>&1; rc=$?
pruef "lauf.sh bricht ab (Exit 2)" '[ "$rc" = 2 ]'
pruef "kein Ordner aktuell angelegt" '[ ! -e "$T/basis/aktuell" ]'

echo "start.sh:"
bash "$S/scripts/start.sh" --fenster test >/dev/null 2>&1; rc=$?
NL="$T/basis/aktuell"
pruef "Start (Exit 0)" '[ "$rc" = 0 ]'
pruef "Sperre LAUF-AKTIV" '[ -f "$T/basis/LAUF-AKTIV" ]'
pruef "aktuell ist Verweis" '[ -L "$NL" ]'
pruef "bin, vorlagen, proben.md, regeln-bauen.md, agenten.txt" '[ -x "$NL/bin/lauf.sh" ] && [ -f "$NL/vorlagen/Uebergabe.md" ] && [ -f "$NL/proben.md" ] && [ -f "$NL/regeln-bauen.md" ] && [ -f "$NL/agenten.txt" ]'
bash "$S/scripts/start.sh" >/dev/null 2>&1; rc=$?
pruef "Doppelstart abgewiesen (Exit 3)" '[ "$rc" = 3 ]'

echo "kopie.sh:"
"$NL/bin/kopie.sh" k1 main nl-test >/dev/null 2>&1; rc=$?
K="$NL/k1"
pruef "Kopie mit Zweig (Exit 0)" '[ "$rc" = 0 ] && [ "$(git -C "$K" symbolic-ref --short -q HEAD)" = nl-test ]'
pruef "Zweig ohne Upstream" '! git -C "$K" rev-parse --abbrev-ref "nl-test@{upstream}" >/dev/null 2>&1'
pruef "node_modules als Symlink" '[ -L "$K/node_modules" ]'
pruef ".env: Geheimnisse entschärft" 'grep -qx "SECRET_TOKEN=nachtlauf-entschaerft" "$K/.env" && grep -qx "DATABASE_URL=nachtlauf-entschaerft" "$K/.env"'
pruef ".env: Rest unverändert" 'grep -qx "APP_NAME=demo" "$K/.env" && grep -qx "# API_KEY=kommentar" "$K/.env"'
pruef "Kopie sauber (git status leer)" '[ -z "$(git -C "$K" status --porcelain)" ]'
"$NL/bin/kopie.sh" lese main >/dev/null 2>&1; rc=$?
pruef "Lese-Kopie detached" '[ "$rc" = 0 ] && [ -z "$(git -C "$NL/lese" symbolic-ref --short -q HEAD)" ]'
"$NL/bin/kopie.sh" k1 main x >/dev/null 2>&1; rc=$?
pruef "vorhandene Kopie abgewiesen" '[ "$rc" = 2 ]'

echo "lauf.sh:"
cd "$T" || exit 2
"$NL/bin/lauf.sh" -C "$K" gruen >/dev/null 2>&1; rc=$?
pruef "Wächter mit -C in der Kopie (Exit 0)" '[ "$rc" = 0 ] && grep -qx FERTIG "$NL/belege/gruen/ergebnis.txt"'
"$NL/bin/lauf.sh" ohne-c >/dev/null 2>&1; rc=$?
pruef "ohne -C läuft im aktuellen Ordner (hier rot)" '[ "$rc" != 0 ]'
"$NL/bin/lauf.sh" -C "$T/fehlt" x true >/dev/null 2>&1; rc=$?
pruef "-C mit fehlendem Ordner (Exit 2)" '[ "$rc" = 2 ]'
"$NL/bin/lauf.sh" rot "exit 7" >/dev/null 2>&1; rc=$?
pruef "Exit-Code durchgereicht (7)" '[ "$rc" = 7 ] && grep -qx EXIT=7 "$NL/belege/rot/ergebnis.txt"'
if command -v timeout >/dev/null 2>&1 || command -v gtimeout >/dev/null 2>&1; then
  "$NL/bin/lauf.sh" zeit "sleep 20" >/dev/null 2>&1; rc=$?
  pruef "Zeitgrenze (Exit 124)" '[ "$rc" = 124 ]'
else
  echo "  --    Zeitgrenze übersprungen (kein timeout)"
fi

# Sperre: zwei Läufe gleichzeitig dürfen sich nicht überlappen (Schlafzeit unter NL_TIMEOUT=3)
lauf_par() { "$NL/bin/lauf.sh" "par$1" "mkdir '$T/excl' && sleep 1 && rmdir '$T/excl'" >/dev/null 2>&1; echo $? > "$T/par$1.rc"; }
lauf_par 1 & p1=$!; lauf_par 2 & p2=$!
wait "$p1" "$p2"
pruef "Sperre: parallele Läufe nacheinander" '[ "$(cat "$T/par1.rc")" = 0 ] && [ "$(cat "$T/par2.rc")" = 0 ]'

# Ein Kindprozess, der weiterläuft, darf die Sperre nicht festhalten
"$NL/bin/lauf.sh" waise "sleep 60 >/dev/null 2>&1 & echo \$! > '$T/waise.pid'" >/dev/null 2>&1
waise="$(cat "$T/waise.pid" 2>/dev/null)"
t0=$(date +%s)
"$NL/bin/lauf.sh" danach true >/dev/null 2>&1 &
p=$!
( sleep 15; kill "$p" 2>/dev/null ) & w=$!
wait "$p"; rc=$?
{ kill "$w"; wait "$w"; } 2>/dev/null
pruef "verwaister Kindprozess hält Sperre nicht ($(( $(date +%s) - t0 )) s)" '[ "$rc" = 0 ]'

echo "warte.sh:"
"$NL/bin/warte.sh" "$NL/belege/rot/ergebnis.txt" FERTIG 1 >/dev/null 2>&1; rc=$?
pruef "Marke gefunden (Exit 0)" '[ "$rc" = 0 ]'
"$NL/bin/warte.sh" "$T/gibtsnicht" FERTIG 0 >/dev/null 2>&1; rc=$?
pruef "Zeit abgelaufen (Exit 1)" '[ "$rc" = 1 ]'

echo "Ende:"
cd "$T/repo" || exit 2
bash "$S/scripts/start.sh" --ende >/dev/null 2>&1
pruef "Sperre entfernt" '[ ! -e "$T/basis/LAUF-AKTIV" ]'
bash "$S/scripts/start.sh" >/dev/null 2>&1; rc=$?
pruef "erneuter Start am selben Tag" '[ "$rc" = 0 ] && [ -L "$NL" ]'
bash "$S/scripts/start.sh" --ende >/dev/null 2>&1

echo "Hook nach /clear (neues-fenster.sh):"
H="$S/../uebergabe/scripts/neues-fenster.sh"
R="$(cd "$S/../.." && pwd)"
pruef "hooks.json zeigt auf ausführbares Skript" 'grep -q "skills/uebergabe/scripts/neues-fenster.sh" "$R/hooks/hooks.json" && grep -q "\"clear\"" "$R/hooks/hooks.json" && [ -x "$H" ]'
mkdir -p "$T/hp/.claude" "$T/hb/aktuell"
out="$(CLAUDE_PROJECT_DIR="$T/hp" "$H")"; rc=$?
pruef "ohne Übergabe still (Exit 0)" '[ "$rc" = 0 ] && [ -z "$out" ]'
echo x > "$T/hp/Uebergabe_Sitzung.md"
out="$(CLAUDE_PROJECT_DIR="$T/hp" "$H")"
pruef "frische Übergabe im Projekt gemeldet" 'case "$out" in "Frische Übergabe: $T/hp/Uebergabe_Sitzung.md"*) true ;; *) false ;; esac'
touch -t 202001010000 "$T/hp/Uebergabe_Sitzung.md"
out="$(CLAUDE_PROJECT_DIR="$T/hp" "$H")"
pruef "alte Übergabe still" '[ -z "$out" ]'
printf 'NL_BASIS="$HOME/hb"  # Kommentar\nNL_X="$(touch %s/gesourct)"\n' "$T" > "$T/hp/.claude/nachtlauf.env"
echo x > "$T/hb/aktuell/Uebergabe_Sitzung.md"
out="$(HOME="$T" CLAUDE_PROJECT_DIR="$T/hp" "$H")"
pruef "Nachtlauf-Übergabe über NL_BASIS (\$HOME)" 'case "$out" in "Frische Übergabe: $T/hb/aktuell/Uebergabe_Sitzung.md"*) true ;; *) false ;; esac'
pruef "nachtlauf.env nicht ausgeführt" '[ ! -e "$T/gesourct" ]'

echo "Hook Antwortstil (antwortstil.sh):"
A="$S/../uebergabe/scripts/antwortstil.sh"
pruef "hooks.json: Antwortstil bei startup, resume, clear, compact" 'grep -q "skills/uebergabe/scripts/antwortstil.sh" "$R/hooks/hooks.json" && grep -q "startup|resume|clear|compact" "$R/hooks/hooks.json" && [ -x "$A" ]'
mkdir -p "$T/cfg"
out="$(CLAUDE_CONFIG_DIR="$T/cfg" "$A")"; rc=$?
pruef "gibt 6 Regeln aus (Exit 0)" '[ "$rc" = 0 ] && [ "$(printf "%s\n" "$out" | grep -c "^- ")" = 6 ]'
out="$(NL_ANTWORTSTIL=aus CLAUDE_CONFIG_DIR="$T/cfg" "$A")"
pruef "NL_ANTWORTSTIL=aus → still" '[ -z "$out" ]'
printf '## Antworten\n- Kurz und präzise: nur, was mich weiterbringt.\n' > "$T/cfg/CLAUDE.md"
out="$(CLAUDE_CONFIG_DIR="$T/cfg" "$A")"
pruef "Regeln schon in CLAUDE.md → still" '[ -z "$out" ]'

echo
echo "Ergebnis: $ok bestanden, $fehl fehlgeschlagen"
[ "$fehl" = 0 ]
