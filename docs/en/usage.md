# Usage

How to start CrapCleaner, use the menu, pass parameters and automate runs.

## Starting

- **Double-click** `Start-CrapCleaner.bat` in the main folder to open the menu.
- **PowerShell:** `.\CrapCleaner.ps1` in the main folder.

If admin rights are missing, the script asks for them via UAC and opens in a new window. If you decline, it continues with limited rights: modules that need admin rights are shown in grey with **A** in the menu and skipped during the run.

## Analyze or clean

| Mode | What happens | When |
|---|---|---|
| Analyze (`a` / `-Analyze`) | shows per module how much space would be freed – **deletes nothing** | always first, especially after changing the configuration |
| Clean (`b` / without `-Analyze`) | runs the modules, with a confirmation | when the analysis looks plausible |

At the end a summary shows freed space, number of files and duration per module.

> Some modules (Disk Cleanup, WinSxS, Delivery Optimization) can only measure the space after the run. They measure the difference of free space on `C:` – if other programs are running at the same time, the value can be off.

## Menu

| Input | Function |
|---|---|
| `1 3 5` or `2-4` | check or uncheck modules |
| `*` / `0` | select all / none |
| `s` | restore the factory setting |
| `a` | analyze |
| `b` | clean |
| `i 3` | info and current options of module 3 |
| `c` | edit the configuration in the browser ([config editor](config-editor.md)), reloaded automatically afterwards |
| `n` | open config.json in Notepad |
| `r` | reload config.json |
| `q` | quit |

The selection is saved in `config.json` immediately and loaded again at the next start. A **!** in front of a module means: read the note (`i <no>`).

## Parameters

```powershell
.\CrapCleaner.ps1 -List                             # show modules with status
.\CrapCleaner.ps1 -Modules temp,browser -Analyze    # analyze only
.\CrapCleaner.ps1 -Modules config -Yes              # saved selection without confirmation
.\CrapCleaner.ps1 -Modules all -Analyze             # analyze all modules
.\CrapCleaner.ps1 -NoElevate                        # without admin rights
```

| Parameter | Meaning |
|---|---|
| `-Modules` | module IDs, comma separated. `config` = selection from config.json, `all` = all |
| `-Analyze` | analyze only |
| `-Yes` | no confirmation |
| `-List` | list modules (active / factory setting / admin) |
| `-NoElevate` | no UAC prompt, admin modules are skipped |

All parameters also work with the .bat: `Start-CrapCleaner.bat -Modules config -Analyze`.

## Running automatically (Task Scheduler)

Example: every Sunday at 10 am with the saved selection, with highest privileges (then there is no UAC prompt):

```
schtasks /Create /TN "CrapCleaner" /SC WEEKLY /D SUN /ST 10:00 /RL HIGHEST /TR "powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Tools\CrapCleaner\CrapCleaner.ps1 -Modules config -Yes"
```

> Adjust the path to where CrapCleaner is stored. For automatic runs do not choose modules with a long run time or prompts ([Repair system files](module-repair.md), [Program updates](module-updates.md)). A running browser is skipped by the [browser cache](module-browser.md) module.

## Language

Menus and messages are available in English and German. By default the Windows display language is used (`"Language": "auto"`); set it permanently with `General.Language` (`"en"` or `"de"`), see [Configuration](configuration.md#language). The menu keys (`a`, `b`, `c` …) are the same in both languages, prompts accept `y`/`j` and `n`.

## Logs

Every run writes a log to `logs\CrapCleaner_<date>_<mode>.log`. Old logs are deleted after `General.LogRetentionDays` days; in addition at most `General.MaxLogFiles` logs are kept, the oldest goes first (see [Configuration](configuration.md#general-options)).

The screen output of external programs (DISM, sfc, winget, cleanmgr) is **not** in the log, only their call and result. These programs write detailed logs themselves, e.g. `C:\Windows\Logs\DISM\dism.log` and `C:\Windows\Logs\CBS\CBS.log`.

## Possible problems

| Problem | Cause / solution |
|---|---|
| The window closes immediately | The menu continues in the new admin window – the original window closes on purpose. |
| "Running scripts is disabled on this system" | Start via `Start-CrapCleaner.bat`, it sets `-ExecutionPolicy Bypass`. |
| Modules are "skipped - administrator rights required" | UAC declined or `-NoElevate` set. |
| "in use/skipped" | Files are currently used by a program. Normal, not an error. |
| "config.json is invalid" | Syntax error in the file, see [Configuration](configuration.md#errors-in-config-json). |

## Related articles

- [Configuration](configuration.md) – set selection and options permanently
- [Overview](index.md) – which module for which purpose
- [ProjectCleaner](projectcleaner.md) – separate tool for `bin`/`obj`/`.vs`/`.idea` in repositories
