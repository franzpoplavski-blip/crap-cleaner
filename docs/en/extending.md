# Extending

How to add your own folders or completely new modules to CrapCleaner.

## Check first: is a folder entry enough?

If only the content of a folder should be deleted (cache, logs, temp of a program), a new entry in `temp.Folders` is enough, see [Temporary files](module-temp.md#adding-your-own-folders). No code needs to be written for that.

A module of your own is worth it if:

- a program or service must be started (like DISM or winget),
- something must be checked first (e.g. whether a program is running),
- the module should get its own check box in the menu.

## Creating a new module

1. Create the file `modules\NN-Name.ps1`. The number `NN` sets the order in the menu.
2. The file returns exactly one object:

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
        param([string]$Mode, $Opt)   # 'Analyze' or 'Clean', $Opt = Modules.mymodule
        $age = [int](Get-Option $Opt 'MinAgeHours' 0)
        Invoke-FolderCleanup -Path 'C:\Tools\MyProgram\Logs' -Label (T @{ en = 'My logs'; de = 'Meine Logs' }) -Pattern '*.log' -OlderThanHours $age -Mode $Mode
    }
}
```

3. `Options` describes every option for the [config editor](config-editor.md), see below. `Default` must match the default value of `Get-Option` in the action.
4. config.json does not need to be changed: the config editor shows the new module immediately and creates the block `"mymodule"` itself when saving (`"Enabled"` first). By hand works too: `"mymodule": { "Enabled": false, "MinAgeHours": 24 }`. If the module should start with its own values on new devices, add the block to `config.default.json` as well.
5. Save the file as **UTF-8 with BOM**, otherwise Windows PowerShell 5.1 shows non-ASCII characters (e.g. German umlauts) incorrectly.
6. Test with `.\CrapCleaner.ps1 -Modules mymodule -Analyze -NoElevate`, ideally once with `"Language": "en"` and once with `"de"`.

## Texts in both languages

All texts the user sees (name, description, warning, `Label`, `Danger`, notes in the result lines) are written with `T`:

| Notation | Used for |
|---|---|
| `T @{ en = 'Text'; de = 'Text' }` | texts of a module or an option, directly in the module file. If the language is missing, `en` applies |
| `T @{ en = '{0} entries'; de = '{0} Einträge' } $count` | with placeholders `{0}`, `{1}` … |
| `T 'menu.prompt'` | texts of the tools themselves, from `lang\en.psd1` and `lang\de.psd1` |

- Inside a hashtable (e.g. in `Options`) put the call in parentheses: `Label = (T @{ ... })`.
- File names, paths, commands and option names stay untranslated.
- `lang\en.psd1` is the complete reference. A new key belongs in both files; if it is missing in `de.psd1`, the English text appears.
- Another language: create `lang\<code>.psd1` and add the code to `$CCLanguages` (`lib\Common.ps1`) and to the `Choices` of `Language` (`lib\ConfigSchema.ps1`). Missing module texts fall back to English.

## Options for the config editor (`Options`)

Every option is a hashtable. Without options: `Options = @()`.

| Field | Required | Meaning |
|---|---|---|
| `Name` | yes | name in config.json |
| `Type` | yes | `bool`, `int`, `string`, `choice` (selection list), `list` (list of texts), `map` (fixed keys with yes/no), `folders` (folder list like temp) |
| `Default` | yes | default value, same as with `Get-Option` |
| `Label` | yes | short explanation shown by the editor |
| `Min`, `Max` | no | limits for `int`, checked when saving |
| `Choices` | for `choice` | allowed values: `@( @{ Value = 'a'; Label = 'First' }, ... )` |
| `Keys` | for `map` | the fixed keys, e.g. `@('Chrome', 'Edge')` |
| `ItemPattern`, `ItemHint` | no | regex for every list entry and its explanation |
| `Help` | no | wiki page with anchor, e.g. `'module-temp.html#adding-your-own-folders'`. Default: `module-<Id>.html#configuration` |
| `Danger` | no | warning shown when `bool` = on |
| `Templates` | no | templates for `folders` ("Add from template") |

The schema for `General` and `ProjectCleaner` is in `lib\ConfigSchema.ps1`.

## Rules for modules

| Rule | Why |
|---|---|
| Change nothing in mode `Analyze` | the analysis must be safe |
| Return only `New-CleanupResult` objects, messages with `Write-Host` | otherwise text ends up in the summary |
| Start programs with `Invoke-External` | output appears in the window instead of in the results |
| Delete only with `Invoke-FolderCleanup` | follows no links, deletes only content, skips locked files |
| Read options with `Get-Option $Opt 'Name' default` | missing options fall back to the default |
| `RequiresAdmin = $true` if nothing works without admin | the module is then skipped cleanly without admin rights |
| Visible texts with `T @{ en = ...; de = ... }` | the module appears in both languages |

> Never use `Remove-Item -Recurse`. In Windows PowerShell 5.1 it also deletes the content of the target for links (junctions).

## Helper functions (lib\Common.ps1)

| Function | Purpose |
|---|---|
| `Invoke-FolderCleanup` | analyze/delete folder content, with `-Pattern`, `-OlderThanHours`, `-NoRecurse` |
| `New-CleanupResult` | result line (label, bytes, files, failures, note) |
| `Merge-CleanupResults` | merge several results into one line |
| `Invoke-External` | start a program in the same window, returns the exit code |
| `Invoke-WithSpaceDelta` | run a command and measure the space gained on `C:` |
| `Get-UserProfilePaths` | all user profiles (without admin: only your own) |
| `Expand-CleanPath` | resolve paths with `%VAR%`, `{USER}`, `*` |
| `Test-ProtectedPath` | checks whether a path belongs to the protected system folders |
| `Get-Option` | read an option with a default value |
| `T` | text in the configured language |

## Adding documentation

For a new module create one article each `docs\en\module-<id>.md` and `docs\de\module-<id>.md` and add it to both `index.md`. The heading `## Configuration` (German: `## Konfiguration {#configuration}`) needs the fixed anchor because the config editor links to it. Then run `docs\build.ps1` – the new module appears automatically in the navigation and in the command generator; missing articles and anchors are reported as warnings by the build.

## Related articles

- [Temporary files](module-temp.md) – clean folders without a module of your own
- [Configuration](configuration.md) – structure of config.json, language
- [Config editor](config-editor.md) – shows the `Options` of a module
