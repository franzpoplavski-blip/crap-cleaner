# Datenträgerbereinigung

Startet die Windows-Datenträgerbereinigung (`cleanmgr`) mit automatisch gesetzten Kategorien – meist das Modul mit dem größten Platzgewinn.

| Eigenschaft | Wert |
|---|---|
| ID | `diskcleanup` |
| Datei | `modules\80-DiskCleanup.ps1` |
| Werkseinstellung | an |
| Adminrechte | **ja** |
| Dauer | einige Minuten (mit Windows Update-Bereinigung auch länger) |
| Rückgängig | nein |
| Analyse | listet die aktiven Kategorien; Größe erst nach dem Lauf messbar |

## Was macht das Modul

Die Datenträgerbereinigung kennt viele Kategorien (Windows Update-Bereinigung, Miniaturansichten, Lieferoptimierung, alte Windows-Installationen …). Welche davon `cleanmgr /sagerun:N` bereinigt, steht in der Registry.

Mit `AutoConfigure: true` setzt CrapCleaner diese Kategorien selbst: **alle** außer denen in `Exclude`. Danach läuft `cleanmgr /sagerun:42`. Ein Fortschrittsfenster von Windows erscheint. Der Platzgewinn wird über den freien Speicher auf `C:` gemessen.

Alle Kategorien auf deinem System anzeigen:

```powershell
Get-ChildItem HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches | Select-Object PSChildName
```

## Wann nutzen

- Bei Platzmangel auf `C:` – im Test wurden so über 10 GB frei.
- Nach großen Windows-Updates.
- Für automatische Läufe geeignet, dauert aber einige Minuten.

## Konfiguration {#configuration}

```jsonc
"diskcleanup": {
  "Enabled": true,
  "Profile": 42,
  "AutoConfigure": true,
  "Exclude": [
    "DownloadsFolder",
    "Windows ESD installation files",
    "Recycle Bin"
  ]
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `Profile` | `42` | Profilnummer für `/sagerun:N` (0–9999) |
| `AutoConfigure` | `true` | `true` = Kategorien setzt CrapCleaner. `false` = es gilt deine eigene Auswahl aus `cleanmgr /sageset:42` |
| `Exclude` | 3 Einträge | Kategorien, die nie angehakt werden |

### Empfohlene Ausschlüsse {#recommended-exclusions}

| Kategorie | Warum ausschließen |
|---|---|
| `DownloadsFolder` | würde deinen **Downloads-Ordner leeren** – standardmäßig ausgeschlossen |
| `Windows ESD installation files` | wird für „Diesen PC zurücksetzen“ gebraucht – standardmäßig ausgeschlossen |
| `Recycle Bin` | dafür gibt es das Modul [Papierkorb](module-recyclebin.md) – standardmäßig ausgeschlossen |
| `Previous Installations` | löscht `C:\Windows.old` – danach ist **kein Zurück** zur vorherigen Windows-Version mehr möglich. Bei Bedarf ergänzen. |

### Eigene Auswahl statt Automatik

```
cleanmgr /sageset:42
```

Kategorien im Fenster anhaken und in der config.json `"AutoConfigure": false` setzen.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Modul wird übersprungen |
| Dauert sehr lange | „Windows Update-Bereinigung“ kann 10+ Minuten brauchen – nicht abbrechen |
| `Previous Installations` nicht ausgeschlossen | Rückkehr zur vorherigen Windows-Version nach einem Funktionsupdate unmöglich |
| Platzgewinn ungenau | gemessen wird die Änderung des freien Speichers, parallele Schreibvorgänge verfälschen das |
| cleanmgr gilt als veraltet | Microsoft empfiehlt „Speicheroptimierung“; cleanmgr ist in Windows 11 aber weiterhin enthalten und funktioniert |

## Verwandte Artikel

- [WinSxS-Bereinigung](module-winsxs.md) – überschneidet sich mit „Windows Update-Bereinigung“, läuft danach oft in Sekunden
- [Windows-Update-Cache](module-wucache.md) – Download-Cache von Windows Update
- [Papierkorb](module-recyclebin.md) – über `Exclude` hier ausgeschlossen
- [Temporäre Dateien](module-temp.md) – überschneidet sich bei Temp-Ordnern
