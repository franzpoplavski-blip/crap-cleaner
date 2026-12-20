# Papierkorb

Leert den Papierkorb des aktuellen Benutzers auf allen oder ausgewählten lokalen Laufwerken.

| Eigenschaft | Wert |
|---|---|
| ID | `recyclebin` |
| Datei | `modules\40-RecycleBin.ps1` |
| Werkseinstellung | aus |
| Adminrechte | nein |
| Dauer | Sekunden |
| Rückgängig | **nein** – Dateien sind endgültig gelöscht |
| Analyse | Größe und Anzahl der Dateien pro Laufwerk |

## Was macht das Modul

Es misst den Inhalt des Papierkorbs pro Laufwerk und leert ihn anschließend mit der Windows-Funktion `Clear-RecycleBin`. Ein leerer Papierkorb wird als „leer“ angezeigt und nicht angefasst.

## Wann nutzen

- Wenn du sicher bist, dass nichts mehr aus dem Papierkorb gebraucht wird.
- Ist standardmäßig **aus**, weil der Papierkorb die letzte Rettung für versehentlich gelöschte Dateien ist.
- Bei automatischen Läufen mit `-Yes` gut überlegen.

## Konfiguration {#configuration}

```jsonc
"recyclebin": {
  "Enabled": false,
  "Drives": []          // z. B. ["C", "D"] - leer = alle lokalen Laufwerke
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `Drives` | `[]` | nur diese Laufwerksbuchstaben. Leer = alle lokalen Festplatten |

USB-Sticks und Netzlaufwerke werden nie bereinigt.

## Mögliche Probleme

| Situation | Folge |
|---|---|
| **Admin-Anmeldung mit anderem Konto** | Bestätigst du die UAC-Abfrage mit einem *anderen* Administratorkonto, läuft CrapCleaner als dieses Konto – geleert wird dann dessen Papierkorb, nicht deiner. Mit `-NoElevate` starten oder unter dem eigenen Admin-Konto arbeiten. |
| Papierkorb anderer Benutzer | wird nie geleert, nur der des ausführenden Kontos |
| Fehler beim Leeren | wird mit „Fehler: …“ in der Ergebniszeile angezeigt |

> Die Datenträgerbereinigung hat eine eigene Papierkorb-Kategorie. Sie ist dort absichtlich ausgeschlossen (`Exclude`), damit nur dieses Modul über den Papierkorb entscheidet.

## Verwandte Artikel

- [Datenträgerbereinigung](module-diskcleanup.md) – schließt den Papierkorb über `Exclude` aus
- [Bedienung](usage.md#automatisch-ausfuehren-aufgabenplanung) – Vorsicht bei automatischen Läufen
