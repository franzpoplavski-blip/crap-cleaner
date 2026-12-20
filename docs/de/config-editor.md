# Config-Editor

Bearbeitet die `config.json` bequem im Browser: alle Module, die Ordnerliste der temporären Dateien und den ProjectCleaner, mit Prüfung und Sicherung vor jedem Speichern.

| | |
|---|---|
| Datei | `ConfigEditor.ps1`, Starter `Start-ConfigEditor.bat` |
| Aufruf aus den Menüs | `c` im Menü von CrapCleaner und ProjectCleaner |
| Adminrechte | nein |
| Installation | keine, läuft mit Windows PowerShell 5.1 und dem Standardbrowser (portabel) |
| Sicherungen | `backup\config_<Datum>_<Uhrzeit>.json`, Anzahl über `General.MaxBackups` (Standard 20, älteste fällt weg) |

## Starten

- **Aus dem Menü:** In CrapCleaner oder ProjectCleaner `c` drücken. Das Menü wartet, bis der Editor beendet ist, und lädt die Konfiguration danach automatisch neu. Danach wie gewohnt analysieren oder bereinigen.
- **Allein:** Doppelklick auf `Start-ConfigEditor.bat`.
- `n` öffnet im Menü weiterhin die `config.json` in Notepad (für Fehler, die der Editor nicht lesen kann).

Im Konsolenfenster steht die Adresse der Seite (`http://127.0.0.1:<Port>/?t=<Schlüssel>`). Öffnet sich der Browser nicht von selbst, diese Adresse von Hand öffnen.

## Bedienung

- **Links** stehen die Bereiche: Allgemein, die Module (grüner Punkt = im Menü angehakt) und der ProjectCleaner.
- **Rechts** stehen die Optionen des gewählten Bereichs, jeweils mit kurzer Erklärung und dem Standardwert. „Im Wiki“ öffnet den passenden Artikel in einem neuen Tab.
- **Listen** (z. B. `Exclude`, `Repositories`): ein Eintrag pro Zeile. Backslashes einfach schreiben (`C:\Ordner`), das Verdoppeln für JSON übernimmt der Editor.
- **Temporäre Dateien:** Jeder Ordner ist eine Karte mit Pfad, Anzeigename, Dateimuster, Mindestalter, „aktiv“ und „Unterordner“. „Aus Vorlage hinzufügen“ bietet fertige Einträge an (Shader-Caches, Discord, Teams, Programm-Logs). Leere Felder bedeuten Standardwert.
- **Speichern** (oder Strg+S) schreibt die Datei. **Verwerfen / neu laden** holt den Stand von der Festplatte.
- **Fertig** beendet den Editor. Auch das Schließen des Tabs oder Enter im Konsolenfenster beendet ihn.
- **Sprache:** Seite und Meldungen erscheinen in der Sprache aus `General.Language`. Wird sie unter „Allgemein“ geändert, stellt sich die Seite nach dem Speichern sofort um. Die Wiki-Links öffnen das Wiki in derselben Sprache.

## Speichern

1. **Prüfung:** Typen und Grenzen (z. B. `Profile` 0–9999), Pflichtfeld Pfad bei Ordnern, Laufwerksbuchstaben beim Papierkorb. Geschützte Ordner (Laufwerkswurzel, `C:\Windows`, Benutzerprofile …) werden abgelehnt, weil sie ohnehin nie geleert bzw. durchsucht werden. Fehler stehen oben und am Feld, der Bereich ist links mit **!** markiert. Gespeichert wird erst, wenn alles stimmt.
2. **Hinweise** (nicht gefundene Ordner) verhindern das Speichern nicht.
3. **Externe Änderung:** Wurde die Datei seit dem Laden anders geändert (z. B. in Notepad), speichert der Editor nicht, sondern bietet „Neu laden“ an.
4. **Sicherung:** Die bisherige Datei wird nach `backup\` kopiert. Sind es mehr als `General.MaxBackups`, wird die älteste gelöscht (Ringspeicher, `0` = alle behalten).
5. Geschrieben wird reines JSON in fester Reihenfolge, `"Enabled"` immer als erster Eintrag eines Moduls. Unbekannte Einträge bleiben erhalten.

> Die config.json enthält danach **keine Kommentare** mehr. Enthält die Datei beim Öffnen noch Kommentare, weist der Editor darauf hin; die kommentierte Fassung liegt nach dem ersten Speichern in `backup\`. Die Erklärungen stehen im Editor und in diesem Wiki.

## Sicherheit

- Der Webserver lauscht nur auf `127.0.0.1`, ist also von anderen Rechnern nicht erreichbar.
- Jede Anfrage braucht den zufälligen Schlüssel aus der Adresse. Andere Webseiten im Browser können die Datei deshalb nicht ändern.
- Der Browser wird über `explorer.exe` geöffnet und läuft damit immer **ohne** Adminrechte, auch wenn der Editor aus dem CrapCleaner-Menü mit Adminrechten gestartet wurde.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | kein Unterschied, der Editor braucht keine |
| config.json ist fehlerhaft (z. B. einfacher Backslash aus Notepad) | Editor zeigt die Fehlermeldung und lässt nichts bearbeiten. Im Menü mit `n` in Notepad korrigieren, siehe [Konfiguration](configuration.md#fehler-in-der-config-json) |
| Browser öffnet sich nicht | Adresse aus dem Konsolenfenster von Hand im Browser öffnen |
| Tab im Hintergrund vergessen | nach 10 Minuten ohne Lebenszeichen der Seite beendet sich der Editor |
| Strg+C im Konsolenfenster | beendet auch das Menü. Besser „Fertig“ oder Enter |
| Ungespeicherte Änderungen beim Schließen | der Browser fragt nach. „Fertig“ fragt ebenfalls |
| Speichern meldet „außerhalb geändert“ | jemand hat die Datei inzwischen geändert. Neu laden, Änderungen wiederholen |
| Alte Fassung zurückholen | Datei aus `backup\` über die `config.json` kopieren |

## Verwandte Artikel

- [Konfiguration](configuration.md) – Aufbau der config.json und alle allgemeinen Regeln
- [Temporäre Dateien](module-temp.md#adding-your-own-folders) – Felder und Platzhalter der Ordnerliste
- [ProjectCleaner](projectcleaner.md#configuration) – Bedeutung der ProjectCleaner-Optionen
- [Erweitern](extending.md) – wie ein neues Modul seine Optionen im Editor anzeigt
- [Bedienung](usage.md) – Menütasten
