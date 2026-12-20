# Konfiguration

Alle Einstellungen und die gespeicherte Modulauswahl stehen in `config.json` im Hauptordner.

## Standarddatei und eigene Einstellungen

`config.json` gehört zum jeweiligen Gerät und ist **nicht** im Git-Repository (`.gitignore`). Im Repository liegt nur die Vorlage `config.default.json` mit den Standardeinstellungen. Fehlt `config.json`, legen CrapCleaner, ProjectCleaner und der Config-Editor sie beim Start als Kopie der Vorlage an und melden das.

- Eigene Pfade, Repositories oder andere persönliche Angaben nur in `config.json` eintragen, nie in `config.default.json`.
- Neue Optionen mit ihrem Standardwert auch in `config.default.json` ergänzen, damit neue Geräte sie bekommen. Bestehende `config.json`-Dateien werden nicht angepasst; fehlende Optionen gelten mit ihrem Standard aus dem Code.
- Zurück auf Werkseinstellung: `config.json` löschen (oder umbenennen) und neu starten.

## Bearbeiten

Am einfachsten mit dem [Config-Editor](config-editor.md) im Browser: `c` im Menü oder `Start-ConfigEditor.bat`. Er prüft die Eingaben, legt vor jedem Speichern eine Sicherung in `backup\` an und schreibt die Datei als reines JSON **ohne Kommentare**. Die Erklärungen zu jeder Option stehen im Editor und in den Wiki-Artikeln.

Von Hand bearbeiten geht weiterhin (`n` im Menü öffnet Notepad). Dann gelten die Grundregeln unten.

## Grundregeln

- Kommentare mit `//` oder `/* ... */` werden beim Lesen ignoriert, der Config-Editor entfernt sie aber beim Speichern.
- Ein Komma nach dem letzten Listeneintrag ist erlaubt.
- In Pfaden jeden Backslash doppelt schreiben: `"C:\\Programme\\Test"` (im Config-Editor nicht nötig).
- Jedes Modul hat einen eigenen Block unter `"Modules"`, benannt nach seiner ID (z. B. `"temp"`).
- Fehlt eine Option, nimmt das Modul seinen eingebauten Standardwert.

## Aufbau

```json
{
  "General": {
    "Language": "auto",
    "LogRetentionDays": 30,
    "MaxLogFiles": 50,
    "MaxBackups": 20,
    "SaveSelection": true
  },
  "Modules": {
    "temp": {
      "Enabled": true,
      "MinAgeHours": 24,
      "Folders": [ ... ]
    },
    "dns": {
      "Enabled": true
    }
  },
  "ProjectCleaner": { ... }
}
```

`"Enabled"` ist der Haken im Menü und muss der **erste** Eintrag eines Moduls sein (der Config-Editor schreibt ihn immer zuerst).

## Allgemeine Optionen (`General`) {#general-options}

