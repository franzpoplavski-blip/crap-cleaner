# CrapCleaner

Simple system cleaner for Windows 10/11 (Windows PowerShell 5.1, command line), in English and German.

**[Deutsche Version](README.de.md)**

**Full documentation:** open `index.html` (or `docs\en\index.html`) in the browser – one article per module with
configuration, purpose and possible problems, in English and German. The source are the `docs\<language>\*.md` files,
`docs\build.ps1` generates the HTML pages.

## Start

- Double-click `Start-CrapCleaner.bat` to open the menu (admin rights via UAC).
- Or directly with parameters:

```powershell
.\CrapCleaner.ps1                                   # interactive menu
.\CrapCleaner.ps1 -List                             # show modules
.\CrapCleaner.ps1 -Modules temp,browser -Analyze    # analyze only, delete nothing
.\CrapCleaner.ps1 -Modules config -Yes              # selection from config.json without confirmation
.\CrapCleaner.ps1 -NoElevate                        # without admin rights
```

## Modules

Temporary files (freely extendable folder list), browser caches (Chrome, Edge, Brave, Firefox – no cookies or
passwords), recycle bin, Windows Update cache, error reports and crash dumps, Prefetch, Windows Disk Cleanup, WinSxS
cleanup, DNS cache, program updates via winget and system file repair (DISM + SFC). Every module can be analyzed
first; nothing is deleted without confirmation unless `-Yes` is given.

## ProjectCleaner (optional)

`Start-ProjectCleaner.bat` deletes `bin`, `obj`, `.vs`, `.idea` etc. in development repositories (menu, drag & drop a
folder, or `-Path`). Settings: `config.json` → `"ProjectCleaner"`. Details: wiki article ProjectCleaner.

## Configuration (config.json)

- `config.json` belongs to the device and is not in the repository. If it is missing, it is created from
  `config.default.json` at startup.
- **Config editor:** `Start-ConfigEditor.bat` or `c` in the menu of CrapCleaner/ProjectCleaner opens the settings in the
  browser (local, no installation, no admin rights). It validates the input, keeps backups in `backup\` and saves plain
  JSON without comments. Details: wiki article Config editor.
- **Language:** `General.Language` = `"auto"` (Windows display language, otherwise English), `"en"` or `"de"`.
- `"Enabled"` is the check box in the menu. Changes in the menu are written back automatically.
- Your own temp folders: `Modules.temp.Folders`, with `%VARIABLES%`, `{USER}` (all profiles), `*` wildcards, `Pattern`,
  `MinAgeHours` and `Recurse`. System folders and user profiles are never emptied for safety reasons.

## Structure

```
Start-CrapCleaner.bat     starter (double-click)
CrapCleaner.ps1           menu, parameters, run, summary, logging
Start-ProjectCleaner.bat  starter for ProjectCleaner (build folders in repositories)
ProjectCleaner.ps1        stand-alone script, uses lib\Common.ps1 and config.json
Start-ConfigEditor.bat    starter for the config editor (edit config.json in the browser)
ConfigEditor.ps1          local web server of the config editor, page in editor\
lib\Common.ps1            helper functions (find/delete files, output, language ...)
lib\ConfigSchema.ps1      options of General/ProjectCleaner and validation when saving
lang\en.psd1, de.psd1     texts of the tools in English and German
modules\NN-Name.ps1       one cleanup module each (texts in both languages), order = file name
config.default.json       template from which a missing config.json is created
config.json               settings + saved selection (local only, not in Git)
docs\en, docs\de          wiki (Markdown source + generated HTML)
backup\                   backups of config.json before every save in the editor
logs\                     logs of every run (retention: config.json)
```

## Adding your own module

New file `modules\NN-Name.ps1` that returns one object:

```powershell
[pscustomobject]@{
    Id            = 'mymodule'
    Name          = T @{ en = 'My module'; de = 'Mein Modul' }
    Description   = T @{ en = 'What it does'; de = 'Was es tut' }
    RequiresAdmin = $false
    Default       = $false
    Warning       = $null
    Options       = @(
        @{ Name = 'MinAgeHours'; Type = 'int'; Default = 0; Min = 0
           Label = (T @{ en = 'Only files older than X hours (0 = all)'; de = 'Nur Dateien älter als X Stunden (0 = alle)' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)   # 'Analyze' or 'Clean', $Opt = Modules.mymodule from config.json
        $age = [int](Get-Option $Opt 'MinAgeHours' 0)
        Invoke-FolderCleanup -Path 'C:\Tools\MyProgram\Logs' -Label 'My logs' -Pattern '*.log' -OlderThanHours $age -Mode $Mode
    }
}
```

`Options` makes the options appear in the config editor (details: wiki article Extending). For plain folder cleanups a
new entry in `temp.Folders` is usually enough.

## Requirements

Windows 10 or 11 with Windows PowerShell 5.1 (pre-installed). No installation, no external modules.
