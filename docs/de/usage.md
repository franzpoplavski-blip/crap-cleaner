# Bedienung

Wie man CrapCleaner startet, das Menü benutzt, Parameter übergibt und Läufe automatisiert.

## Starten

- **Doppelklick** auf `Start-CrapCleaner.bat` im Hauptordner öffnet das Menü.
- **PowerShell:** `.\CrapCleaner.ps1` im Hauptordner.

Fehlen Adminrechte, fragt das Script automatisch per UAC danach und öffnet sich in einem neuen Fenster. Lehnst du ab, läuft es eingeschränkt weiter: Module, die Adminrechte brauchen, werden im Menü grau mit **A** markiert und beim Lauf übersprungen.

## Analysieren oder Bereinigen

| Modus | Was passiert | Wann |
|---|---|---|
| Analysieren (`a` / `-Analyze`) | zeigt pro Modul, wie viel Platz frei würde – **löscht nichts** | immer zuerst, vor allem nach Änderungen an der Konfiguration |
| Bereinigen (`b` / ohne `-Analyze`) | führt die Module aus, mit Sicherheitsabfrage | wenn die Analyse plausibel aussieht |

Am Ende steht eine Zusammenfassung mit freigegebenem Platz, Dateianzahl und Dauer pro Modul.

> Einige Module (Datenträgerbereinigung, WinSxS, Übermittlungsoptimierung) können den Platz erst nach dem Lauf messen. Gemessen wird dort die Differenz des freien Speichers auf `C:` – laufen parallel andere Programme, kann der Wert abweichen.

## Menü

| Eingabe | Funktion |
|---|---|
| `1 3 5` oder `2-4` | Module an- oder abhaken |
| `*` / `0` | alle / keine auswählen |
| `s` | Werkseinstellung wiederherstellen |
| `a` | Analysieren |
| `b` | Bereinigen |
| `i 3` | Info und aktuelle Optionen zu Modul 3 |
| `c` | Konfiguration im Browser bearbeiten ([Config-Editor](config-editor.md)), danach automatisch neu laden |
| `n` | config.json in Notepad öffnen |
| `r` | config.json neu laden |
| `q` | Beenden |

Die Auswahl wird sofort in der `config.json` gespeichert und beim nächsten Start wieder geladen. Ein **!** vor einem Modul bedeutet: Hinweis lesen (`i <Nr>`).

## Parameter

```powershell
.\CrapCleaner.ps1 -List                             # Module mit Status anzeigen
.\CrapCleaner.ps1 -Modules temp,browser -Analyze    # nur analysieren
.\CrapCleaner.ps1 -Modules config -Yes              # gespeicherte Auswahl ohne Rückfrage
.\CrapCleaner.ps1 -Modules all -Analyze             # alle Module analysieren
.\CrapCleaner.ps1 -NoElevate                        # ohne Adminrechte
```

| Parameter | Bedeutung |
|---|---|
| `-Modules` | Modul-IDs, kommagetrennt. `config` = Auswahl aus config.json, `all` = alle |
| `-Analyze` | nur analysieren |
| `-Yes` | keine Sicherheitsabfrage |
| `-List` | Module auflisten (Aktiv / Werkseinstellung / Admin) |
| `-NoElevate` | keine UAC-Abfrage, Admin-Module werden übersprungen |

Alle Parameter funktionieren auch mit der .bat: `Start-CrapCleaner.bat -Modules config -Analyze`.

## Automatisch ausführen (Aufgabenplanung)

Beispiel: jeden Sonntag um 10 Uhr mit der gespeicherten Auswahl, mit höchsten Rechten (dann gibt es keine UAC-Abfrage):

```
schtasks /Create /TN "CrapCleaner" /SC WEEKLY /D SUN /ST 10:00 /RL HIGHEST /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Tools\CrapCleaner\CrapCleaner.ps1 -Modules config -Yes"
```

> Den Pfad an den eigenen Speicherort anpassen. Bei automatischen Läufen keine Module mit langer Laufzeit oder Rückfragen wählen ([Systemreparatur](module-repair.md), [Programm-Updates](module-updates.md)). Ein laufender Browser wird beim [Browser-Cache](module-browser.md) übersprungen.

## Sprache

Menüs und Meldungen gibt es auf Deutsch und Englisch. Standard ist die Windows-Anzeigesprache (`"Language": "auto"`), fest einstellen lässt sie sich mit `General.Language` (`"de"` oder `"en"`), siehe [Konfiguration](configuration.md#sprache). Die Menütasten (`a`, `b`, `c` …) sind in beiden Sprachen gleich, Rückfragen akzeptieren `j`/`y` und `n`.

## Protokolle

Jeder Lauf schreibt ein Log nach `logs\CrapCleaner_<Datum>_<Modus>.log`. Alte Logs werden nach `General.LogRetentionDays` Tagen gelöscht, außerdem bleiben höchstens `General.MaxLogFiles` Logs erhalten, das älteste fällt zuerst weg (siehe [Konfiguration](configuration.md#general-options)).

Die Bildschirmausgabe externer Programme (DISM, sfc, winget, cleanmgr) steht **nicht** im Log, nur deren Aufruf und Ergebnis. Ausführliche Protokolle schreiben diese Programme selbst, z. B. `C:\Windows\Logs\DISM\dism.log` und `C:\Windows\Logs\CBS\CBS.log`.

## Mögliche Probleme

| Problem | Ursache / Lösung |
|---|---|
| Fenster schließt sich sofort | Das Menü läuft im neuen Admin-Fenster weiter – das ursprüngliche Fenster schließt sich absichtlich. |
| „Ausführung von Skripts ist deaktiviert“ | Über `Start-CrapCleaner.bat` starten, die setzt `-ExecutionPolicy Bypass`. |
| Module werden „übersprungen – Adminrechte erforderlich“ | UAC abgelehnt oder `-NoElevate` gesetzt. |
| „in Benutzung/übersprungen“ | Dateien werden gerade von einem Programm benutzt. Normal, kein Fehler. |
| „config.json ist fehlerhaft“ | Syntaxfehler in der Datei, siehe [Konfiguration](configuration.md#fehler-in-der-config-json). |

## Verwandte Artikel

- [Konfiguration](configuration.md) – Auswahl und Optionen dauerhaft festlegen
- [Übersicht](index.md) – welches Modul für welchen Zweck
- [ProjectCleaner](projectcleaner.md) – eigenes Werkzeug für `bin`/`obj`/`.vs`/`.idea` in Repositories
