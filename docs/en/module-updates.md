# Program updates

Updates all installed programs with the Windows package manager `winget`.

| Property | Value |
|---|---|
| ID | `updates` |
| File | `modules\10-AppUpdates.ps1` |
| Factory setting | off |
| Admin rights | no – individual installers may ask via UAC themselves |
| Duration | minutes, depending on the number of updates |
| Undo | no (older versions must be installed by hand) |
| Analysis | list of all available updates (`winget upgrade`) |

## What the module does

- **Analyze:** `winget upgrade` shows all programs for which an update is available.
- **Clean:** `winget upgrade --all` installs all of these updates. License agreements are accepted automatically.

The module runs first, so that the cleanup modules also clean up after the installers.

## When to use

- Occasionally, to keep all programs up to date at once.
- **Always analyze** first to see what will be updated.
- Not in automatic runs if programs could be open.

## Configuration

```jsonc
"updates": {
  "Enabled": false,
  "Silent": false,
  "IncludeUnknown": false,
  "ExtraArguments": ""
}
```

| Option | Default | Meaning |
|---|---|---|
| `Silent` | `false` | run installers without windows (`--silent`) |
| `IncludeUnknown` | `false` | also update programs whose version winget does not know (`--include-unknown`) |
| `ExtraArguments` | `""` | further parameters, e.g. `"--scope machine"` |

### Excluding programs from updates

This is not done in config.json but directly in winget:

```powershell
winget pin add --id Mozilla.Firefox     # exclude
winget pin list                         # show all exceptions
winget pin remove --id Mozilla.Firefox  # remove the exception
```

## Possible problems

| Situation | Effect |
|---|---|
| "winget not found" | install "App Installer" from the Microsoft Store |
| Program is open | the update fails or the installer asks to close the program |
| Installers ask questions | without `Silent` installer windows appear that need confirmation |
| Update changes behavior | every program is updated – protect important programs with `winget pin` |
| First run | winget may ask for source agreements – they are accepted automatically |

## Related articles

- [Repair system files](module-repair.md) – the other module with a long run time
- [Usage](usage.md#running-automatically-task-scheduler) – why this module does not belong in automatic runs
