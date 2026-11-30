---
name: uebergabe
description: Übergabe ans nächste Kontextfenster auf Zuruf. Auslöser „Mach eine Übergabe“, „Mach ein neues Kontextfenster“, „das Fenster wird zu groß“; im neuen Fenster „Lies die Übergabe“ (auch sinngemäß).
---

# Übergabe

Gemeint ist immer der ganze Ablauf: zusammenfassen → Übergabe schreiben → im neuen Fenster weitermachen. Der Nutzer muss nichts zu `/clear` dazusagen. Claude kann `/clear` nicht selbst ausführen; der Nutzer tippt es. Nach `/clear` weiß Claude nichts mehr – darum nennt die Schlusszeile den Satz für das neue Fenster. Mit dem Hook (`hooks/hooks.json`, SessionStart nach `/clear`) meldet das neue Fenster eine frische Übergabe selbst; dann reicht nach `/clear` ein beliebiges Wort, z. B. „weiter“.

## Ablauf
1. **Zustand lesen, nicht raten:** `git status -sb`, `git log --oneline -3`, laufende Agenten (`ListAgents`), laufende Läufe (im Nachtlauf `<NL>/belege/*/ergebnis.txt`).
2. **Dem Nutzer in höchstens 6 Zeilen:** erledigt, offen, was zuerst kommt.
3. **`Uebergabe_Sitzung.md` schreiben** (Projektordner; im Nachtlauf `<NL>/`). Existiert sie, erst lesen, dann überschreiben. Gliederung, jede Zeile knapp:
   - **Zuerst:** was läuft (Agent-ID, Ergebnisdatei), Push-Stand, Ungesichertes.
   - **Fertig:** mit Beleg (Befehl → Exit-Code).
   - **Offen / nächster Schritt.**
   - **Entscheidungen des Nutzers** (nicht wieder aufmachen).
   - **Nicht getestet / Annahmen.**
   - **Dateien und Befehle**, die das neue Fenster braucht.
   Nur Beobachtetes; Vermutungen als „Vermutung:“. Keine Schlüssel, Passwörter, privaten Adressen.
4. **Wegen der Übergabe nichts committen, pushen oder live schalten.** Ungesichertes steht unter „Zuerst“.
5. **Schlusszeile** (immer; `/clear` fett, allein in einer Zeile, davor eine Leerzeile). Der Nutzer erfährt nur, was er tut:
   - **ja**, wenn nichts mehr läuft: Satz „Im neuen Fenster „Weiter“ eingeben.“ (nur wenn der Hook fehlt, z. B. Installation per `npx`: „Lies die Übergabe“), Leerzeile, `**/clear**: ja`.
   - **nein**, wenn ein Agent oder Lauf läuft oder etwas halb fertig ist: `**/clear**: nein`, Leerzeile, darunter eine Zeile mit dem Grund.
   - **Verboten in der Ausgabe an den Nutzer:** Nachtlauf erwähnen (auch „kein Nachtlauf“), Prüflisten oder Testschritte („danach prüfen: …“), Erklärungen zum Hook. „Kein Nachtlauf“ steht nur in der Hook-Meldung und im Abschnitt „Neues Fenster“.

## Neues Fenster
Auf „Weiter“, „Lies die Übergabe“ oder die Hook-Meldung „Frische Übergabe: …“: Das ist die Übergabe, **kein Nachtlauf** – den Skill `nachtlauf` nicht starten, es sei denn, die Übergabe nennt ausdrücklich einen laufenden Nachtlauf. Zuerst `Uebergabe_Sitzung.md` lesen (Projektordner, sonst `<NL_BASIS>/aktuell/`), `git status -sb` prüfen, dann beim Punkt „Zuerst“ weitermachen. Entscheidungen des Nutzers nicht neu verhandeln.
