# Browser-Cache

Leert die Caches von Chrome, Edge, Brave und Firefox – ohne Cookies, Passwörter, Verläufe oder Lesezeichen.

| Eigenschaft | Wert |
|---|---|
| ID | `browser` |
| Datei | `modules\30-BrowserCache.ps1` |
| Werkseinstellung | an |
| Adminrechte | nein – mit Admin werden alle Benutzerprofile bereinigt |
| Dauer | Sekunden |
| Rückgängig | nein (der Browser lädt die Daten bei Bedarf neu) |
| Analyse | Größe und Dateianzahl pro Browser und Benutzer |

## Was macht das Modul

Für jedes Benutzerprofil und jeden installierten Browser werden die Cache-Ordner geleert:

| Browser | Ordner |
|---|---|
| Chrome, Edge, Brave | pro Browser-Profil: `Cache`, `Code Cache`, `GPUCache`, `DawnGraphiteCache`, `DawnWebGPUCache`; dazu `ShaderCache`, `GrShaderCache`, `GraphiteDawnCache` |
| Firefox | pro Profil in `AppData\Local\Mozilla\Firefox\Profiles`: `cache2`, `startupCache`, `thumbnails`, `jumpListCache` |

Browser-Profile (Default, Profile 1, …) werden automatisch erkannt. Anmeldungen, Cookies, Verlauf, Erweiterungen und gespeicherte Passwörter liegen in anderen Ordnern und werden **nicht** angefasst.

## Wann nutzen

- Wenn der Browser-Cache viel Platz belegt (oft mehrere hundert MB).
- Wenn Webseiten veraltet oder fehlerhaft angezeigt werden.
- Danach laden Webseiten beim ersten Aufruf etwas langsamer.

## Konfiguration {#configuration}

```jsonc
"browser": {
  "Enabled": true,
  "Browsers": { "Chrome": true, "Edge": true, "Brave": true, "Firefox": true },
  "SkipIfRunning": true
}
```

| Option | Standard | Bedeutung |
|---|---|---|
| `Browsers.<Name>` | `true` | einzelne Browser ein- oder ausschalten |
| `SkipIfRunning` | `true` | Browser überspringen, solange er läuft. `false` = trotzdem bereinigen, gesperrte Dateien bleiben |

## Mögliche Probleme

| Situation | Folge |
|---|---|
| Browser läuft | Er wird übersprungen („übersprungen – Browser läuft“). Browser vorher komplett schließen. |
| **Edge läuft fast immer** | Edge bleibt durch „Start-Boost“ und „Hintergrunderweiterungen“ im Hintergrund aktiv. Abschalten unter `edge://settings/system`, oder Edge über den Infobereich beenden. |
| `SkipIfRunning: false` | Halb geleerte Caches sind möglich. Browser reparieren das selbst, im Zweifel aber lieber schließen. |
| Ohne Adminrechte | nur das eigene Benutzerprofil |
| Anderer Browser (Opera, Vivaldi …) | wird nicht erkannt – Cache-Ordner stattdessen in [Temporäre Dateien](module-temp.md#adding-your-own-folders) eintragen |

## Verwandte Artikel

- [Temporäre Dateien](module-temp.md) – Caches weiterer Programme eintragen
- [DNS-Cache](module-dns.md) – zusätzlich hilfreich, wenn Webseiten nicht richtig laden
