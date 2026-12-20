# Disk Cleanup

Starts Windows Disk Cleanup (`cleanmgr`) with automatically set categories – usually the module that frees the most space.

| Property | Value |
|---|---|
| ID | `diskcleanup` |
| File | `modules\80-DiskCleanup.ps1` |
| Factory setting | on |
| Admin rights | **yes** |
| Duration | a few minutes (longer with Windows Update Cleanup) |
| Undo | no |
| Analysis | lists the active categories; size can only be measured after the run |

## What the module does

Disk Cleanup knows many categories (Windows Update Cleanup, thumbnails, Delivery Optimization, previous Windows installations …). Which of them `cleanmgr /sagerun:N` cleans is stored in the registry.

With `AutoConfigure: true` CrapCleaner sets these categories itself: **all** except those in `Exclude`. Then `cleanmgr /sagerun:42` runs. A Windows progress window appears. The space gained is measured via the free space on `C:`.

Show all categories on your system:

```powershell
Get-ChildItem HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches | Select-Object PSChildName
```

## When to use

- When `C:` runs out of space – in a test more than 10 GB were freed this way.
- After large Windows updates.
- Suitable for automatic runs, but takes a few minutes.

## Configuration

```jsonc
"diskcleanup": {
  "Enabled": true,
  "Profile": 42,
  "AutoConfigure": true,
  "Exclude": [
    "DownloadsFolder",
    "Windows ESD installation files",
    "Recycle Bin"
  ]
}
```

| Option | Default | Meaning |
|---|---|---|
| `Profile` | `42` | profile number for `/sagerun:N` (0–9999) |
| `AutoConfigure` | `true` | `true` = CrapCleaner sets the categories. `false` = your own selection from `cleanmgr /sageset:42` applies |
| `Exclude` | 3 entries | categories that are never checked |

### Recommended exclusions

| Category | Why exclude it |
|---|---|
| `DownloadsFolder` | would **empty your Downloads folder** – excluded by default |
| `Windows ESD installation files` | needed for "Reset this PC" – excluded by default |
| `Recycle Bin` | there is the [Recycle bin](module-recyclebin.md) module for that – excluded by default |
| `Previous Installations` | deletes `C:\Windows.old` – afterwards there is **no way back** to the previous Windows version. Add it if needed. |

### Your own selection instead of automatic

```
cleanmgr /sageset:42
```

Check the categories in the window and set `"AutoConfigure": false` in config.json.

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the module is skipped |
| Takes very long | "Windows Update Cleanup" can take 10+ minutes – do not cancel |
| `Previous Installations` not excluded | going back to the previous Windows version after a feature update is impossible |
| Space gained is inaccurate | the change of free space is measured, parallel write operations distort it |
| cleanmgr is considered deprecated | Microsoft recommends "Storage Sense"; cleanmgr is still included in Windows 11 and works |

## Related articles

- [WinSxS cleanup](module-winsxs.md) – overlaps with "Windows Update Cleanup", often finishes in seconds afterwards
- [Windows Update cache](module-wucache.md) – download cache of Windows Update
- [Recycle bin](module-recyclebin.md) – excluded here via `Exclude`
- [Temporary files](module-temp.md) – overlaps for temp folders
