# WinSxS cleanup

Cleans up the Windows component store (`C:\Windows\WinSxS`) and removes components replaced by updates.

| Property | Value |
|---|---|
| ID | `winsxs` |
| File | `modules\85-ComponentStore.ps1` |
| Factory setting | on |
| Admin rights | **yes** |
| Duration | seconds to 30 minutes |
| Undo | without `ResetBase` uncritical; with `ResetBase` **not possible** |
| Analysis | real analysis with `DISM /AnalyzeComponentStore` (shows whether a cleanup is worth it) |

## What the module does

- **Analyze:** `DISM /Online /Cleanup-Image /AnalyzeComponentStore` shows the size of the component store and whether a cleanup is recommended.
- **Clean:** `DISM /Online /Cleanup-Image /StartComponentCleanup` removes replaced components older than about 30 days. With `ResetBase` additionally all replaced versions.

The space gained is measured via the free space on `C:`.

> Explorer shows WinSxS much bigger than it is – many files are only links to files in `C:\Windows`. Only the DISM analysis is meaningful.

## When to use

- After several months of Windows updates.
- When the analysis reports "Component Store Cleanup Recommended: Yes".
- If [Disk Cleanup](module-diskcleanup.md) runs before, everything is often done already – the module then finishes in seconds and reports 0 B.

## Configuration

```jsonc
"winsxs": {
  "Enabled": true,
  "ResetBase": false
}
```

| Option | Default | Meaning |
|---|---|---|
| `ResetBase` | `false` | additionally `/ResetBase`: more space, but installed updates can **no longer be uninstalled** |

If `ResetBase` is active, the module is marked with **!** in the menu and a warning appears before cleaning.

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the module is skipped |
| `ResetBase: true` | a faulty update can no longer be removed. Only use it on a stable system. |
| Restart for updates pending | DISM may abort with an error – restart first |
| DISM reports an error (exit code not 0) | details in `C:\Windows\Logs\DISM\dism.log`. If damaged, first [repair system files](module-repair.md). |
| Long run time, progress stops | normal, DISM often stays at one percentage for a long time – do not cancel |

## Related articles

- [Disk Cleanup](module-diskcleanup.md) – "Windows Update Cleanup" does something similar
- [Repair system files](module-repair.md) – repairs the component store if it is damaged
- [Windows Update cache](module-wucache.md) – downloaded update packages
