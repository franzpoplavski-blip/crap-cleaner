# Repair system files

Checks and repairs damaged Windows system files with DISM and SFC. Does not free space but fixes errors.

| Property | Value |
|---|---|
| ID | `repair` |
| File | `modules\15-SystemRepair.ps1` |
| Factory setting | off |
| Admin rights | **yes** |
| Duration | 10–60 minutes |
| Undo | not needed – only original files are restored |
| Analysis | quick test `DISM /CheckHealth` (seconds) |

## What the module does

1. `DISM /Online /Cleanup-Image /RestoreHealth` – repairs the component store. Replacement files come from Windows Update or your own source.
2. `sfc /scannow` – checks all protected system files and replaces broken ones from the component store.

The order matters: SFC can only repair if the component store is intact. That is why DISM runs first.

## When to use

- For unexplained crashes, blue screens or error messages from Windows components.
- When Windows updates fail repeatedly.
- When Settings, the Start menu or Windows apps stop working.
- **Not** as regular maintenance and not in automatic runs – it takes long and does nothing on a healthy system.

## Configuration

```jsonc
"repair": {
  "Enabled": false,
  "RunDism": true,
  "RunSfc": true,
  "DismSource": "",
  "DismLimitAccess": false
}
```

| Option | Default | Meaning |
|---|---|---|
| `RunDism` | `true` | run DISM RestoreHealth |
| `RunSfc` | `true` | run sfc /scannow |
| `DismSource` | `""` | own repair source, e.g. `"wim:D:\\sources\\install.wim:1"` from a Windows installation medium |
| `DismLimitAccess` | `false` | do not use Windows Update as a source (`/LimitAccess`), only useful together with `DismSource` |

## Understanding the results

| SFC message | Meaning |
|---|---|
| "did not find any integrity violations" | everything is fine |
| "found corrupt files and successfully repaired them" | repaired – restart recommended |
| "found corrupt files but was unable to fix some of them" | run DISM again with `DismSource`, details in `C:\Windows\Logs\CBS\CBS.log` |

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the module is skipped |
| No internet connection | DISM finds no replacement files – set `DismSource` to an installation medium |
| Progress stays at one value for a long time | normal (e.g. at 62.3 %) – do not cancel |
| Repair successful | a restart is often needed for replaced files to become active |
| DISM/SFC output is not in the CrapCleaner log | their own logs: `C:\Windows\Logs\DISM\dism.log`, `C:\Windows\Logs\CBS\CBS.log` |

## Related articles

- [WinSxS cleanup](module-winsxs.md) – uses the same component store
- [Windows Update cache](module-wucache.md) – also helpful when updates fail
- [Program updates](module-updates.md) – the other module with a long run time
- [Error reports & dumps](module-errors.md) – use the reports for troubleshooting before deleting them
