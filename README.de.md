# CrapCleaner

Vereinfachter Systemreiniger für Windows 10/11 (Windows PowerShell 5.1, Kommandozeile), auf Deutsch und Englisch.

**[English version](README.md)**

**Ausführliche Dokumentation:** `index.html` (oder `docs\de\index.html`) im Browser öffnen – ein Artikel pro Modul mit
Konfiguration, Einsatzzweck und möglichen Problemen, auf Deutsch und Englisch. Quelle sind die
`docs\<Sprache>\*.md`-Dateien, die HTML-Seiten erzeugt `docs\build.ps1`.

## Start

- Doppelklick auf `Start-CrapCleaner.bat` startet das Menü (Adminrechte per UAC).
- Oder direkt mit Parametern:

```powershell
.\CrapCleaner.ps1                                   # interaktives Menü
.\CrapCleaner.ps1 -List                             # Module anzeigen
.\CrapCleaner.ps1 -Modules temp,browser -Analyze    # nur analysieren, nichts löschen
.\CrapCleaner.ps1 -Modules config -Yes              # Auswahl aus config.json ohne Rückfrage
.\CrapCleaner.ps1 -NoElevate                        # ohne Adminrechte
```

## Module

Temporäre Dateien (frei erweiterbare Ordnerliste), Browser-Caches (Chrome, Edge, Brave, Firefox – keine Cookies oder
Passwörter), Papierkorb, Windows-Update-Cache, Fehlerberichte und Absturz-Dumps, Prefetch, Windows-Datenträgerbereinigung,
WinSxS-Bereinigung, DNS-Cache, Programm-Updates per winget und Reparatur der Systemdateien (DISM + SFC). Jedes Modul lässt
sich vorher analysieren; ohne `-Yes` wird nichts ohne Rückfrage gelöscht.

## ProjectCleaner (optional)

`Start-ProjectCleaner.bat` löscht `bin`, `obj`, `.vs`, `.idea` usw. in Entwicklungs-Repositories (Menü, Ordner per
Drag & Drop oder `-Path`). Einstellungen: `config.json` → `"ProjectCleaner"`. Details: Wiki-Artikel ProjectCleaner.

## Konfiguration (config.json)

- `config.json` gehört zum jeweiligen Gerät und ist nicht im Repository. Fehlt sie, wird sie beim Start aus
  `config.default.json` angelegt.
- **Config-Editor:** `Start-ConfigEditor.bat` oder `c` im Menü von CrapCleaner/ProjectCleaner öffnet die Einstellungen
  im Browser (lokal, ohne Installation, ohne Adminrechte). Prüft die Eingaben, legt Sicherungen in `backup\` an und
  speichert reines JSON ohne Kommentare. Details: Wiki-Artikel Config-Editor.
- **Sprache:** `General.Language` = `"auto"` (Windows-Anzeigesprache, sonst Englisch), `"en"` oder `"de"`.
- `"Enabled"` ist der Haken im Menü. Änderungen im Menü werden automatisch zurückgeschrieben.
- Eigene Temp-Ordner: `Modules.temp.Folders`, mit `%VARIABLEN%`, `{USER}` (alle Profile), `*`-Platzhaltern, `Pattern`,
  `MinAgeHours` und `Recurse`. Systemordner und Benutzerprofile werden aus Sicherheitsgründen nie geleert.

## Aufbau

```
Start-CrapCleaner.bat     Starter (Doppelklick)
CrapCleaner.ps1           Menü, Parameter, Ablauf, Zusammenfassung, Logging
Start-ProjectCleaner.bat  Starter für den ProjectCleaner (Build-Ordner in Repositories)
ProjectCleaner.ps1        eigenständiges Script, nutzt lib\Common.ps1 und config.json
Start-ConfigEditor.bat    Starter für den Config-Editor (config.json im Browser bearbeiten)
ConfigEditor.ps1          lokaler Webserver des Config-Editors, Oberfläche in editor\
lib\Common.ps1            Hilfsfunktionen (Dateien suchen/löschen, Ausgabe, Sprache ...)
lib\ConfigSchema.ps1      Optionen von General/ProjectCleaner und Prüfung beim Speichern
lang\en.psd1, de.psd1     Texte der Werkzeuge auf Englisch und Deutsch
modules\NN-Name.ps1       je ein Reinigungsmodul (Texte in beiden Sprachen), Reihenfolge = Dateiname
config.default.json       Vorlage, aus der eine fehlende config.json angelegt wird
config.json               Einstellungen + gespeicherte Auswahl (nur lokal, nicht im Git)
docs\en, docs\de          Wiki (Markdown-Quelle + erzeugtes HTML)
backup\                   Sicherungen der config.json vor jedem Speichern im Editor
logs\                     Protokolle jedes Laufs (Aufbewahrung: config.json)
```

## Eigenes Modul hinzufügen

Neue Datei `modules\NN-Name.ps1`, die ein Objekt zurückgibt – Beispiel siehe [README.md](README.md#adding-your-own-module)
und Wiki-Artikel Erweitern. Sichtbare Texte werden mit `T @{ en = '...'; de = '...' }` in beiden Sprachen angegeben.
Für reine Ordner-Bereinigungen genügt meist ein neuer Eintrag in `temp.Folders`.

## Voraussetzungen

Windows 10 oder 11 mit Windows PowerShell 5.1 (vorinstalliert). Keine Installation, keine externen Module.
