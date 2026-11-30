---
name: nachtlauf
description: Autonomer Nachtlauf mit Agenten (Etappen in git-Kopien, Wächter, Übergabe). Auslöser „Nachtlauf“, „Sparlauf“, „ich gehe schlafen, arbeite weiter“.
---

# Nachtlauf

Tagsüber und nach einer Übergabe („Weiter“, „Lies die Übergabe“) heißt „weiter“ nur weitermachen, kein Nachtlauf. `$S` = Ordner dieses Skills, `$NL` = Nachtordner (gibt `start.sh` aus). Projektregeln stehen in der CLAUDE.md des Projekts, Werte für die Skripte in `<repo>/.claude/nachtlauf.env` (Vorlage `$S/vorlagen/nachtlauf.env`).

## Start
1. Läuft schon einer (`<NL_BASIS>/LAUF-AKTIV`, `ListAgents`, `ps -eo pid,lstart,args | grep '[c]laude'`)? Dann still bleiben: nichts bauen, committen, live schalten. Ausnahme nach `/clear`: Nennt die Sitzungsübergabe diese Sperre als eigenen Lauf (gleicher Fenstername wie in `LAUF-AKTIV`), dann als Dirigent weitermachen.
2. Konfig fehlt → aus dem Repo erschließen (package.json, Makefile, CI) und anlegen; Annahmen in die Sitzungsübergabe.
3. `bash "$S/scripts/start.sh" --fenster <name>` → legt `$NL` an (`bin/`, `belege/`, `vorlagen/`, `proben.md`, `regeln-bauen.md`, `agenten.txt`, Sperre). Ab jetzt nur `$NL/bin/*`.
4. Ausgangsstand: `$NL/bin/lauf.sh -C <repo> ausgang` im Hintergrund. Rot ohne eigene Änderung → nicht bauen; Ursache klären oder nur lesend arbeiten.
5. `git status`: Fremdes nie committen, stashen, zurücksetzen; nie `git add -A`. Fremdes im Live-Arbeitsbaum → nicht live schalten, melden.
6. Schalterstand in Produktion prüfen. `.env` im Git → `kopie.sh` entschärft jede Kopie.
7. Plan oben: „Nachtlauf <datum> – Für den Morgen“ mit Fenstername und Fahrplan (Reihenfolge = Vorrang, Billiges zuerst). Testnummern vorab vergeben. `$NL/regeln-bauen.md` ausfüllen (≤ 15 Zeilen).

## Rollen und Modelle
Hauptsitzung (Sonnet reicht) dirigiert und schreibt keinen Code: verteilt Etappen, fährt Wächter, merged, schaltet live, führt Plan und Übergabe. Liest nur Abschlussmeldungen, Exit-Codes, Diffs < 30 Zeilen; keine Bilder.
Je Etappe ein frischer Agent. `model` bei jedem Start ausdrücklich setzen:

| Modell | Wofür | Agent |
|---|---|---|
| **Opus – Pflicht** | Geld (Preise, Abrechnung, Zahlung), Sicherheit (Auth, Rechte, Geheimnisse, Parser/Regex, fremde Eingaben, Sperr-/Default-deny-Logik), Pfade in `NL_OPUS_PFADE`, Gegenprüfung dieser Bereiche | `bau` + `model: opus`, `pruefer` |
| **Sonnet** | Hauptarbeit: bauen, korrigieren, Oberfläche, Merge, Test-Nacharbeit, Texte, Übersetzung, Bildprüfung, Zuschnitt, übrige Gegenprüfungen | `bau`, `pruefer` + `model: sonnet` |
| **Haiku** | Einfaches: suchen, zählen, Wächter fahren + Exit-Codes melden, umbenennen, formatieren, Listen aus vorhandenen Daten, wenige Zeilen mit eindeutigem Auftrag + Wächter | `helfer` |

Nie Haiku für Geld, Sicherheit, Parser, Übersetzung, Layout mit Bild, Gegenprüfung. Im Zweifel eine Stufe höher. Jeden Opus-Start in `agenten.txt` mit einem Satz begründen. Als Plugin heißen die Agenten `nachtlauf:bau` usw. Recherche: Haiku sammelt, Sonnet wägt; Bot-Schutz nie umgehen („nicht messbar“).

