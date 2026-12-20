# Windows Update cache

Deletes already downloaded update packages and the Delivery Optimization cache.

| Property | Value |
|---|---|
| ID | `wucache` |
| File | `modules\50-WindowsUpdateCache.ps1` |
| Factory setting | off |
| Admin rights | **yes** |
| Duration | seconds to a few minutes |
| Undo | no – Windows Update downloads missing packages again when needed |
| Analysis | size of the download cache; Delivery Optimization can only be measured when cleaning |

## What the module does

1. **Download cache** (`C:\Windows\SoftwareDistribution\Download`): briefly stops the services Windows Update (`wuauserv`) and BITS, empties the folder and starts the services again – but only those that were running before.
2. **Delivery Optimization**: deletes update data that Windows shares with other PCs via `Delete-DeliveryOptimizationCache`. The space is measured via the free space on `C:`.

## When to use

- When Windows Update hangs or updates fail again and again – a fresh download often helps.
- After large feature updates, when the cache takes up several GB.
- **Not** while Windows is installing updates or a restart for updates is pending.

## Configuration

```jsonc
"wucache": {
  "Enabled": false,
  "CleanDownloadCache": true,
  "CleanDeliveryOptimization": true
}
```

| Option | Default | Meaning |
|---|---|---|
| `CleanDownloadCache` | `true` | empty `SoftwareDistribution\Download` |
| `CleanDeliveryOptimization` | `true` | empty the Delivery Optimization cache |

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the module is skipped |
| Windows is installing updates | the download cache is skipped automatically ("TrustedInstaller is running") |
| A service cannot be stopped | the download cache is skipped, message in the result line |
| Pending updates | must be downloaded again |
| Space measurement of Delivery Optimization | inaccurate if other programs write or delete at the same time |

## Related articles

- [Disk Cleanup](module-diskcleanup.md) – "Windows Update Cleanup" removes old installed updates
- [WinSxS cleanup](module-winsxs.md) – cleans up the component store after updates
- [Repair system files](module-repair.md) – when updates fail because of damaged system files
