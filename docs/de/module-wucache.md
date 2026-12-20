# Windows-Update-Cache

Löscht bereits heruntergeladene Update-Pakete und den Cache der Übermittlungsoptimierung.

| Eigenschaft | Wert |
|---|---|
| ID | `wucache` |
| Datei | `modules\50-WindowsUpdateCache.ps1` |
| Werkseinstellung | aus |
| Adminrechte | **ja** |
| Dauer | Sekunden bis wenige Minuten |
| Rückgängig | nein – fehlende Pakete lädt Windows Update bei Bedarf neu |
| Analyse | Größe des Download-Caches; Übermittlungsoptimierung erst beim Bereinigen messbar |

## Was macht das Modul

1. **Download-Cache** (`C:\Windows\SoftwareDistribution\Download`): Stoppt kurz die Dienste Windows Update (`wuauserv`) und BITS, leert den Ordner und startet die Dienste wieder – aber nur die, die vorher liefen.
2. **Übermittlungsoptimierung**: Löscht über `Delete-DeliveryOptimizationCache` Update-Daten, die Windows mit anderen PCs teilt. Der Platz wird über den freien Speicher auf `C:` gemessen.

## Wann nutzen

- Wenn Windows Update hängt oder Updates immer wieder fehlschlagen – ein frischer Download hilft oft.
- Nach großen Funktionsupdates, wenn der Cache mehrere GB belegt.
- **Nicht** während Windows Updates installiert oder ein Neustart für Updates aussteht.

## Konfiguration {#configuration}

```jsonc
"wucache": {
  "Enabled": false,
  "CleanDownloadCache": true,
  "CleanDeliveryOptimization": true
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `CleanDownloadCache` | `true` | `SoftwareDistribution\Download` leeren |
| `CleanDeliveryOptimization` | `true` | Cache der Übermittlungsoptimierung leeren |

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Modul wird übersprungen |
| Windows installiert gerade Updates | Download-Cache wird automatisch übersprungen („TrustedInstaller läuft“) |
| Dienst lässt sich nicht stoppen | Download-Cache wird übersprungen, Meldung in der Ergebniszeile |
| Anstehende Updates | müssen neu heruntergeladen werden |
| Platzmessung Übermittlungsoptimierung | ungenau, wenn parallel andere Programme schreiben oder löschen |

## Verwandte Artikel

- [Datenträgerbereinigung](module-diskcleanup.md) – „Windows Update-Bereinigung“ entfernt alte installierte Updates
- [WinSxS-Bereinigung](module-winsxs.md) – räumt den Komponentenspeicher nach Updates auf
- [Systemdateien reparieren](module-repair.md) – wenn Updates wegen beschädigter Systemdateien scheitern
