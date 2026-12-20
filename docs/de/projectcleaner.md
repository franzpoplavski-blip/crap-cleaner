# ProjectCleaner

Eigenes Werkzeug neben CrapCleaner: löscht Build-Ausgaben und IDE-Caches (`bin`, `obj`, `.vs`, `.idea` …) in Entwicklungs-Repositories, wenn Visual Studio, Rider oder MSBuild sich an alten Ständen verschlucken.

| Eigenschaft | Wert |
|---|---|
| Start | `Start-ProjectCleaner.bat` (Doppelklick, oder Ordner auf die Datei ziehen) |
| Datei | `ProjectCleaner.ps1` |
| Konfiguration | `config.json`, Block `"ProjectCleaner"` (nicht unter `"Modules"`) |
| Adminrechte | nein |
| Dauer | Sekunden bis wenige Minuten, abhängig von der Anzahl der Ordner |
| Rückgängig | nein, aber alles wird beim nächsten Build bzw. Öffnen der IDE neu erzeugt |
| Analyse | immer zuerst: Liste aller Treffer mit Größe, gelöscht wird erst nach Rückfrage |

## Was macht das Werkzeug

Die angegebenen Ordner werden mit allen Unterordnern durchsucht. Gelöscht werden:

| Was | Standard | Bedingung |
|---|---|---|
| Ordner aus `Folders` | `bin`, `obj`, `.vs`, `.idea` | komplett, samt Inhalt |
| davon `OnlyNextToProjectFile` | `bin`, `obj` | nur, wenn im selben Ordner eine Projektdatei liegt (`*.csproj`, `*.vbproj`, `*.fsproj`, `*.vcxproj`, `*.sqlproj`) |
| Dateien aus `Files` | keine | z. B. `*.suo`, `*.csproj.user` |

Nie angefasst werden:

- Ordner aus `ExcludeFolders` (Standard `.git`, `node_modules`): werden gar nicht durchsucht.
- Ordner und Dateien, die **Dateien unter Git-Versionskontrolle** enthalten (`SkipGitTracked`). Sie erscheinen grau mit „enthält versionierte Dateien (Git) – übersprungen“.
- Junctions und symbolische Links: werden nicht verfolgt, ihr Ziel bleibt unberührt.
- Laufwerkswurzeln, Systemordner und Benutzerprofile als Startordner (gleicher Schutz wie bei [Temporäre Dateien](module-temp.md)).

Ein gefundener Ordner wird nicht weiter durchsucht: ein `obj` innerhalb von `bin` zählt also nicht doppelt.

## Bedienung

**Menü:** Doppelklick auf `Start-ProjectCleaner.bat` zeigt die Repositories aus der config.json:

| Eingabe | Funktion |
|---|---|
| Enter | alle Repositories aus der Liste |
| `1 3` oder `2-4` | nur diese Repositories |
| ein Pfad, z. B. `C:\Source\MeinRepo` | diesen Ordner (auch ohne Eintrag in der config.json; mehrere mit `;` trennen) |
| `c` | Konfiguration im Browser bearbeiten ([Config-Editor](config-editor.md)), danach automatisch neu laden |
| `n` | config.json in Notepad öffnen (wird danach automatisch neu geladen) |
| `q` | Beenden |

Danach erscheint die Trefferliste mit Größe. Erst nach „Diese Einträge jetzt löschen? (j/N)“ wird gelöscht.

**Ordner auf die .bat ziehen:** bereinigt genau diesen Ordner, mit Trefferliste und Rückfrage.

**Parameter:**

```powershell
.\ProjectCleaner.ps1 -Path "C:\Source\MeinRepo" -Analyze      # nur anzeigen
.\ProjectCleaner.ps1 -Path "C:\Source\A;C:\Source\B"          # zwei Ordner, mit Rückfrage
.\ProjectCleaner.ps1 -Yes                                      # alle aus config.json, ohne Rückfrage
```

| Parameter | Bedeutung |
|---|---|
| `-Path` | Ordner, mehrere mit `;` getrennt. Ohne `-Path` (und ohne `-Yes`) startet das Menü |
| `-Analyze` | nur anzeigen, nichts löschen (gilt auch im Menü) |
| `-Yes` | ohne Rückfrage löschen. Ohne `-Path` gelten alle Repositories aus der config.json |

Jeder Lauf schreibt ein Log nach `logs\ProjectCleaner_<Datum>_<Modus>.log`, die Aufbewahrung richtet sich nach `General.LogRetentionDays` (Tage) und `General.MaxLogFiles` (Anzahl, eigene Zählung für ProjectCleaner-Logs).

## Wann nutzen

- Build-Fehler, die nach „Projektmappe bereinigen“ nicht verschwinden: veraltete Dateien in `obj` (z. B. `project.assets.json` nach Paket- oder Framework-Wechsel), doppelte Assembly-Attribute, falsche Referenzen.
- IntelliSense bzw. die Code-Analyse zeigt Fehler, obwohl der Build durchläuft: Cache in `.vs` bzw. `.idea` löschen.
- Nach dem Wechsel zwischen Branches mit unterschiedlichen Zielframeworks oder SDK-Versionen.
- Um Platz zu schaffen: `bin`/`obj` alter Projekte können mehrere GB belegen.

**Nicht** nutzen:

- bei geöffneter Projektmappe: Dateien sind gesperrt, das Ergebnis ist unvollständig (siehe unten).
- bei IntelliJ-/Java-Projekten, in denen `.idea` die eigentliche Projektkonfiguration enthält und **nicht** eingecheckt ist. Dann `.idea` aus `Folders` entfernen.