| Option | Standard | Bedeutung |
|---|---|---|
| `Language` | `"auto"` | Sprache von Menüs, Meldungen und Config-Editor: `"auto"` (Windows-Anzeigesprache, sonst Englisch), `"en"` oder `"de"`, siehe [Sprache](#sprache) |
| `LogRetentionDays` | `30` | Logs in `logs\` werden nach so vielen Tagen gelöscht. `0` = ohne Altersgrenze |
| `MaxLogFiles` | `50` | Ringspeicher: höchstens so viele Logs behalten, je Werkzeug getrennt (CrapCleaner, ProjectCleaner). Bei Überschreiten wird das älteste gelöscht. `0` = unbegrenzt |
| `MaxBackups` | `20` | Ringspeicher für die Sicherungen des [Config-Editors](config-editor.md) in `backup\`. Bei Überschreiten wird die älteste gelöscht. `0` = unbegrenzt |
| `SaveSelection` | `true` | Menüauswahl automatisch in die `"Enabled"`-Werte schreiben |

Beide Grenzen für Logs gelten gleichzeitig: Gelöscht wird, was zu alt ist **oder** über die Anzahl hinausgeht. Aufgeräumt wird beim Start und nach jedem Lauf, sodass nach einem Lauf genau `MaxLogFiles` Logs übrig bleiben.

## Sprache

CrapCleaner, ProjectCleaner und der Config-Editor gibt es auf Deutsch und Englisch. `General.Language` legt die Sprache fest:

| Wert | Wirkung |
|---|---|
| `"auto"` | Windows-Anzeigesprache, wenn sie unterstützt wird, sonst Englisch |
| `"en"` | immer Englisch |
| `"de"` | immer Deutsch |

- Die Sprache gilt ab dem nächsten Laden der Konfiguration: nach `r` im Menü, nach dem Config-Editor oder beim nächsten Start. Der Config-Editor stellt sich beim Speichern sofort um.
- Meldungen vor dem Lesen der Konfiguration (z. B. „config.json ist fehlerhaft“) erscheinen in der Windows-Anzeigesprache.
- Das Wiki gibt es ebenfalls in beiden Sprachen (Link oben links). Der Config-Editor öffnet es in der eingestellten Sprache.
- Die Texte stehen in `lang\en.psd1` und `lang\de.psd1`, die Texte der Module direkt in den Moduldateien, siehe [Erweitern](extending.md#texte-in-beiden-sprachen).
- Anzeigenamen in der eigenen `config.json` (z. B. `Label` der Temp-Ordner) werden nicht übersetzt.

## Die Auswahl (`Enabled`)

`"Enabled"` ist der Haken eines Moduls im Menü. Änderungen im Menü schreibt CrapCleaner direkt in die Datei zurück. Dabei wird **nur** dieser eine Wert im Text ersetzt – eigene Einträge und Formatierung bleiben erhalten.

Damit das funktioniert, muss `"Enabled"` vor allen verschachtelten Einträgen (Listen, `Browsers`) stehen, am besten als erster Eintrag.

- **Werkseinstellung:** `s` im Menü setzt alle Haken auf den eingebauten Standard des jeweiligen Moduls zurück.
- **Aufruf ohne Menü:** `-Modules config` verwendet genau diese gespeicherte Auswahl.

> Die config.json nicht in Notepad offen lassen, während im Menü Haken geändert werden. Speichert man danach in Notepad, sind die Menü-Änderungen wieder weg. Nach dem Bearbeiten in Notepad im Menü `r` drücken. Der Config-Editor hat dieses Problem nicht: Das Menü wartet, bis er beendet ist, und er erkennt fremde Änderungen vor dem Speichern.

## Optionen der Module

Jedes Modul ist in einem eigenen Artikel beschrieben:

| Modul | Wichtigste Optionen |
|---|---|
| [Programm-Updates](module-updates.md) | `Silent`, `IncludeUnknown`, `ExtraArguments` |
| [Systemdateien reparieren](module-repair.md) | `RunDism`, `RunSfc`, `DismSource`, `DismLimitAccess` |
| [Temporäre Dateien](module-temp.md) | `MinAgeHours`, `Folders` |
| [Browser-Cache](module-browser.md) | `Browsers`, `SkipIfRunning` |
| [Papierkorb](module-recyclebin.md) | `Drives` |
| [Windows-Update-Cache](module-wucache.md) | `CleanDownloadCache`, `CleanDeliveryOptimization` |
| [Fehlerberichte & Dumps](module-errors.md) | `MinAgeHours`, einzelne Quellen |
| [Prefetch](module-prefetch.md) | `MinAgeHours` |
| [Datenträgerbereinigung](module-diskcleanup.md) | `Profile`, `AutoConfigure`, `Exclude` |
| [WinSxS-Bereinigung](module-winsxs.md) | `ResetBase` |
| [DNS-Cache](module-dns.md) | – |

## ProjectCleaner

Der Block `"ProjectCleaner"` steht neben `"General"` und `"Modules"` und gehört zum eigenen Werkzeug `Start-ProjectCleaner.bat`. Er hat kein `"Enabled"`. Optionen: `Repositories`, `Folders`, `Files`, `OnlyNextToProjectFile`, `ProjectFilePatterns`, `ExcludeFolders`, `SkipGitTracked`, `RemoveFolders`, `WarnIfRunning`, `ShutdownBuildServers`. Beschreibung siehe [ProjectCleaner](projectcleaner.md#configuration).

Ältere Dateien mit dem Block `"ProjektCleaner"` (frühere deutsche Schreibweise) werden beim nächsten Start automatisch auf `"ProjectCleaner"` umgestellt.

## Fehler in der config.json

Ist die Datei fehlerhaft, startet CrapCleaner nicht und meldet „config.json ist fehlerhaft“. Ein einfacher Backslash wird mit Zeilennummer gemeldet, z. B. `Zeile 84: "C:\Source\Repos" - in Pfaden jeden Backslash doppelt schreiben`. Bei anderen Fehlern nennt die Meldung nur eine Zeichenposition, die wegen der entfernten Kommentare nicht zur Zeile im Editor passt. Häufige Ursachen:

- einfacher statt doppelter Backslash in einem Pfad (`"C:\Temp"` statt `"C:\\Temp"`)
- fehlendes Komma zwischen zwei Einträgen
- fehlende Anführungszeichen um einen Namen oder Text
- eine Klammer `{ }` oder `[ ]` nicht geschlossen

Im laufenden Menü bleibt nach `r` bei einem Fehler die alte Konfiguration aktiv.

## Verwandte Artikel

- [Config-Editor](config-editor.md) – config.json im Browser bearbeiten, Sicherungen
- [Bedienung](usage.md) – Menü und Parameter
- [Temporäre Dateien](module-temp.md) – eigene Ordner hinzufügen
- [Erweitern](extending.md) – neue Module mit eigenen Optionen
- [ProjectCleaner](projectcleaner.md) – Build-Ordner in Repositories löschen
