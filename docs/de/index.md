# CrapCleaner Wiki

Schneller Überblick über alle Nutzungs- und Konfigurationsmöglichkeiten. Jedes Modul hat einen eigenen Artikel: was es macht, wie man es konfiguriert, wann man es nutzt und wo Probleme entstehen können.

## Einstieg

| Artikel | Worum es geht | Lesen, wenn … |
|---|---|---|
| [Bedienung](usage.md) | Starten, Menü, Parameter, Aufgabenplanung, Logs | du CrapCleaner zum ersten Mal benutzt oder automatisieren willst |
| [Konfiguration](configuration.md) | Aufbau und Regeln der config.json, gespeicherte Auswahl, Sprache | du Einstellungen dauerhaft ändern willst oder die config.json einen Fehler meldet |
| [Config-Editor](config-editor.md) | config.json im Browser bearbeiten (`c` im Menü, `Start-ConfigEditor.bat`), mit Prüfung und Sicherung | du Optionen oder Temp-Ordner ändern willst, ohne JSON von Hand zu schreiben |
| [ProjectCleaner](projectcleaner.md) | eigenes Werkzeug (`Start-ProjectCleaner.bat`): löscht `bin`, `obj`, `.vs`, `.idea` in Repositories | Visual Studio oder Rider nach einem Branch-Wechsel alte Stände bauen oder Build-Ordner viel Platz belegen |

## Module

| Artikel | Was es macht | Lesen, wenn … | Verwandt |
|---|---|---|---|
| [Programm-Updates](module-updates.md) | aktualisiert alle Programme mit winget | du Programme aktualisieren oder einzelne davon ausschließen willst | [Reparatur](module-repair.md) |
| [Systemdateien reparieren](module-repair.md) | DISM + SFC reparieren beschädigte Windows-Dateien | Windows abstürzt, spinnt oder Updates scheitern | [WinSxS](module-winsxs.md), [Update-Cache](module-wucache.md) |
| [Temporäre Dateien](module-temp.md) | leert Temp- und Cache-Ordner aus einer frei erweiterbaren Liste | du **eigene Ordner** für andere Programme hinzufügen willst | [Browser](module-browser.md), [Fehlerberichte](module-errors.md), [Erweitern](extending.md) |
| [Browser-Cache](module-browser.md) | leert die Caches von Chrome, Edge, Brave, Firefox | der Browser übersprungen wird oder Webseiten falsch laden | [Temp](module-temp.md), [DNS](module-dns.md) |
| [Papierkorb](module-recyclebin.md) | leert den Papierkorb, optional nur bestimmte Laufwerke | du den Papierkorb automatisch leeren willst | [Datenträgerbereinigung](module-diskcleanup.md) |
| [Windows-Update-Cache](module-wucache.md) | löscht heruntergeladene Update-Pakete | Windows Update hängt oder der Cache sehr groß ist | [Datenträgerbereinigung](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| [Fehlerberichte & Dumps](module-errors.md) | löscht Fehlerberichte und Absturz-Speicherabbilder | du Abstürze untersuchst (dann **nicht** löschen) | [Reparatur](module-repair.md), [Temp](module-temp.md) |
| [Prefetch](module-prefetch.md) | löscht die Startbeschleunigungs-Dateien von Windows | du überlegst, es einzuschalten – meist besser nicht | [Temp](module-temp.md) |
| [Datenträgerbereinigung](module-diskcleanup.md) | Windows-cleanmgr mit automatisch gesetzten Kategorien | du viel Platz brauchst oder Kategorien ausschließen willst | [WinSxS](module-winsxs.md), [Update-Cache](module-wucache.md), [Papierkorb](module-recyclebin.md) |
| [WinSxS-Bereinigung](module-winsxs.md) | räumt den Komponentenspeicher nach Updates auf | du `ResetBase` aktivieren willst oder DISM Fehler meldet | [Datenträgerbereinigung](module-diskcleanup.md), [Reparatur](module-repair.md) |
| [DNS-Cache](module-dns.md) | leert den DNS-Zwischenspeicher | eine Webseite nach einer Änderung nicht erreichbar ist | [Browser](module-browser.md) |

## Welches Modul wofür?

| Ziel | Module |
|---|---|
| Schnell und gefahrlos Platz schaffen | [Temporäre Dateien](module-temp.md), [Browser-Cache](module-browser.md), [Fehlerberichte](module-errors.md) |
| Viel Platz auf `C:` schaffen | zusätzlich [Datenträgerbereinigung](module-diskcleanup.md), [WinSxS](module-winsxs.md), [Update-Cache](module-wucache.md) |
| Windows macht Probleme | [Systemdateien reparieren](module-repair.md), danach [Update-Cache](module-wucache.md) |
| Webseiten laden falsch | [Browser-Cache](module-browser.md), [DNS-Cache](module-dns.md) |
| Build-Probleme mit Visual Studio / Rider | kein Modul, sondern das eigene Werkzeug [ProjectCleaner](projectcleaner.md) |
| Wöchentlich automatisch | Werkseinstellung, ohne [Reparatur](module-repair.md) und [Updates](module-updates.md) |

## Module mit besonderen Voraussetzungen

| Voraussetzung | Module |
|---|---|
| Nur mit Adminrechten | [Reparatur](module-repair.md), [Update-Cache](module-wucache.md), [Prefetch](module-prefetch.md), [Datenträgerbereinigung](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| Ohne Admin nur eingeschränkt | [Temp](module-temp.md), [Browser](module-browser.md), [Fehlerberichte](module-errors.md) (nur eigenes Profil) |
| Nicht rückgängig zu machen | [Papierkorb](module-recyclebin.md), [WinSxS mit ResetBase](module-winsxs.md), [Datenträgerbereinigung mit „Previous Installations“](module-diskcleanup.md#recommended-exclusions) |
| Lange Laufzeit | [Reparatur](module-repair.md), [Updates](module-updates.md), [Datenträgerbereinigung](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| Programm muss geschlossen sein | [Browser-Cache](module-browser.md), [Updates](module-updates.md) |

## Befehl erstellen

Module anhaken, Optionen wählen und den fertigen Befehl kopieren, z. B. für die Aufgabenplanung.

<!-- GENERATOR -->

## Weiterführend

| Artikel | Worum es geht | Lesen, wenn … |
|---|---|---|
| [Erweitern](extending.md) | eigene Module schreiben, Hilfsfunktionen | ein Ordner-Eintrag in Temp nicht reicht |