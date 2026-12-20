# Fehlerberichte & Dumps

Löscht Windows-Fehlerberichte (WER) und Speicherabbilder nach Abstürzen – oft eine überraschend große Platzreserve.

| Eigenschaft | Wert |
|---|---|
| ID | `errors` |
| Datei | `modules\60-ErrorReports.ps1` |
| Werkseinstellung | an |
| Adminrechte | teilweise – Systemberichte und Dumps nur mit Admin |
| Dauer | Sekunden |
| Rückgängig | nein |
| Analyse | Größe pro Quelle |

## Was macht das Modul

| Quelle | Pfad | Option | Admin |
|---|---|---|---|
| System-Fehlerberichte | `C:\ProgramData\Microsoft\Windows\WER\ReportArchive`, `ReportQueue`, `Temp` | `SystemReports` | ja |
| Minidumps (Bluescreens) | `C:\Windows\Minidump` | `Minidumps` | ja |
| Vollständiges Speicherabbild | `C:\Windows\MEMORY.DMP` (oft mehrere GB) | `MemoryDump` | ja |
| Kernel-Berichte | `C:\Windows\LiveKernelReports\*.dmp` | `LiveKernelReports` | ja |
| Absturzberichte der Benutzer | `AppData\Local\CrashDumps`, `AppData\Local\Microsoft\Windows\WER` | `UserReports` | nein |

## Wann nutzen

- Regelmäßig, wenn das System stabil läuft – die Berichte werden dann nicht mehr gebraucht.
- **Nicht**, wenn du gerade Abstürze oder Bluescreens untersuchst oder ein Techniker die Dumps braucht. Dann `Minidumps` und `MemoryDump` auf `false` setzen oder `MinAgeHours` erhöhen.

## Konfiguration {#configuration}

```jsonc
"errors": {
  "Enabled": true,
  "MinAgeHours": 0,
  "SystemReports": true,
  "Minidumps": true,
  "MemoryDump": true,
  "LiveKernelReports": true,
  "UserReports": true
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `MinAgeHours` | `0` | nur Dateien älter als X Stunden. Beispiel: `168` behält die Berichte der letzten Woche |
| `SystemReports` … `UserReports` | `true` | einzelne Quellen ein- oder ausschalten (siehe Tabelle oben) |

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | nur die Berichte des eigenen Benutzers |
| Dumps gelöscht | Ursache eines Bluescreens ist danach nicht mehr analysierbar (z. B. mit WinDbg oder BlueScreenView) |
| Bericht wird gerade übertragen | Datei ist gesperrt und wird übersprungen |

## Verwandte Artikel

- [Systemdateien reparieren](module-repair.md) – wenn die Berichte auf beschädigte Systemdateien hindeuten
- [Temporäre Dateien](module-temp.md) – weitere Wegwerf-Dateien
