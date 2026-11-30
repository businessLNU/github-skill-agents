# GitHub Skill Agents – Nachtlauf-Skill für Claude Code

Eine Hauptsitzung dirigiert, Agenten bauen und prüfen Etappen in eigenen git-Kopien, Wächter (Tests) belegen jede Etappe per Exit-Code, und morgens liegt eine Übergabe mit den offenen Entscheidungen bereit. Unabhängig von Sprache und Framework: alles Projektspezifische steht in einer Konfigurationsdatei.

## Modelle

| Modell | Wofür | Agent |
|---|---|---|
| **Opus** (Pflicht) | Geld und Sicherheit, Gegenprüfung dieser Bereiche | `bau` mit `model: opus`, `pruefer` |
| **Sonnet** | Hauptarbeit: bauen, korrigieren, Texte, Merge | `bau` |
| **Haiku** | Einfaches: suchen, zählen, Wächter fahren | `helfer` |

## Installation

**Download:** [github-skill-agents-main.zip](https://github.com/businessLNU/github-skill-agents/archive/refs/heads/main.zip)

**Als Plugin (empfohlen).** In Claude Code:
```
/plugin marketplace add businessLNU/github-skill-agents
/plugin install nachtlauf@github-skill-agents
```
Auf einem Server ohne Oberfläche dasselbe per CLI:
```
claude plugin marketplace add businessLNU/github-skill-agents
claude plugin install nachtlauf@github-skill-agents
```

**Per npm/npx (eine Zeile, braucht Node ≥ 16):**
```
npx github:businessLNU/github-skill-agents
```
Das installiert nach `~/.claude` (für alle Projekte). Nur für ein Projekt, aus dem Projektordner heraus:
```
npx github:businessLNU/github-skill-agents --projekt .
```
(`.` = aktueller Ordner. Platzhalter wie `/pfad` durch einen echten Ordner ersetzen; Kommentare mit `#` nicht mitkopieren, zsh reicht sie sonst als Argumente durch.)
Im geklonten Ordner: `npm run installieren` bzw. `npm run installieren:projekt`.

*Fehler `EALLOWGIT … Fetching packages of type "git" have been disabled`:* Dein npm hat `allow-git=none` (neue npm-Sicherheitseinstellung, evtl. per Firmen-`.npmrc`). Dann entweder als Plugin installieren (oben), `git clone` + `./install.sh` (unten) oder `npx --allow-git=all github:businessLNU/github-skill-agents` (nur wenn keine Richtlinie es sperrt).

**Ohne Plugin-System:**
```
git clone https://github.com/businessLNU/github-skill-agents && cd github-skill-agents
./install.sh
```
Das installiert nach `~/.claude` (für alle Projekte). Nur für ein Projekt: `./install.sh --projekt PFAD` (PFAD = echter Ordner, z. B. `~/mein-projekt`).

**Voraussetzungen:** bash, git ≥ 2.17, awk, Claude Code. Empfohlen: `flock` und `timeout` (auf Linux meist vorhanden: util-linux, coreutils; macOS: `brew install flock coreutils`). Fehlen sie, nehmen die Skripte einen Ersatz. Prüfen mit `skills/nachtlauf/scripts/pruefe-umgebung.sh`; Selbsttest der Skripte in einem Wegwerf-Repo: `bash test/selbsttest.sh` (oder `npm test`).

## Übergabe auf Zuruf

Der zweite Skill `uebergabe` reagiert auf „Mach eine Übergabe“, „Mach ein neues Kontextfenster“ oder „das Fenster wird zu groß“: Er fasst kurz zusammen, schreibt `Uebergabe_Sitzung.md` und endet mit einer fetten **/clear**-Zeile (ja oder nein). `/clear` tippst du selbst (Claude kann es nicht auslösen); danach im neuen Fenster „Weiter“ schreiben (ohne Hook: „Lies die Übergabe“).

**Hook nach `/clear`:** Als Plugin installiert, meldet ein SessionStart-Hook dem neuen Fenster eine frische `Uebergabe_Sitzung.md` (jünger als 24 h, im Projektordner oder in `<NL_BASIS>/aktuell/`). Dann reicht nach `/clear` „Weiter“. Ganz ohne Eingabe geht es nicht: Ein Hook fügt nur Kontext hinzu, Claude antwortet erst auf die nächste Nachricht. Der Hook kostet keine Token, ohne frische Übergabe bleibt er still, und er liest `nachtlauf.env` nur (führt sie nicht aus). Bei Installation per `install.sh`/npx trägst du die Hooks selbst in `~/.claude/settings.json` ein; `install.sh` zeigt die Einträge an.

## Kurzer Antwortstil

Als Plugin installiert, gibt ein zweiter SessionStart-Hook (Start, Resume, `/clear`, Compact) sechs Regeln als Kontext aus: kurz und präzise, Ergebnis zuerst, Schritte nummeriert, keine Floskeln, Fehler sachlich, bei „erklär“ ausführlich. Das sind rund 100 Token je Sitzung. Abschalten mit `NL_ANTWORTSTIL=aus`. Stehen die Regeln schon in `~/.claude/CLAUDE.md`, bleibt der Hook still. Text: [antwortstil.sh](skills/uebergabe/scripts/antwortstil.sh).

## Einrichten je Projekt

1. `skills/nachtlauf/vorlagen/nachtlauf.env` nach `<repo>/.claude/nachtlauf.env` kopieren und anpassen: Ablageort, Wächter-Befehl, Livegang, geteilte Ordner. Beispiel: [beispiele/node-prisma.env](beispiele/node-prisma.env).
2. Projektregeln (Commit-Stil, tabu-Dateien, Sprachen) gehören in die `CLAUDE.md` des Projekts.

Fehlt die Konfiguration, legt die Hauptsitzung sie aus dem Repo an und nennt ihre Annahmen in der Übergabe.

## Benutzen

Sage „Nachtlauf“, „Sparlauf“ (sparsam bei Kontolimit) oder „ich gehe schlafen, arbeite weiter“.

| Skript | Zweck |
|---|---|
| `start.sh` | Nachtordner anlegen, Sperre gegen Doppelstart (`--ende` entfernt sie) |
| `lauf.sh` | schwere Läufe unter Sperre, mit `nice`, Zeitgrenze und Log; `-C <kopie>` wählt den Ordner; Ergebnis mit Marke `FERTIG` |
| `warte.sh` | auf eine Marke in einer Datei warten |
| `kopie.sh` | git-Kopie je Agent; entschärft eine `.env`, die im Git liegt |
| `pruefe-umgebung.sh` | Werkzeuge, Installation und Konfiguration prüfen |

## Aufbau

```
.claude-plugin/          Plugin und Marktplatz
hooks/hooks.json         SessionStart: neues-fenster.sh (nach /clear), antwortstil.sh (immer)
agents/                  bau (Sonnet), pruefer (Opus), helfer (Haiku)
skills/uebergabe/        Übergabe auf Zuruf (SKILL.md), scripts/neues-fenster.sh, scripts/antwortstil.sh
skills/nachtlauf/
  SKILL.md               Kernregeln (wird beim Auslösen geladen)
  referenz/              livegang.md, proben.md – nur bei Bedarf gelesen
  vorlagen/              nachtlauf.env, regeln-bauen.md, Uebergabe.md, Uebergabe_Sitzung.md
  scripts/               start, lauf, warte, kopie, pruefe-umgebung
beispiele/               Beispielkonfiguration
test/selbsttest.sh       Selbsttest der Skripte (Wegwerf-Repo)
install.sh               Installation ohne Plugin-System
```
