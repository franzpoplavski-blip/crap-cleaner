# DNS-Cache

Leert den DNS-Zwischenspeicher von Windows – entspricht `ipconfig /flushdns`.

| Eigenschaft | Wert |
|---|---|
| ID | `dns` |
| Datei | `modules\90-DnsCache.ps1` |
| Werkseinstellung | an |
| Adminrechte | nein (Anzahl der Einträge nur mit Admin sichtbar) |
| Dauer | unter einer Sekunde |
| Rückgängig | nicht nötig – Windows füllt den Cache automatisch neu |
| Analyse | Anzahl der Einträge im Cache |

## Was macht das Modul

Windows merkt sich, zu welcher IP-Adresse ein Name wie `example.com` gehört. Das Modul leert diesen Speicher mit `Clear-DnsClientCache` (Rückfall auf `ipconfig /flushdns`). Platz wird dabei nicht frei.

## Wann nutzen

- Wenn eine Webseite nach einem Umzug oder einer Änderung nicht erreichbar ist.
- Nach Änderungen an der `hosts`-Datei, am Router oder am DNS-Server.
- Völlig harmlos, darum standardmäßig an – der erste Seitenaufruf danach dauert nur Millisekunden länger.

## Konfiguration {#configuration}

Keine Optionen außer `"Enabled"`.

```jsonc
"dns": { "Enabled": true }
```

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Ohne Adminrechte | Analyse zeigt „0 Einträge“, obwohl der Cache gefüllt ist. Das Leeren funktioniert trotzdem. |
| Problem besteht weiter | Ursache liegt nicht im Windows-Cache – auch den [Browser-Cache](module-browser.md) leeren oder Router neu starten |

## Verwandte Artikel

- [Browser-Cache](module-browser.md) – bei Problemen mit Webseiten zusätzlich leeren
- [Bedienung](usage.md)
