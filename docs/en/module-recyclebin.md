# Recycle bin

Empties the recycle bin of the current user on all or selected local drives.

| Property | Value |
|---|---|
| ID | `recyclebin` |
| File | `modules\40-RecycleBin.ps1` |
| Factory setting | off |
| Admin rights | no |
| Duration | seconds |
| Undo | **no** – files are deleted permanently |
| Analysis | size and number of files per drive |

## What the module does

It measures the content of the recycle bin per drive and then empties it with the Windows function `Clear-RecycleBin`. An empty recycle bin is shown as "empty" and not touched.

## When to use

- When you are sure that nothing in the recycle bin is needed any more.
- It is **off** by default because the recycle bin is the last resort for accidentally deleted files.
- Think twice for automatic runs with `-Yes`.

## Configuration

```jsonc
"recyclebin": {
  "Enabled": false,
  "Drives": []          // e.g. ["C", "D"] - empty = all local drives
}
```

| Option | Default | Meaning |
|---|---|---|
| `Drives` | `[]` | only these drive letters. Empty = all local hard disks |

USB sticks and network drives are never cleaned.

## Possible problems

| Situation | Effect |
|---|---|
| **Admin sign-in with another account** | if you confirm the UAC prompt with a *different* administrator account, CrapCleaner runs as that account – then its recycle bin is emptied, not yours. Start with `-NoElevate` or work under your own admin account. |
| Recycle bin of other users | never emptied, only the one of the running account |
| Error while emptying | shown as "Error: …" in the result line |

> Disk Cleanup has its own recycle bin category. It is excluded there on purpose (`Exclude`), so that only this module decides about the recycle bin.

## Related articles

- [Disk Cleanup](module-diskcleanup.md) – excludes the recycle bin via `Exclude`
- [Usage](usage.md#running-automatically-task-scheduler) – caution with automatic runs
