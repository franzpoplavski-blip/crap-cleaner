# Browser cache

Empties the caches of Chrome, Edge, Brave and Firefox – without cookies, passwords, history or bookmarks.

| Property | Value |
|---|---|
| ID | `browser` |
| File | `modules\30-BrowserCache.ps1` |
| Factory setting | on |
| Admin rights | no – with admin all user profiles are cleaned |
| Duration | seconds |
| Undo | no (the browser loads the data again when needed) |
| Analysis | size and number of files per browser and user |

## What the module does

The cache folders are emptied for every user profile and every installed browser:

| Browser | Folders |
|---|---|
| Chrome, Edge, Brave | per browser profile: `Cache`, `Code Cache`, `GPUCache`, `DawnGraphiteCache`, `DawnWebGPUCache`; plus `ShaderCache`, `GrShaderCache`, `GraphiteDawnCache` |
| Firefox | per profile in `AppData\Local\Mozilla\Firefox\Profiles`: `cache2`, `startupCache`, `thumbnails`, `jumpListCache` |

Browser profiles (Default, Profile 1, …) are detected automatically. Sign-ins, cookies, history, extensions and saved passwords are in other folders and are **not** touched.

## When to use

- When the browser cache takes up a lot of space (often several hundred MB).
- When web pages are shown outdated or broken.
- Afterwards web pages load a bit more slowly on the first visit.

## Configuration

```jsonc
"browser": {
  "Enabled": true,
  "Browsers": { "Chrome": true, "Edge": true, "Brave": true, "Firefox": true },
  "SkipIfRunning": true
}
```

| Option | Default | Meaning |
|---|---|---|
| `Browsers.<Name>` | `true` | turn individual browsers on or off |
| `SkipIfRunning` | `true` | skip a browser while it is running. `false` = clean anyway, locked files stay |

## Possible problems

| Situation | Effect |
|---|---|
| Browser is running | it is skipped ("skipped - browser is running"). Close the browser completely first. |
| **Edge is almost always running** | Edge stays active in the background because of "Startup boost" and "Background extensions". Turn them off at `edge://settings/system`, or quit Edge from the notification area. |
| `SkipIfRunning: false` | half-emptied caches are possible. Browsers repair this themselves, but if in doubt close them. |
| Without admin rights | only your own user profile |
| Other browser (Opera, Vivaldi …) | not detected – add its cache folders to [Temporary files](module-temp.md#adding-your-own-folders) instead |

## Related articles

- [Temporary files](module-temp.md) – add caches of other programs
- [DNS cache](module-dns.md) – also helpful when web pages do not load correctly
