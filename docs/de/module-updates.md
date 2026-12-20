# Programm-Updates

Aktualisiert alle installierten Programme mit dem Windows-Paketmanager `winget`.

| Eigenschaft | Wert |
|---|---|
| ID | `updates` |
| Datei | `modules\10-AppUpdates.ps1` |
| Werkseinstellung | aus |
| Adminrechte | nein – einzelne Installer fragen ggf. selbst per UAC |
| Dauer | Minuten, je nach Anzahl der Updates |
| Rückgängig | nein (ältere Versionen müssen von Hand installiert werden) |
| Analyse | Liste aller verfügbaren Updates (`winget upgrade`) |

## Was macht das Modul

- **Analyse:** `winget upgrade` zeigt alle Programme, für die ein Update bereitsteht.
- **Bereinigen:** `winget upgrade --all` installiert alle diese Updates. Lizenzbedingungen werden automatisch akzeptiert.

Das Modul läuft als erstes, damit die Installer anschließend von den Bereinigungsmodulen mit aufgeräumt werden.

## Wann nutzen

- Gelegentlich, um alle Programme auf einmal aktuell zu halten.
- Vorher **immer analysieren**, um zu sehen, was aktualisiert wird.
- Nicht in automatischen Läufen, wenn Programme dabei offen sein könnten.

## Konfiguration {#configuration}

```jsonc
"updates": {
  "Enabled": false,
  "Silent": false,
  "IncludeUnknown": false,
  "ExtraArguments": ""
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `Silent` | `false` | Installer ohne Fenster ausführen (`--silent`) |
| `IncludeUnknown` | `false` | auch Programme aktualisieren, deren Version winget nicht kennt (`--include-unknown`) |
| `ExtraArguments` | `""` | weitere Parameter, z. B. `"--scope machine"` |

### Programme vom Update ausschließen

Das geht nicht über die config.json, sondern direkt in winget:

```powershell
winget pin add --id Mozilla.Firefox     # ausschließen
winget pin list                         # alle Ausnahmen anzeigen
winget pin remove --id Mozilla.Firefox  # Ausnahme entfernen
```

## Mögliche Probleme

| Situation | Folge |
|---|---|
| „winget nicht gefunden“ | „App-Installer“ aus dem Microsoft Store installieren |
| Programm ist geöffnet | Update schlägt fehl oder der Installer bittet, das Programm zu schließen |
| Installer fragen nach | ohne `Silent` erscheinen Installationsfenster, die bestätigt werden wollen |
| Update ändert Verhalten | jedes Programm wird aktualisiert – wichtige Programme mit `winget pin` schützen |
| Erste Ausführung | winget fragt ggf. nach Quell-Vereinbarungen – werden automatisch akzeptiert |

## Verwandte Artikel

- [Systemdateien reparieren](module-repair.md) – das andere Modul mit langer Laufzeit
- [Bedienung](usage.md#automatisch-ausfuehren-aufgabenplanung) – warum dieses Modul nicht in automatische Läufe gehört
