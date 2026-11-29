# Rote Proben ohne Codefehler
Erst die Fehlermeldung lesen, dann im Code suchen.

- **Wackler unter Last:** einzeln unter Sperre 3–5× wiederholen; vor dem Livegang zählt nur der volle Lauf. Zahlen und Zeitgrenzen nie lockern (nur mit Messung erhöhen), Fall protokollieren. Immer dieselbe Stelle → Probenfehler suchen. Schwere Läufe neben einem Messlauf begrenzen.
- **Ports:** Zufallsports treffen vom Browser gesperrte (5060, 6000 …) oder fremd belegte Ports → eine gemeinsame Port-Hilfe, die probeweise bindet.
- **Hintergrundarbeit** (`void …`) abwarten, bevor Zähler oder Mails geprüft werden.
- **Eigener Server in Proben:** mit Prozessgruppe starten (`detached`), im `finally` die Gruppe beenden (`process.kill(-pid)`); nicht über `npx`.
- **Fremde Dienste:** Proxy ohne Weg nach draußen davor (Routen-Abfang sieht Weiterleitungen nicht); eigene Live-Skripte in Probeseiten leer ausliefern.
- **Testdaten:** IPs nur RFC 5737 (`203.0.113.x`), Mails nur an Wegwerf-Domains, Zeiten in UTC.
- **Verbotslisten** mit Pfadanker (`app\.js` trifft auch `shop-app.js`).
- **Produktionsnah:** jeder neue Formular-/Weiterleitungsweg mindestens einmal im Browser mit Produktions-Richtlinie (CSP, Produktionsmodus). Prüfen Browsertests eine Live-Kopie der Assets, neuen Code dorthin zeigen lassen.
- **Feste Listen und Quelltext-Tests** (Routen, Textschlüssel, Muster): jeder neue Name bricht sie → im Auftrag nennen.
- **Entschärfte Kopie:** DB-Tests fallen mit Verbindungsfehler um → Platzhalter-Adresse der Wegwerf-DB setzen.
- **Signatur geändert** → alle Aufrufe gegen die neue Signatur prüfen.
- **Warnungen des Bauskripts sind Fehler;** Paket-/Store-Prüfer nie überspringen.
- **Browser-Hörer** (Popups, Init-Skripte) vor dem Öffnen am Kontext anmelden; Init-Skripte als Text übergeben.
- **Hintergrund:** `run_in_background` eines Skripts, das selbst `nohup … &` startet, meldet sich sofort → `warte.sh` auf die Endzeile.
- **Sicherheitscheck** blockt `bash -c "…; rm …"` → Ablauf als Skriptdatei.