## Zuschnitt und Größe (hart)
- Agent < 250k Token ≈ 80–100 Aufrufe. Deckel im Auftrag: Bauer 60 (mit Browserproben 55), Opus 55, schmaler Prüfer 35. Warten zählt mit.
- Etappe ≤ 2 h, EIN Thema; Geld/Sicherheit genau ein Baustein. Größeres vorher teilen (Server / Seite / Texte; parallele Korrekturen nach Dateien).
- Große Textumstellung: erst lesender Zuschnitt mit Zählung je Bereich, dann je Bereich eine Etappe.
- Vor „A = B“-Vorgaben klären, was jede Zahl bedeutet. Vor dem Löschen: Wer liest die Daten noch?
- Dateien > 300 Zeilen nur stückweise (`grep -n`, `sed -n a,bp`). Ausgaben in Dateien; in den Kontext nur Exit-Code + ≤ 20 Zeilen.
- ≤ 4 Bilder je Agent; DOM-/Text-Test vor Bild. Viele Bilder → eigener Bildprüfer (Sonnet).
- Übersetzen: JSON-Datei + Einfügeskript hinter Ankerschlüssel, Sprachdateien nie ganz lesen; danach nur Textwächter. Nur bei neuen Texten.
- Verbrauch jeder Abschlussmeldung in `agenten.txt`; > 250k → nächste Etappe kleiner. Korrektur per `SendMessage` an den Bauer (Kontext bleibt), ab > 200k an einen frischen.

## Kopien und Parallelität
- Nie im Produktions-/Live-Arbeitsbaum bauen. `$NL/bin/kopie.sh <name> <basis> <zweig> [--eigen]`; Lese-Kopie für Prüfer: ohne Zweig. Ein Zweig = eine Kopie = ein Agent zur Zeit.
- Getrennte Spuren parallel in eigenen Kopien; lesende Agenten (Prüfer, Recherche, Bestandsaufnahme) jederzeit parallel.
- Nächster Bauer liest und plant sofort, ändert erst nach `FERTIG` des Vorgängers (`warte.sh`).
- Gemeinsame Dateien (Sprachdateien, Listen) klein und örtlich anhängen.
- Schwere Läufe (Tests, Browser, Build) NUR über `$NL/bin/lauf.sh -C <kopie>` (Sperre, `nice`, Zeitgrenze, Log; ohne `-C` im aktuellen Ordner). Geteilte Abhängigkeiten nie neu installieren; bei Schemaänderung `--eigen`.
- Skripte, Logs, Fotos nur in `$NL/belege/<etappe>/`, nie im Scratchpad (alle Agenten teilen es). Laufende Skripte nie überschreiben – neue Datei.

## Auftrag (Prompt) – feste Bausteine
1. `$NL`, Regeldatei, Kopie, Zweig, Belegordner `$NL/belege/<etappe>/`.
2. EIN Thema (max. 3) mit Fall und Soll.
3. Feste Nutzerentscheidungen – als konkreten Test mit Grenzfall verlangen, nicht nur als Satz.
4. NICHT anfassen (auch bereits übernommene Dateien).
5. Fall nachstellen, Test rot, dann grün. Verhalten messen statt Quelltextmuster.
6. Prüfpunkte (echte Seiten, Zahlen) und feste Listen-Tests, die neue Routen/Schlüssel berühren.
7. Deckel; Übergabe nach `$NL/vorlagen/Uebergabe.md`; Abschluss ≤ 10 Zeilen.

Agenten-ID sofort in `agenten.txt` (Zeit aus `date`, ID, Etappe, Modell, Grund) – IDs überleben `/clear` nicht.

## Je Etappe
1. Bauer: rot → grün, nur betroffene Wächter, Commit nur eigener Pfade, sofort pushen (`git fetch && git status -sb` vorher, bei Fehler einmal wiederholen).
2. Hauptsitzung fährt `$NL/bin/lauf.sh -C $NL/<kopie> <etappe>` im Hintergrund. Es zählt nur ihr Exit-Code, nie „alles grün“ eines Agenten.
3. Rot → derselbe Bauer korrigiert. Wächter nie lockern.
4. Neues hinter einen Schalter, ab Werk AUS; „aus = byte-gleich“ beweisen (Vergleich aus unverändertem Stand).
5. Merge macht die Hauptsitzung (kein Code): Konflikt → `git merge --abort`, als „Schritt 0“ an den nächsten Bauer. Lockfiles: main-Fassung + neu installieren. Mehrere Zweige → Sammelzweig aus `origin/main`, ein voller Lauf, `merge --ff-only`.
6. Einplanen: voller Lauf → kleine Reparatur-Etappe → voller Lauf → Livegang (Agenten lassen Teile aus).
7. Livegang nur durch die Hauptsitzung: vorher `$S/referenz/livegang.md` lesen (auch bei DB, Schema, Geld). Unsichtbares sofort, Sichtbares erst nach Gegenprüfung.
8. Eine Zeile Zwischenstand in den Plan (Uhrzeit nur aus `date`).

