# Temporäre Dateien

Leert Temp- und Cache-Ordner aus einer frei erweiterbaren Liste – das Kernmodul von CrapCleaner.

| Eigenschaft | Wert |
|---|---|
| ID | `temp` |
| Datei | `modules\20-TempFiles.ps1` |
| Werkseinstellung | an |
| Adminrechte | teilweise – ohne Admin nur das eigene Profil, `C:\Windows\Temp` nicht |
| Dauer | Sekunden |
| Rückgängig | nein |
| Analyse | zeigt Größe und Anzahl der Dateien pro Ordner |

## Was macht das Modul

Es geht alle Einträge in `temp.Folders` durch und löscht darin Dateien, die älter als `MinAgeHours` sind. Danach werden leere Unterordner entfernt. Der Ordner selbst bleibt immer bestehen, damit seine Berechtigungen erhalten bleiben.

Vorkonfiguriert sind:

| Eintrag | Pfad |
|---|---|
| Windows\Temp | `%windir%\Temp` |
| Benutzer-Temp | `{USER}\AppData\Local\Temp` (jedes Benutzerprofil) |
| Internet-Cache | `{USER}\AppData\Local\Microsoft\Windows\INetCache` (ohne Mindestalter) |

## Wann nutzen

- **Regelmäßig**, z. B. wöchentlich – das Modul ist durch das Mindestalter ungefährlich.
- Wenn ein Programm seinen Cache nicht selbst aufräumt: Ordner in die Liste aufnehmen.
- **Nicht** mit `MinAgeHours: 0` für `Temp`, während Installationen laufen.

## Konfiguration {#configuration}

| Option | Standard | Bedeutung |
|---|---|---|
| `MinAgeHours` | `24` | Nur Dateien löschen, die älter sind (gilt für alle Ordner ohne eigenen Wert). `0` = alles |
| `Folders` | 3 Einträge | Liste der Ordner, siehe unten |

### Eigene Ordner hinzufügen {#adding-your-own-folders}

Unter `Modules.temp.Folders` eine Zeile ergänzen:

```jsonc
"Folders": [
  { "Label": "Windows\\Temp", "Path": "%windir%\\Temp" },
  { "Label": "Discord-Cache", "Path": "{USER}\\AppData\\Roaming\\discord\\Cache", "MinAgeHours": 0 },
  { "Label": "Meine Logs",    "Path": "C:\\Tools\\MeinProgramm\\Logs", "Pattern": ["*.log", "*.old"], "MinAgeHours": 168 },
]
```

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `Path` | ja | Ordnerpfad (Platzhalter siehe unten) |
| `Label` | nein | Anzeigename, Standard: der Pfad |
| `Pattern` | nein | Dateimuster als Text oder Liste, z. B. `["*.log"]`. Standard: alle Dateien |
| `MinAgeHours` | nein | Mindestalter nur für diesen Ordner |
| `Recurse` | nein | Unterordner einbeziehen. Standard: `true` |
| `Enabled` | nein | Eintrag aktiv. Standard: `true` |

### Platzhalter in Pfaden {#placeholders-in-paths}

| Platzhalter | Bedeutung | Beispiel |
|---|---|---|
| `%VARIABLE%` | Windows-Umgebungsvariable | `%windir%\\Temp`, `%LOCALAPPDATA%\\App\\Cache` |
| `{USER}` | wird für **jedes** Benutzerprofil eingesetzt | `{USER}\\AppData\\Local\\Temp` |
| `*` und `?` | Platzhalter für Ordnernamen | `{USER}\\AppData\\Local\\Packages\\MSTeams_*\\...` |

`%LOCALAPPDATA%` und `%TEMP%` gelten nur für den angemeldeten Benutzer. Für alle Benutzer `{USER}\\AppData\\Local\\...` verwenden.

Im [Config-Editor](config-editor.md) bietet „Aus Vorlage hinzufügen“ fertige Einträge an: Windows\Temp, Benutzer-Temp, Internet-Cache, DirectX- und NVIDIA-Shader-Cache, Discord, Teams und ein Beispiel für Programm-Logs mit `Pattern`. Dort ist jeder Ordner eine Karte, Backslashes werden nicht verdoppelt.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Nur das eigene Profil. `C:\Windows\Temp` wird nicht gelesen. |
| Dateien in Benutzung | werden übersprungen und als „in Benutzung/übersprungen“ gezählt – normal |
| Geschützter Pfad eingetragen | wird mit „GESPERRT“ übersprungen (Laufwerkswurzeln, `C:\Windows`, Programme, ProgramData, Benutzerprofile mit Desktop/Dokumente/Downloads) |
| Ordner existiert nicht | wird ohne Meldung übersprungen |
| Einfacher Backslash im Pfad | config.json ist fehlerhaft und CrapCleaner startet nicht |
| Programm-Cache geleert, während das Programm läuft | gesperrte Dateien bleiben; das Programm baut den Cache neu auf, erster Start evtl. langsamer |

> Gelöschte Dateien landen **nicht** im Papierkorb. Eigene Einträge vorher immer mit `a` (Analysieren) prüfen.

## Verwandte Artikel

- [Browser-Cache](module-browser.md) – Browser-Caches mit Prüfung, ob der Browser läuft
- [Fehlerberichte & Dumps](module-errors.md) – weitere Wegwerf-Dateien von Windows
- [Datenträgerbereinigung](module-diskcleanup.md) – Windows' eigene Bereinigung, überschneidet sich teilweise
- [Erweitern](extending.md) – wann ein eigenes Modul statt eines Ordner-Eintrags sinnvoll ist
- [Konfiguration](configuration.md)
