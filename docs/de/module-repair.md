# Systemdateien reparieren

Prüft und repariert beschädigte Windows-Systemdateien mit DISM und SFC. Schafft keinen Platz, sondern behebt Fehler.

| Eigenschaft | Wert |
|---|---|
| ID | `repair` |
| Datei | `modules\15-SystemRepair.ps1` |
| Werkseinstellung | aus |
| Adminrechte | **ja** |
| Dauer | 10–60 Minuten |
| Rückgängig | nicht nötig – es werden nur Originaldateien wiederhergestellt |
| Analyse | Schnelltest `DISM /CheckHealth` (Sekunden) |

## Was macht das Modul

1. `DISM /Online /Cleanup-Image /RestoreHealth` – repariert den Komponentenspeicher. Ersatzdateien kommen von Windows Update oder einer eigenen Quelle.
2. `sfc /scannow` – prüft alle geschützten Systemdateien und ersetzt defekte aus dem Komponentenspeicher.

Die Reihenfolge ist wichtig: SFC kann nur reparieren, wenn der Komponentenspeicher intakt ist. Deshalb läuft DISM zuerst.

## Wann nutzen

- Bei unerklärlichen Abstürzen, Bluescreens oder Fehlermeldungen von Windows-Komponenten.
- Wenn Windows-Updates wiederholt fehlschlagen.
- Wenn Einstellungen, Startmenü oder Windows-Apps nicht mehr funktionieren.
- **Nicht** als regelmäßige Wartung und nicht in automatischen Läufen – dauert lange und bringt bei einem gesunden System nichts.

## Konfiguration {#configuration}

```jsonc
"repair": {
  "Enabled": false,
  "RunDism": true,
  "RunSfc": true,
  "DismSource": "",
  "DismLimitAccess": false
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `RunDism` | `true` | DISM RestoreHealth ausführen |
| `RunSfc` | `true` | sfc /scannow ausführen |
| `DismSource` | `""` | eigene Reparaturquelle, z. B. `"wim:D:\\sources\\install.wim:1"` von einem Windows-Installationsmedium |
| `DismLimitAccess` | `false` | Windows Update nicht als Quelle nutzen (`/LimitAccess`), nur zusammen mit `DismSource` sinnvoll |

## Ergebnisse verstehen

| Meldung von SFC | Bedeutung |
|---|---|
| „keine Integritätsverletzungen gefunden“ | alles in Ordnung |
| „beschädigte Dateien gefunden und erfolgreich repariert“ | repariert – Neustart empfohlen |
| „beschädigte Dateien gefunden, konnten aber nicht alle repariert werden“ | DISM mit `DismSource` erneut ausführen, Details in `C:\Windows\Logs\CBS\CBS.log` |

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Modul wird übersprungen |
| Keine Internetverbindung | DISM findet keine Ersatzdateien – `DismSource` mit Installationsmedium angeben |
| Fortschritt bleibt lange stehen | normal (z. B. bei 62,3 %) – nicht abbrechen |
| Reparatur erfolgreich | ein Neustart ist oft nötig, damit ersetzte Dateien aktiv werden |
| Ausgabe von DISM/SFC steht nicht im CrapCleaner-Log | eigene Logs: `C:\Windows\Logs\DISM\dism.log`, `C:\Windows\Logs\CBS\CBS.log` |

## Verwandte Artikel

- [WinSxS-Bereinigung](module-winsxs.md) – nutzt denselben Komponentenspeicher
- [Windows-Update-Cache](module-wucache.md) – zusätzlich hilfreich, wenn Updates scheitern
- [Programm-Updates](module-updates.md) – das andere Modul mit langer Laufzeit
- [Fehlerberichte & Dumps](module-errors.md) – Berichte vor dem Löschen ggf. zur Fehlersuche nutzen
