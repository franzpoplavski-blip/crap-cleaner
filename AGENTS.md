# AGENTS.md

Usage and structure: see README.md and the wiki in `docs\en` / `docs\de` (start: `docs\en\index.md`).
This file only holds the rules for changes. The rules for the wiki are in `docs\AGENTS.md`.

## Safety

- **No `Clean` run and nothing with admin rights without asking**, because that deletes real data on the user's system.
  Reading is always allowed: `-NoElevate -Modules <ids> -Analyze`.
- Delete only through `Invoke-FolderCleanup`/`Remove-CleanupFiles`. **Never `Remove-Item -Recurse`**:
  in PS 5.1 it also deletes the target of junctions. Reparse points are skipped on purpose.
- Only delete folder contents, never the folder itself (otherwise the ACLs are lost, e.g. for `C:\Windows\Temp`).
- Check paths from the configuration with `Test-ProtectedPath` first.
- Exception ProjectCleaner (`ProjectCleaner.ps1`, not a module): after `Invoke-FolderCleanup` the emptied build folder
  (bin/obj/.vs/.idea) itself may be removed, but only non-recursively with `[IO.Directory]::Delete($p, $false)`.

## Target environment

- **Windows PowerShell 5.1** (not pwsh 7). No `?:`, `??`, `?.`, no `&&`/`||`, no `-AsHashtable`.
- `.ps1` and `.psd1` files must be saved as **UTF-8 with BOM**, otherwise PS 5.1 shows umlauts incorrectly. The Write tool saves without BOM, so save again
  afterwards: `[IO.File]::WriteAllText($p, [IO.File]::ReadAllText($p), (New-Object Text.UTF8Encoding $true))`
- `.bat` files use CRLF line endings. `config.json` is written without BOM.

## Languages

- Everything the user sees exists in **English and German**. Code comments, `docs\log.md` and commit messages are English only.
- Texts of the tools: every key exists in both `lang\en.psd1` and `lang\de.psd1`. Read them with `T 'key' args`.
- Modules and `lib\ConfigSchema.ps1` write their texts inline: `T @{ en = '...'; de = '...' } args`. Inside hashtables put the call in parentheses.
- File names, paths, commands, option names, config keys and module IDs stay untranslated. Labels in `config.default.json` are user data, so code does not translate them.
- Menu keys and prompt answers are the same in both languages. `Read-YesNo` accepts the English and the German words.
- Read `$CCStrings`/`$CCLanguage` without `$script:` (module files run in their own script scope), and write them only through `Set-Language`.
- `editor\editor.js` and its HTML hold no texts of their own: use `t(key, ...)` or `data-t` with the `ed.*` keys.

## Modules (`modules\NN-Name.ps1`)

Read `docs\en\extending.md` before you write or change a module. It describes the object, the fields of `Options`, the helper functions and the rules. In addition:

- Variables outside of `Action` no longer exist at run time. Everything belongs in the action.
- `$Opt` may be `$null`. Wrap lists from `Get-Option` in `@( )`.
- Suppress other output in the action with `| Out-Null`, since its pipeline may only return `New-CleanupResult` objects.
- `Warning` may be a script block `{ param($Opt) ... }` that is evaluated on every display.

## config.json

- The file belongs to the user and is not in Git. Do not reset or reformat it by hand.
- Add every new option with its default to `config.default.json` too, without personal paths, and to `Options` of the module or `lib\ConfigSchema.ps1`.
- `"Enabled"` must be the **first** entry of every module, since `Save-ModuleSelection` replaces the value by regex in the text.
- Never rewrite the file with `ConvertTo-Json` (PS 5.1 formats it unreadably and escapes characters). Read it through `Read-JsonConfig`.
- The config editor removes comments when saving, so explanations belong in `Options` and in the wiki.

## Wiki and documentation

- After a change to code or configuration, update the affected articles in `docs\en` **and** `docs\de`. Read `docs\AGENTS.md` first.
- **Never edit HTML in `docs\` by hand.** After every change to a `.md` file there, to `modules\`, `lang\` or `lib\ConfigSchema.ps1`, run the build.
  It must end with "No warnings.": `powershell.exe -NoProfile -ExecutionPolicy Bypass -File docs\build.ps1`
- Add an entry to `docs\log.md` for every change.
- Keep README.md (English) and README.de.md (German) short and point to the wiki; content belongs in the wiki.
- No personal data in published files (user names, private paths, e-mail). Use example paths such as `C:\Tools\CrapCleaner`.

## Testing

- There is no automated test suite and no linter. Do the checks below by hand, always with `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ...`.
- Check syntax: `[System.Management.Automation.Language.Parser]::ParseFile(...)`
- Run tests that change config.json (e.g. menu selection, language) only in a copy of the project in a temp folder.
  The menu can be driven through a pipe: `"1 3`nq" | powershell.exe -File <copy>\CrapCleaner.ps1 -NoElevate`
- Test both languages (`"Language": "en"` and `"de"` in the copy) after changing texts.
- Test the config editor only in a copy: start `ConfigEditor.ps1 -NoBrowser -Port <n> -Token <t>` in the background,
  call the API with header `X-Token` (`GET /api/state`, `POST /api/save`, `POST /api/exit`). Without `-NoBrowser` it opens
  the user's real browser. Screenshots of the page: Edge headless with `--screenshot`.
