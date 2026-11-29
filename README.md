# GitHub Skill Agents – Nachtlauf-Skill für Claude Code

Eine Hauptsitzung dirigiert, Agenten bauen und prüfen Etappen in eigenen git-Kopien, Wächter (Tests) belegen jede Etappe per Exit-Code, und morgens liegt eine Übergabe mit den offenen Entscheidungen bereit. Entstanden im Projekt Cookiepass aus über 20 Nachtläufen. Unabhängig von Sprache und Framework: alles Projektspezifische steht in einer Konfigurationsdatei.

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
npx github:businessLNU/github-skill-agents                    # nach ~/.claude
npx github:businessLNU/github-skill-agents --projekt /pfad    # nur ein Projekt
```
Im geklonten Ordner: `npm run installieren` bzw. `npm run installieren:projekt`.

**Ohne Plugin-System:**
```
git clone https://github.com/businessLNU/github-skill-agents && cd github-skill-agents
./install.sh                          # nach ~/.claude, für alle Projekte
./install.sh --projekt /pfad/zum/repo # nur für ein Projekt
```

**Voraussetzungen:** bash, git ≥ 2.17, awk, Claude Code. Empfohlen: `flock` und `timeout` (auf Linux meist vorhanden: util-linux, coreutils; macOS: `brew install flock coreutils`). Fehlen sie, nehmen die Skripte einen Ersatz. Prüfen mit `skills/nachtlauf/scripts/pruefe-umgebung.sh`.

## Übergabe auf Zuruf

Der zweite Skill `uebergabe` reagiert auf „Mach eine Übergabe“, „Mach ein neues Kontextfenster“ oder „das Fenster wird zu groß“: Er fasst kurz zusammen, schreibt `Uebergabe_Sitzung.md` und endet mit einer fetten **/clear**-Zeile (ja oder nein). `/clear` tippst du selbst; im neuen Fenster liest Claude zuerst die Übergabe.

## Einrichten je Projekt

1. `skills/nachtlauf/vorlagen/nachtlauf.env` nach `<repo>/.claude/nachtlauf.env` kopieren und anpassen: Ablageort, Wächter-Befehl, Livegang, geteilte Ordner. Beispiel: [beispiele/cookiepass.env](beispiele/cookiepass.env).
2. Projektregeln (Commit-Stil, tabu-Dateien, Sprachen) gehören in die `CLAUDE.md` des Projekts.

Fehlt die Konfiguration, legt die Hauptsitzung sie aus dem Repo an und nennt ihre Annahmen in der Übergabe.

## Benutzen

Sage „Nachtlauf“, „Sparlauf“ (sparsam bei Kontolimit) oder „ich gehe schlafen, arbeite weiter“.

| Skript | Zweck |
|---|---|
| `start.sh` | Nachtordner anlegen, Sperre gegen Doppelstart (`--ende` entfernt sie) |
| `lauf.sh` | schwere Läufe unter Sperre, mit `nice`, Zeitgrenze und Log; Ergebnis mit Marke `FERTIG` |
| `warte.sh` | auf eine Marke in einer Datei warten |
| `kopie.sh` | git-Kopie je Agent; entschärft eine `.env`, die im Git liegt |
| `pruefe-umgebung.sh` | Werkzeuge, Installation und Konfiguration prüfen |

## Aufbau

```
.claude-plugin/          Plugin und Marktplatz
agents/                  bau (Sonnet), pruefer (Opus), helfer (Haiku)
skills/uebergabe/        Übergabe auf Zuruf (SKILL.md)
skills/nachtlauf/
  SKILL.md               Kernregeln (wird beim Auslösen geladen)
  referenz/              livegang.md, proben.md – nur bei Bedarf gelesen
  vorlagen/              nachtlauf.env, regeln-bauen.md, Uebergabe.md, Uebergabe_Sitzung.md
  scripts/               start, lauf, warte, kopie, pruefe-umgebung
beispiele/               Beispielkonfiguration
install.sh               Installation ohne Plugin-System
```
