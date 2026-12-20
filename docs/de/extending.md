# Erweitern

Wie man eigene Ordner oder komplett neue Module zu CrapCleaner hinzufügt.

## Erst prüfen: reicht ein Ordner-Eintrag?

Soll nur der Inhalt eines Ordners gelöscht werden (Cache, Logs, Temp eines Programms), reicht ein neuer Eintrag in `temp.Folders`, siehe [Temporäre Dateien](module-temp.md#adding-your-own-folders). Dafür muss kein Code geschrieben werden.

Ein eigenes Modul lohnt sich, wenn:

- ein Programm oder Dienst gestartet werden muss (wie bei DISM oder winget),
- vorher etwas geprüft werden muss (z. B. ob ein Programm läuft),
- das Modul einen eigenen Haken im Menü bekommen soll.

## Neues Modul anlegen

1. Datei `modules\NN-Name.ps1` anlegen. Die Nummer `NN` bestimmt die Reihenfolge im Menü.
2. Die Datei gibt genau ein Objekt zurück:

```powershell
[pscustomobject]@{
    Id            = 'mymodule'
    Name          = T @{ en = 'My module'; de = 'Mein Modul' }
    Description   = T @{ en = 'What it does'; de = 'Was es tut' }
    RequiresAdmin = $false
    Default       = $false
    Warning       = $null
    Options       = @(
        @{ Name = 'MinAgeHours'; Type = 'int'; Default = 0; Min = 0
           Label = (T @{ en = 'Only files older than X hours (0 = all)'; de = 'Nur Dateien älter als X Stunden (0 = alle)' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)   # 'Analyze' oder 'Clean', $Opt = Modules.mymodule
        $age = [int](Get-Option $Opt 'MinAgeHours' 0)
        Invoke-FolderCleanup -Path 'C:\Tools\MyProgram\Logs' -Label (T @{ en = 'My logs'; de = 'Meine Logs' }) -Pattern '*.log' -OlderThanHours $age -Mode $Mode
    }
}
```

3. `Options` beschreibt jede Option für den [Config-Editor](config-editor.md), siehe unten. `Default` muss zum Standardwert bei `Get-Option` in der Action passen.
4. Die config.json muss nicht angepasst werden: Der Config-Editor zeigt das neue Modul sofort an und legt den Block `"mymodule"` beim Speichern selbst an (`"Enabled"` zuerst). Von Hand geht auch: `"mymodule": { "Enabled": false, "MinAgeHours": 24 }`. Soll das Modul auf neuen Geräten gleich mit eigenen Werten starten, den Block auch in `config.default.json` eintragen.
5. Datei als **UTF-8 mit BOM** speichern, sonst zeigt Windows PowerShell 5.1 Umlaute falsch an.
6. Mit `.\CrapCleaner.ps1 -Modules mymodule -Analyze -NoElevate` testen, am besten einmal mit `"Language": "en"` und einmal mit `"de"`.

## Texte in beiden Sprachen

Alle Texte, die der Benutzer sieht (Name, Beschreibung, Warnung, `Label`, `Danger`, Hinweise in den Ergebniszeilen), werden mit `T` geschrieben:

| Schreibweise | Wofür |
|---|---|
| `T @{ en = 'Text'; de = 'Text' }` | Texte eines Moduls oder einer Option, direkt in der Moduldatei. Fehlt die Sprache, gilt `en` |
| `T @{ en = '{0} entries'; de = '{0} Einträge' } $count` | mit Platzhaltern `{0}`, `{1}` … |
| `T 'menu.prompt'` | Texte der Werkzeuge selbst, aus `lang\en.psd1` und `lang\de.psd1` |

- In einer Hashtable (z. B. in `Options`) den Aufruf in Klammern setzen: `Label = (T @{ ... })`.
- Dateinamen, Pfade, Befehle und Optionsnamen bleiben unübersetzt.
- `lang\en.psd1` ist die vollständige Referenz. Ein neuer Schlüssel gehört in beide Dateien; fehlt er in `de.psd1`, erscheint der englische Text.
- Eine weitere Sprache: `lang\<code>.psd1` anlegen und den Code in `$CCLanguages` (`lib\Common.ps1`) sowie in den `Choices` von `Language` (`lib\ConfigSchema.ps1`) ergänzen. Fehlende Modultexte fallen auf Englisch zurück.

## Optionen für den Config-Editor (`Options`) {#options-for-the-config-editor}

Jede Option ist eine Hashtable. Ohne Optionen: `Options = @()`.

| Feld | Pflicht | Bedeutung |
|---|---|---|
| `Name` | ja | Name in config.json |
| `Type` | ja | `bool`, `int`, `string`, `choice` (Auswahlliste), `list` (Liste von Texten), `map` (feste Schlüssel mit Ja/Nein), `folders` (Ordnerliste wie bei temp) |
| `Default` | ja | Standardwert, gleich wie bei `Get-Option` |
| `Label` | ja | kurze Erklärung, die der Editor anzeigt |
| `Min`, `Max` | nein | Grenzen für `int`, werden beim Speichern geprüft |
| `Choices` | bei `choice` | erlaubte Werte: `@( @{ Value = 'a'; Label = 'Erste' }, ... )` |
| `Keys` | bei `map` | die festen Schlüssel, z. B. `@('Chrome', 'Edge')` |
| `ItemPattern`, `ItemHint` | nein | Regex für jeden Listeneintrag und die Erklärung dazu |
| `Help` | nein | Wiki-Seite mit Anker, z. B. `'module-temp.html#adding-your-own-folders'`. Standard: `module-<Id>.html#configuration` |
| `Danger` | nein | Warnung, die bei `bool` = an erscheint |
| `Templates` | nein | Vorlagen für `folders` („Aus Vorlage hinzufügen“) |

Das Schema für `General` und `ProjectCleaner` steht in `lib\ConfigSchema.ps1`.

## Regeln für Module

| Regel | Warum |
|---|---|
| Im Modus `Analyze` nichts verändern | Analyse muss gefahrlos sein |
| Nur `New-CleanupResult`-Objekte zurückgeben, Meldungen mit `Write-Host` | sonst landet Text in der Zusammenfassung |
| Programme mit `Invoke-External` starten | Ausgabe erscheint im Fenster statt in den Ergebnissen |
| Löschen nur mit `Invoke-FolderCleanup` | folgt keinen Verknüpfungen, löscht nur Inhalt, überspringt gesperrte Dateien |
| Optionen mit `Get-Option $Opt 'Name' Standard` lesen | fehlende Optionen fallen auf den Standard zurück |
| `RequiresAdmin = $true`, wenn ohne Admin nichts geht | Modul wird dann ohne Adminrechte sauber übersprungen |
| Sichtbare Texte mit `T @{ en = ...; de = ... }` | das Modul erscheint in beiden Sprachen |

> Nie `Remove-Item -Recurse` verwenden. In Windows PowerShell 5.1 löscht das bei Verknüpfungen (Junctions) auch den Inhalt des Ziels.

## Hilfsfunktionen (lib\Common.ps1)

| Funktion | Zweck |
|---|---|
| `Invoke-FolderCleanup` | Ordnerinhalt analysieren/löschen, mit `-Pattern`, `-OlderThanHours`, `-NoRecurse` |
| `New-CleanupResult` | Ergebniszeile (Label, Bytes, Dateien, Fehler, Hinweis) |
| `Merge-CleanupResults` | mehrere Ergebnisse zu einer Zeile zusammenfassen |
| `Invoke-External` | Programm im selben Fenster starten, gibt den ExitCode zurück |
| `Invoke-WithSpaceDelta` | Befehl ausführen und gewonnenen Platz auf `C:` messen |
| `Get-UserProfilePaths` | alle Benutzerprofile (ohne Admin: nur das eigene) |
| `Expand-CleanPath` | Pfade mit `%VAR%`, `{USER}`, `*` auflösen |
| `Test-ProtectedPath` | prüft, ob ein Pfad zu den geschützten Systemordnern gehört |
| `Get-Option` | Option mit Standardwert lesen |
| `T` | Text in der eingestellten Sprache |

## Dokumentation ergänzen

Für ein neues Modul je einen Artikel `docs\en\module-<id>.md` und `docs\de\module-<id>.md` anlegen und in beiden `index.md` eintragen. Die Überschrift `## Konfiguration {#configuration}` braucht den festen Anker, weil der Config-Editor darauf verlinkt. Danach `docs\build.ps1` ausführen – das neue Modul erscheint automatisch in der Navigation und im Befehlsgenerator, fehlende Artikel und Anker meldet der Build als Warnung.

## Verwandte Artikel

- [Temporäre Dateien](module-temp.md) – Ordner ohne eigenes Modul bereinigen
- [Konfiguration](configuration.md) – Aufbau der config.json, Sprache
- [Config-Editor](config-editor.md) – zeigt die `Options` eines Moduls an
