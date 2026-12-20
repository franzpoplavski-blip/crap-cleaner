# Error reports & dumps

Deletes Windows Error Reporting (WER) files and memory dumps after crashes – often a surprisingly large amount of space.

| Property | Value |
|---|---|
| ID | `errors` |
| File | `modules\60-ErrorReports.ps1` |
| Factory setting | on |
| Admin rights | partly – system reports and dumps only with admin |
| Duration | seconds |
| Undo | no |
| Analysis | size per source |

## What the module does

| Source | Path | Option | Admin |
|---|---|---|---|
| System error reports | `C:\ProgramData\Microsoft\Windows\WER\ReportArchive`, `ReportQueue`, `Temp` | `SystemReports` | yes |
| Minidumps (blue screens) | `C:\Windows\Minidump` | `Minidumps` | yes |
| Complete memory dump | `C:\Windows\MEMORY.DMP` (often several GB) | `MemoryDump` | yes |
| Kernel reports | `C:\Windows\LiveKernelReports\*.dmp` | `LiveKernelReports` | yes |
| Crash reports of the users | `AppData\Local\CrashDumps`, `AppData\Local\Microsoft\Windows\WER` | `UserReports` | no |

## When to use

- Regularly, when the system runs stably – the reports are not needed any more then.
- **Not** while you are investigating crashes or blue screens or a technician needs the dumps. Then set `Minidumps` and `MemoryDump` to `false` or raise `MinAgeHours`.

## Configuration

```jsonc
"errors": {
  "Enabled": true,
  "MinAgeHours": 0,
  "SystemReports": true,
  "Minidumps": true,
  "MemoryDump": true,
  "LiveKernelReports": true,
  "UserReports": true
}
```

| Option | Default | Meaning |
|---|---|---|
| `MinAgeHours` | `0` | only files older than X hours. Example: `168` keeps the reports of the last week |
| `SystemReports` … `UserReports` | `true` | turn individual sources on or off (see table above) |

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | only the reports of your own user |
| Dumps deleted | the cause of a blue screen can no longer be analyzed (e.g. with WinDbg or BlueScreenView) |
| A report is being uploaded | the file is locked and skipped |

## Related articles

- [Repair system files](module-repair.md) – when the reports point to damaged system files
- [Temporary files](module-temp.md) – more throw-away files
