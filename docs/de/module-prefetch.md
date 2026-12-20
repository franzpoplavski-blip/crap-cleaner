# Prefetch

Löscht die Prefetch-Dateien von Windows. Nur bei Problemen sinnvoll – im Normalfall eher schädlich.

| Eigenschaft | Wert |
|---|---|
| ID | `prefetch` |
| Datei | `modules\70-Prefetch.ps1` |
| Werkseinstellung | aus |
| Adminrechte | **ja** |
| Dauer | Sekunden |
| Rückgängig | Windows legt die Dateien von selbst wieder an |
| Analyse | Größe und Anzahl der `.pf`-Dateien |

## Was macht das Modul

Es löscht `C:\Windows\Prefetch\*.pf`. In diesen Dateien merkt sich Windows, welche Dateien ein Programm beim Start braucht, um sie beim nächsten Mal vorab zu laden.

## Wann nutzen

- **Normalerweise nicht.** Der Ordner ist klein (meist unter 100 MB), und nach dem Löschen starten Programme vorübergehend langsamer, bis Windows die Dateien neu angelegt hat.
- Sinnvoll höchstens, wenn ein bestimmtes Programm nach einem Update auffällig langsam startet, oder um Einträge längst deinstallierter Programme zu entfernen (dann mit `MinAgeHours`).

## Konfiguration {#configuration}

```jsonc
"prefetch": {
  "Enabled": false,
  "MinAgeHours": 0      // z. B. 720 = nur Programme, die seit 30 Tagen nicht gestartet wurden
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `MinAgeHours` | `0` | nur Dateien löschen, die älter sind. `720` entfernt nur Einträge von Programmen, die 30 Tage nicht gestartet wurden – die schonende Variante |

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Modul wird übersprungen |
| Nach dem Löschen | Windows- und Programmstarts für einige Tage langsamer |
| Dauerhaft automatisch löschen | Windows kann die Startbeschleunigung nie nutzen – nicht in automatische Läufe aufnehmen |

## Verwandte Artikel

- [Temporäre Dateien](module-temp.md) – das sinnvollere Modul zum Platz schaffen