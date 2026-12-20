# Temporary files

Empties temp and cache folders from a freely extendable list – the core module of CrapCleaner.

| Property | Value |
|---|---|
| ID | `temp` |
| File | `modules\20-TempFiles.ps1` |
| Factory setting | on |
| Admin rights | partly – without admin only your own profile, not `C:\Windows\Temp` |
| Duration | seconds |
| Undo | no |
| Analysis | shows size and number of files per folder |

## What the module does

It goes through all entries in `temp.Folders` and deletes files in them that are older than `MinAgeHours`. Then empty subfolders are removed. The folder itself always stays so that its permissions are kept.

Preconfigured in `config.default.json`:

| Entry | Path |
|---|---|
| Windows\Temp | `%windir%\Temp` |
| Benutzer-Temp (user temp) | `{USER}\AppData\Local\Temp` (every user profile) |
| Internet-Cache (INet) | `{USER}\AppData\Local\Microsoft\Windows\INetCache` (without minimum age) |

The display names (`Label`) are your own data in config.json and are not translated; change them freely.

## When to use

- **Regularly**, e.g. weekly – the module is harmless thanks to the minimum age.
- When a program does not clean up its cache itself: add the folder to the list.
- **Not** with `MinAgeHours: 0` for `Temp` while installations are running.

## Configuration

| Option | Default | Meaning |
|---|---|---|
| `MinAgeHours` | `24` | delete only files that are older (applies to all folders without their own value). `0` = everything |
| `Folders` | 3 entries | list of folders, see below |

### Adding your own folders

Add a line under `Modules.temp.Folders`:

```jsonc
"Folders": [
  { "Label": "Windows\\Temp", "Path": "%windir%\\Temp" },
  { "Label": "Discord cache", "Path": "{USER}\\AppData\\Roaming\\discord\\Cache", "MinAgeHours": 0 },
  { "Label": "My logs",       "Path": "C:\\Tools\\MyProgram\\Logs", "Pattern": ["*.log", "*.old"], "MinAgeHours": 168 },
]
```

| Field | Required | Meaning |
|---|---|---|
| `Path` | yes | folder path (placeholders see below) |
| `Label` | no | display name, default: the path |
| `Pattern` | no | file pattern as text or list, e.g. `["*.log"]`. Default: all files |
| `MinAgeHours` | no | minimum age for this folder only |
| `Recurse` | no | include subfolders. Default: `true` |
| `Enabled` | no | entry active. Default: `true` |

### Placeholders in paths

| Placeholder | Meaning | Example |
|---|---|---|
| `%VARIABLE%` | Windows environment variable | `%windir%\\Temp`, `%LOCALAPPDATA%\\App\\Cache` |
| `{USER}` | inserted for **every** user profile | `{USER}\\AppData\\Local\\Temp` |
| `*` and `?` | wildcards for folder names | `{USER}\\AppData\\Local\\Packages\\MSTeams_*\\...` |

`%LOCALAPPDATA%` and `%TEMP%` only apply to the logged-on user. For all users use `{USER}\\AppData\\Local\\...`.

In the [config editor](config-editor.md) "Add from template" offers ready-made entries: Windows\Temp, user temp, Internet cache, DirectX and NVIDIA shader cache, Discord, Teams and an example for program logs with `Pattern`. There every folder is a card, backslashes are not doubled.

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | only your own profile. `C:\Windows\Temp` is not read. |
| Files in use | are skipped and counted as "in use/skipped" – normal |
| Protected path entered | skipped with "BLOCKED" (drive roots, `C:\Windows`, Program Files, ProgramData, user profiles with Desktop/Documents/Downloads) |
| Folder does not exist | skipped without a message |
| Single backslash in the path | config.json is invalid and CrapCleaner does not start |
| Program cache emptied while the program is running | locked files stay; the program rebuilds its cache, the first start may be slower |

> Deleted files do **not** go to the recycle bin. Always check your own entries with `a` (analyze) first.

## Related articles

- [Browser cache](module-browser.md) – browser caches with a check whether the browser is running
- [Error reports & dumps](module-errors.md) – more throw-away files from Windows
- [Disk Cleanup](module-diskcleanup.md) – Windows' own cleanup, partly overlapping
- [Extending](extending.md) – when a module of your own makes more sense than a folder entry
- [Configuration](configuration.md)
