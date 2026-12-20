# Configuration

All settings and the saved module selection are in `config.json` in the main folder.

## Default file and your own settings

`config.json` belongs to the device and is **not** in the Git repository (`.gitignore`). The repository only contains the template `config.default.json` with the default settings. If `config.json` is missing, CrapCleaner, ProjectCleaner and the config editor create it at startup as a copy of the template and say so.

- Put your own paths, repositories or other personal data only into `config.json`, never into `config.default.json`.
- Add new options with their default value to `config.default.json` as well, so that new devices get them. Existing `config.json` files are not changed; missing options use their default from the code.
- Back to the factory setting: delete (or rename) `config.json` and start again.

## Editing

The easiest way is the [config editor](config-editor.md) in the browser: `c` in the menu or `Start-ConfigEditor.bat`. It validates the input, creates a backup in `backup\` before every save and writes the file as plain JSON **without comments**. The explanation of every option is shown in the editor and in the wiki articles.

Editing by hand still works (`n` in the menu opens Notepad). Then the basic rules below apply.

## Basic rules

- Comments with `//` or `/* ... */` are ignored when reading, but the config editor removes them when saving.
- A comma after the last list entry is allowed.
- Write every backslash in paths twice: `"C:\\Program Files\\Test"` (not needed in the config editor).
- Every module has its own block under `"Modules"`, named after its ID (e.g. `"temp"`).
- If an option is missing, the module uses its built-in default.

## Structure

```json
{
  "General": {
    "Language": "auto",
    "LogRetentionDays": 30,
    "MaxLogFiles": 50,
    "MaxBackups": 20,
    "SaveSelection": true
  },
  "Modules": {
    "temp": {
      "Enabled": true,
      "MinAgeHours": 24,
      "Folders": [ ... ]
    },
    "dns": {
      "Enabled": true
    }
  },
  "ProjectCleaner": { ... }
}
```

`"Enabled"` is the check box in the menu and must be the **first** entry of a module (the config editor always writes it first).

## General options (`General`) {#general-options}

| Option | Default | Meaning |
|---|---|---|
| `Language` | `"auto"` | language of menus, messages and config editor: `"auto"` (Windows display language, otherwise English), `"en"` or `"de"`, see [Language](#language) |
| `LogRetentionDays` | `30` | logs in `logs\` are deleted after this many days. `0` = no age limit |
| `MaxLogFiles` | `50` | ring buffer: keep at most this many logs, counted per tool (CrapCleaner, ProjectCleaner). When exceeded the oldest is deleted. `0` = unlimited |
| `MaxBackups` | `20` | ring buffer for the backups of the [config editor](config-editor.md) in `backup\`. When exceeded the oldest is deleted. `0` = unlimited |
| `SaveSelection` | `true` | write the menu selection to the `"Enabled"` values automatically |

Both log limits apply at the same time: whatever is too old **or** exceeds the count is deleted. Cleanup happens at startup and after every run, so exactly `MaxLogFiles` logs are left after a run.

## Language

CrapCleaner, ProjectCleaner and the config editor are available in English and German. `General.Language` sets the language:

| Value | Effect |
|---|---|
| `"auto"` | Windows display language if supported, otherwise English |
| `"en"` | always English |
| `"de"` | always German |

- The language applies from the next time the configuration is loaded: after `r` in the menu, after the config editor or at the next start. The config editor switches immediately when you save.
- Messages before the configuration is read (e.g. "config.json is invalid") appear in the Windows display language.
- The wiki is also available in both languages (link at the top left). The config editor opens it in the configured language.
- The texts are in `lang\en.psd1` and `lang\de.psd1`, the texts of the modules directly in the module files, see [Extending](extending.md#texts-in-both-languages).
- Display names in your own `config.json` (e.g. `Label` of the temp folders) are not translated.

## The selection (`Enabled`)

`"Enabled"` is the check box of a module in the menu. CrapCleaner writes changes in the menu straight back to the file. **Only** this one value is replaced in the text – your own entries and formatting are kept.

For this to work, `"Enabled"` must come before all nested entries (lists, `Browsers`), ideally as the first entry.

- **Factory setting:** `s` in the menu resets all check boxes to the built-in default of each module.
- **Call without menu:** `-Modules config` uses exactly this saved selection.

> Do not keep config.json open in Notepad while you change check boxes in the menu. If you save in Notepad afterwards, the menu changes are lost. After editing in Notepad press `r` in the menu. The config editor does not have this problem: the menu waits until it ends, and it detects changes made by others before saving.

## Module options

Every module is described in its own article:

| Module | Main options |
|---|---|
| [Program updates](module-updates.md) | `Silent`, `IncludeUnknown`, `ExtraArguments` |
| [Repair system files](module-repair.md) | `RunDism`, `RunSfc`, `DismSource`, `DismLimitAccess` |
| [Temporary files](module-temp.md) | `MinAgeHours`, `Folders` |
| [Browser cache](module-browser.md) | `Browsers`, `SkipIfRunning` |
| [Recycle bin](module-recyclebin.md) | `Drives` |
| [Windows Update cache](module-wucache.md) | `CleanDownloadCache`, `CleanDeliveryOptimization` |
| [Error reports & dumps](module-errors.md) | `MinAgeHours`, individual sources |
| [Prefetch](module-prefetch.md) | `MinAgeHours` |
| [Disk Cleanup](module-diskcleanup.md) | `Profile`, `AutoConfigure`, `Exclude` |
| [WinSxS cleanup](module-winsxs.md) | `ResetBase` |
| [DNS cache](module-dns.md) | – |

## ProjectCleaner

The block `"ProjectCleaner"` sits next to `"General"` and `"Modules"` and belongs to the separate tool `Start-ProjectCleaner.bat`. It has no `"Enabled"`. Options: `Repositories`, `Folders`, `Files`, `OnlyNextToProjectFile`, `ProjectFilePatterns`, `ExcludeFolders`, `SkipGitTracked`, `RemoveFolders`, `WarnIfRunning`, `ShutdownBuildServers`. Description see [ProjectCleaner](projectcleaner.md#configuration).

Older files with the block `"ProjektCleaner"` (former German spelling) are converted to `"ProjectCleaner"` automatically at the next start.

## Errors in config.json

If the file is invalid, CrapCleaner does not start and reports "config.json is invalid". A single backslash is reported with its line number, e.g. `Line 84: "C:\Source\Repos" - write every backslash in paths twice`. For other errors the message only names a character position, which does not match the line in the editor because the comments were removed. Common causes:

- single instead of double backslash in a path (`"C:\Temp"` instead of `"C:\\Temp"`)
- missing comma between two entries
- missing quotes around a name or text
- a bracket `{ }` or `[ ]` not closed

In the running menu the previous configuration stays active after `r` if there is an error.

## Related articles

- [Config editor](config-editor.md) – edit config.json in the browser, backups
- [Usage](usage.md) – menu and parameters
- [Temporary files](module-temp.md) – add your own folders
- [Extending](extending.md) – new modules with their own options
- [ProjectCleaner](projectcleaner.md) – delete build folders in repositories
