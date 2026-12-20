# Config editor

Edits `config.json` comfortably in the browser: all modules, the folder list of the temporary files and ProjectCleaner, with validation and a backup before every save.

| | |
|---|---|
| File | `ConfigEditor.ps1`, starter `Start-ConfigEditor.bat` |
| Call from the menus | `c` in the menu of CrapCleaner and ProjectCleaner |
| Admin rights | no |
| Installation | none, runs with Windows PowerShell 5.1 and the default browser (portable) |
| Backups | `backup\config_<date>_<time>.json`, count via `General.MaxBackups` (default 20, oldest goes first) |

## Starting

- **From the menu:** press `c` in CrapCleaner or ProjectCleaner. The menu waits until the editor ends and then reloads the configuration automatically. Afterwards analyze or clean as usual.
- **On its own:** double-click `Start-ConfigEditor.bat`.
- `n` in the menu still opens `config.json` in Notepad (for errors the editor cannot read).

The console window shows the address of the page (`http://127.0.0.1:<port>/?t=<key>`). If the browser does not open by itself, open this address by hand.

## Using it

- **On the left** are the sections: General, the modules (green dot = checked in the menu) and ProjectCleaner.
- **On the right** are the options of the selected section, each with a short explanation and the default value. "In the wiki" opens the matching article in a new tab.
- **Lists** (e.g. `Exclude`, `Repositories`): one entry per line. Write backslashes normally (`C:\Folder`), the editor doubles them for JSON.
- **Temporary files:** every folder is a card with path, display name, file pattern, minimum age, "active" and "subfolders". "Add from template" offers ready-made entries (shader caches, Discord, Teams, program logs). Empty fields mean the default value.
- **Save** (or Ctrl+S) writes the file. **Discard / reload** fetches the state from disk.
- **Done** ends the editor. Closing the tab or Enter in the console window also ends it.
- **Language:** page and messages appear in the language from `General.Language`. If you change it under "General", the page switches right after saving. The wiki links open the wiki in the same language.

## Saving

1. **Validation:** types and limits (e.g. `Profile` 0–9999), required path for folders, drive letters for the recycle bin. Protected folders (drive root, `C:\Windows`, user profiles …) are rejected because they are never emptied or searched anyway. Errors are shown at the top and at the field, the section is marked with **!** on the left. The file is only saved when everything is correct.
2. **Notes** (folders not found) do not prevent saving.
3. **External change:** if the file was changed elsewhere since it was loaded (e.g. in Notepad), the editor does not save but offers "Reload".
4. **Backup:** the previous file is copied to `backup\`. If there are more than `General.MaxBackups`, the oldest is deleted (ring buffer, `0` = keep all).
5. Plain JSON is written in a fixed order, `"Enabled"` always as the first entry of a module. Unknown entries are kept.

> config.json contains **no comments** afterwards. If the file still contains comments when it is opened, the editor points this out; the commented version is in `backup\` after the first save. The explanations are in the editor and in this wiki.

## Security

- The web server listens on `127.0.0.1` only, so it cannot be reached from other computers.
- Every request needs the random key from the address. Other web pages in the browser therefore cannot change the file.
- The browser is opened via `explorer.exe` and therefore always runs **without** admin rights, even if the editor was started from the CrapCleaner menu with admin rights.

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | no difference, the editor does not need any |
| config.json is invalid (e.g. single backslash from Notepad) | the editor shows the error message and does not allow editing. Fix it in Notepad with `n` in the menu, see [Configuration](configuration.md#errors-in-config-json) |
| Browser does not open | open the address from the console window by hand in the browser |
| Tab forgotten in the background | after 10 minutes without a sign of life from the page the editor ends |
| Ctrl+C in the console window | also ends the menu. Better use "Done" or Enter |
| Unsaved changes when closing | the browser asks. "Done" asks as well |
| Saving reports "changed outside the editor" | someone changed the file in the meantime. Reload, repeat your changes |
| Restore an old version | copy a file from `backup\` over `config.json` |

## Related articles

- [Configuration](configuration.md) – structure of config.json and all general rules
- [Temporary files](module-temp.md#adding-your-own-folders) – fields and placeholders of the folder list
- [ProjectCleaner](projectcleaner.md#configuration) – meaning of the ProjectCleaner options
- [Extending](extending.md) – how a new module shows its options in the editor
- [Usage](usage.md) – menu keys