> Was in `.vs` und `.idea` verloren geht: geöffnete Dateien, Haltepunkte, Fensteranordnung, Startprojekt bzw. Run-Konfigurationen, die nicht als „shared“ gespeichert sind. Der Build selbst ist davon nicht betroffen.

## Konfiguration {#configuration}

```jsonc
"ProjectCleaner": {
  "Repositories": [ "C:\\Source\\MeinRepo", "%USERPROFILE%\\source\\repos" ],
  "Folders": [ "bin", "obj", ".vs", ".idea" ],
  "Files": [],
  "OnlyNextToProjectFile": [ "bin", "obj" ],
  "ProjectFilePatterns": [ "*.csproj", "*.vbproj", "*.fsproj", "*.vcxproj", "*.sqlproj" ],
  "ExcludeFolders": [ ".git", "node_modules" ],
  "SkipGitTracked": true,
  "RemoveFolders": true,
  "WarnIfRunning": [ "devenv", "rider64", "MSBuild" ],
  "ShutdownBuildServers": false
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `Repositories` | leer | Ordner für das Menü und für `-Yes`. Ein einzelnes Repository oder ein Ordner mit vielen. `%VARIABLEN%` erlaubt |
| `Folders` | `bin`, `obj`, `.vs`, `.idea` | Ordnernamen, die gelöscht werden. Platzhalter `*` und `?` erlaubt, z. B. `TestResults`, `_ReSharper.Caches` |
| `Files` | leer | Dateinamen, die gelöscht werden, z. B. `*.suo`, `*.csproj.user`, `*.DotSettings.user` |
| `OnlyNextToProjectFile` | `bin`, `obj` | diese Ordner nur löschen, wenn daneben eine Projektdatei liegt. Leere Liste = immer löschen |
| `ProjectFilePatterns` | `*.csproj`, `*.vbproj`, `*.fsproj`, `*.vcxproj`, `*.sqlproj` | was als Projektdatei zählt |
| `ExcludeFolders` | `.git`, `node_modules` | Ordner, die nicht durchsucht werden |
| `SkipGitTracked` | `true` | Treffer überspringen, die versionierte Dateien enthalten. Braucht `git` im PATH, sonst ohne diese Prüfung |
| `RemoveFolders` | `true` | den geleerten Ordner selbst entfernen. `false` = leerer Ordner bleibt stehen |
| `WarnIfRunning` | `devenv`, `rider64`, `MSBuild` | vor dem Löschen warnen, wenn diese Prozesse laufen |
| `ShutdownBuildServers` | `false` | vor dem Löschen `dotnet build-server shutdown` ausführen (beendet MSBuild-Knoten und VBCSCompiler) |

Namen in `Folders`, `Files` und `ExcludeFolders` sind **nur Namen**, keine Pfade: `bin` trifft jeden Ordner namens `bin`, egal wie tief.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Visual Studio / Rider läuft | Warnung vor dem Löschen. Gesperrte Dateien bleiben stehen („in Benutzung“), der Ordner wird dann nicht entfernt. IDE schließen und erneut starten. |
| „in Benutzung“ trotz geschlossener IDE | MSBuild-Knoten oder der Compiler-Server laufen noch ein paar Minuten weiter. `ShutdownBuildServers: true` setzen oder `dotnet build-server shutdown` ausführen. |
| `bin`/`obj` wird nicht gefunden | Im Ordner liegt keine Projektdatei mit passender Endung (z. B. `*.esproj`, `*.wapproj`, `*.shproj`). Endung in `ProjectFilePatterns` ergänzen. |
| Eintrag grau „enthält versionierte Dateien (Git)“ | Im Ordner liegen eingecheckte Dateien, z. B. gemeinsame `.idea`-Einstellungen oder ein eingechecktes `bin` mit Werkzeugen. Gewollt. |
| Ordner liegt außerhalb eines Git-Repositorys | Keine Git-Prüfung möglich, der Treffer wird normal gelöscht. Vorher die Trefferliste prüfen. |
| Ordner bleibt nach dem Löschen stehen | Er enthält eine Junction bzw. einen Symlink (wird nie verfolgt) oder gesperrte Dateien. |
| `.idea` gelöscht, Projekt in IntelliJ kaputt | `.idea` war die einzige Projektkonfiguration. `.idea` aus `Folders` nehmen und Projekt neu importieren. |
| `packages` in `Folders` | Alte NuGet-`packages.config`-Projekte laden die Pakete beim nächsten Build neu herunter (Internet nötig). |
| Startordner ist ein Systemordner oder ein Benutzerprofil | „Geschützter Ordner, wird nicht durchsucht“. Einen Unterordner angeben, z. B. `%USERPROFILE%\source\repos`. |
| Ohne Adminrechte | kein Unterschied, das Werkzeug braucht keine. Ordner, auf die der Benutzer keinen Zugriff hat, werden übersprungen. |

## Verwandte Artikel

- [Konfiguration](configuration.md): Regeln der config.json (Backslashes, Kommentare)
- [Config-Editor](config-editor.md): die Optionen unten im Browser bearbeiten (`c` im Menü)
- [Temporäre Dateien](module-temp.md): feste Cache-Ordner, z. B. den NuGet-HTTP-Cache, regelmäßig leeren
- [Bedienung](usage.md): CrapCleaner selbst