## Gegenprüfung (`pruefer`, nur lesen)
- Nach 2–3 Etappen eine; jede Etappe mit Geld, Sicherheit, Last oder Parser eine eigene (Opus); zum Schluss eine über alles am gemergten Stand mit echtem Probelauf.
- Darf parallel zum nächsten Bauer laufen; ein hoher Fund geht vor dessen Livegang in die Korrektur.
- Korrektur: alle hohen und mittleren Funde, billige niedrige; je Fund roter Test. Nachprüfung per `SendMessage` an denselben Prüfer.
- Diffs < 30 Zeilen prüft die Hauptsitzung selbst – nie bei Regex, Parser, Sicherheit, Geld.

## Grenzen
- Keine Rückfragen nachts: Offenes → „Für den Morgen“. Parken statt raten (lesender Zuschnitt, nichts bauen).
- Dreimal derselbe Fehler oder drei Runden ohne Fortschritt → parken, nächster Punkt.
- Nachts nie: Schemaänderung oder Schreiben in der Produktions-DB ohne Nutzer-Ja, echte fremde Dienste mit erfundenen Daten, Geheimnisse in Berichten.
- Auto-Modus lehnt ab → nicht umformulieren, nicht umgehen; genauer Befehl in die Übergabe.
- Nie `pkill -f` (trifft die eigene Shell), keine fremden Prozesse beenden; suchen mit `pgrep -f '[m]uster'`.

## Störungen
- „waiting on its own background work“ ist Zwischenstand: nicht reagieren, den Agenten nie ersetzen. Vor einem Nachfolger `git log`, `git status`, Zeitstempel in `belege/`; Nachfolger bekommt eine eigene Kopie.
- Gibt ein Agent beim Warten auf die Sperre ab: selbst `warte.sh <ergebnis.txt>` im Hintergrund, danach Commit/Push per `SendMessage`.
- Limit, Absturz, Leitungsabbruch: Agenten per `SendMessage <ID>` fortsetzen. Erst `git status`: Halbfertiges als Patch nach `belege/` sichern, dann erst live schalten.
- Mehr als 3 große Etappen + Opus-Prüfer → Kontolimit einplanen → Sparlauf.
- Rote Probe ohne Bezug zur Änderung → `$NL/proben.md`.

## Sparlauf (Auslöser „Sparlauf“ oder Limit ist der Engpass)
Wie oben, aber: billigster Punkt zuerst, eine Etappe ist ein gültiger Lauf, nichts zum Füllen. Bauer Sonnet ≤ 60 Aufrufe, Regeldatei ≈ 15 Zeilen, keine Bilder. Prüfer nur bei Geld/Sicherheit (Opus), sonst roter Test + Exit-Codes + Diff ≤ 30 Zeilen. Hauptsitzung wartet passiv auf die Abschlussmeldung.

## Abschluss
- Letzte ~60 Min: Schlussprüfung, voller Lauf, Übergabe. Arbeit früher leer → Nacht endet. Nach einer FERTIGEN Etappe aufhören, nie halb live.
- Hoher Fund in einer Live-Etappe offen → deren Commits `git revert` (wenn nichts darauf aufbaut), neu live, ganz oben melden.
- `$NL/Uebergabe_Sitzung.md` ausfüllen; im Plan kurz „Für den Morgen“ mit Verweis und Push-Stand (origin = lokal).
- Neue allgemeine Lehren als Nachtrag nach `$NL/lehren.md`, nichts doppelt.
- `bash "$S/scripts/start.sh" --ende`, Plan-Kopf entfernen, Kopien `git worktree remove`.

## Schlusszeile (im laufenden Nachtlauf)
Nur während eines Nachtlaufs; sonst gilt die Schlusszeile des Skills `uebergabe`. Jede Ausgabe der Hauptsitzung endet mit einer Zeile zu **/clear**. `/clear` ist immer fett und steht allein in einer eigenen Zeile, davor eine Leerzeile.
- **ja** (Übergabe geschrieben, Arbeit gepusht, kein Agent und kein Lauf aktiv, IDs in `agenten.txt`, Kontext groß). Davor der Satz: Im neuen Fenster „Weiter“ eingeben (nur ohne Hook: „Lies die Übergabe in `$NL/Uebergabe_Sitzung.md`“). Keine Prüflisten, keine Erklärungen zum Hook. Danach Leerzeile, dann allein: `**/clear**: ja` (oder `Ich starte **/clear**`).
- **nein** (Agent oder Lauf läuft, Übergabe fehlt, Etappe halb fertig). Allein: `**/clear**: nein` (oder `Mach **/clear** noch nicht`), dann Leerzeile und darunter eine eigene Zeile mit dem Grund.
