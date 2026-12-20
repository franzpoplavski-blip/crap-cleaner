# WinSxS-Bereinigung

Räumt den Windows-Komponentenspeicher (`C:\Windows\WinSxS`) auf und entfernt durch Updates ersetzte Komponenten.

| Eigenschaft | Wert |
|---|---|
| ID | `winsxs` |
| Datei | `modules\85-ComponentStore.ps1` |
| Werkseinstellung | an |
| Adminrechte | **ja** |
| Dauer | Sekunden bis 30 Minuten |
| Rückgängig | ohne `ResetBase` unkritisch; mit `ResetBase` **nicht** |
| Analyse | echte Analyse mit `DISM /AnalyzeComponentStore` (zeigt, ob sich eine Bereinigung lohnt) |

## Was macht das Modul

- **Analyse:** `DISM /Online /Cleanup-Image /AnalyzeComponentStore` zeigt die Größe des Komponentenspeichers und ob eine Bereinigung empfohlen wird.
- **Bereinigen:** `DISM /Online /Cleanup-Image /StartComponentCleanup` entfernt ersetzte Komponenten, die älter als etwa 30 Tage sind. Mit `ResetBase` zusätzlich alle ersetzten Versionen.

Der Platzgewinn wird über den freien Speicher auf `C:` gemessen.

> Der Explorer zeigt WinSxS viel größer an, als es ist – viele Dateien sind nur Verweise auf Dateien in `C:\Windows`. Aussagekräftig ist nur die DISM-Analyse.

## Wann nutzen

- Nach mehreren Monaten mit Windows-Updates.
- Wenn die Analyse „Bereinigung des Komponentenspeichers empfohlen: Ja“ meldet.
- Läuft die [Datenträgerbereinigung](module-diskcleanup.md) vorher, ist oft schon alles erledigt – das Modul ist dann in Sekunden fertig und meldet 0 B.

## Konfiguration {#configuration}

```jsonc
"winsxs": {
  "Enabled": true,
  "ResetBase": false
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `ResetBase` | `false` | zusätzlich `/ResetBase`: mehr Platz, aber installierte Updates lassen sich **nicht mehr deinstallieren** |

Ist `ResetBase` aktiv, wird das Modul im Menü mit **!** markiert und vor dem Bereinigen gewarnt.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Modul wird übersprungen |
| `ResetBase: true` | Ein fehlerhaftes Update kann nicht mehr entfernt werden. Nur bei stabilem System nutzen. |
| Neustart für Updates ausstehend | DISM bricht ggf. mit Fehler ab – erst neu starten |
| DISM meldet Fehler (ExitCode ungleich 0) | Details in `C:\Windows\Logs\DISM\dism.log`. Bei Beschädigung zuerst [Systemdateien reparieren](module-repair.md). |
| Lange Laufzeit, Fortschritt bleibt stehen | normal, DISM bleibt oft lange bei einem Prozentwert – nicht abbrechen |

## Verwandte Artikel

- [Datenträgerbereinigung](module-diskcleanup.md) – „Windows Update-Bereinigung“ macht Ähnliches
- [Systemdateien reparieren](module-repair.md) – repariert den Komponentenspeicher, falls er beschädigt ist
- [Windows-Update-Cache](module-wucache.md) – heruntergeladene Update-Pakete
