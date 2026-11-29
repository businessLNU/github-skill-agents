# Livegang, Datenbank, Geld
Lesen vor jedem Livegang, jeder Schemaänderung, jedem Zugriff auf die Produktions-DB und jeder Geld-Etappe.

## Livegang
- Nur die Hauptsitzung, nur `NL_LIVE`, im Hintergrund, nie zwei gleichzeitig; auf die Endzeile warten (`warte.sh`). Das Live-Skript soll bei unsauberem Arbeitsbaum oder ungepushtem Stand abbrechen.
- Vorher: kein Fremdes im Arbeitsbaum, voller Lauf grün (Exit-Code), Gegenprüfung bei allem, was Besucher sehen.
- Der Deploy liefert alles Committete aus: Wartet eine Etappe auf Prüfung, geht nichts anderes live.
- Abhängigkeiten im Produktionsordner direkt vor dem Livegang aktualisieren, ohne den laufenden Prozess zu stören (z. B. `npm install`, nie `npm ci`).
- Teil-Livegang: eigener Zweig von main, `git checkout <commit> -- <pfade>`, Gleichheit mit `git diff --cached --stat <commit> -- <pfade>` belegen.
- Neue Exporte in eine NEUE Datei (offene Tabs mit altem Cache laden sonst Mischstände).
- Cron-/Taktskripte laufen aus dem Arbeitsbaum und sind mit dem Merge live: nach jeder Änderung sofort Syntaxprüfung, nie halb editiert liegen lassen.
- Vorprüfung bricht an einer Wackel-Probe ab (Produktion unberührt): einzeln unter Sperre wiederholen, neu starten, im Protokoll festhalten. Eine Vorprüfung mit vollem Testlauf dauert lange – Neustart einplanen.
- Danach: betroffene Seite live aufrufen (Browser, Prüfkonto), Foto selbst ansehen, `NL_NACH_LIVE` fahren. Live-Prüfskripte prüfen Texte und Antwortformen, nie (minifizierte) Funktionsnamen.

## Datenbank und Schema
- Nachts keine Migration gegen Produktion. Punkt mit neuer Tabelle: Nebenzweig in eigener Kopie (`kopie.sh … --eigen`), Migration nur in einer Wegwerf-DB, morgens einspielen.
- Eine Spur geht ohne Migration nur live, wenn ihr Code in Produktion ohne sie sicher läuft (Schalter aus, neue Tabellen nur im Modul – per `grep` belegen).
- Reihenfolge mit Migration: Status lesen (genau die erwarteten?) → Migration bei altem Code (additiv) → ff-Merge + Push → generierten DB-Client im Produktionsordner neu erzeugen → Livegang. Stehen fremde, nicht freigegebene Migrationen aus: nichts ausführen, fragen.
- Geteilte Abhängigkeiten enthalten den alten generierten Client: Prüfkopien mit Schemaänderung brauchen eine eigene Installation, sonst scheinbare Typfehler.
- Proben, die Zugangsdaten bilden, vor dem Livegang einzeln im Produktionsordner fahren (andere Rechte als in der Kopie).
- `.env` im Git: jede Kopie entschärfen (`kopie.sh`), Wegwerf-DB-Tests mit Platzhalter-Adresse, Migrations-SQL ohne DB erzeugen (z. B. `prisma migrate diff --script`).
- Schreiben in die Produktions-DB nur mit Nutzer-Ja und Ja-Liste: Prüfer über die Skripte → Probelauf (nennt Ziel, schreibt nichts) → `--ja` → Zeilen vorher/nachher → zweiter Lauf „unverändert“ → Live-Prüfung. Nicht auf der Ja-Liste → parken. Zugangsdaten nur aus der `.env` lesen, nie ausgeben.

## Geld
- Nur lokal gegen Sandbox und Wegwerf-DB. Sandbox-Webhooks können auf den Live-Server zeigen: nur Wegwerf-Mailadressen.
- Immer Opus für Bau und Gegenprüfung, Gegenprüfung vor dem Livegang; je Fund roter Test + Mutation.
- Messung mit echtem Schlüssel lehnt der Auto-Modus ab: Probe vorbereiten, als Ja-Frage in die Übergabe.
