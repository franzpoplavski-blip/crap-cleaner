# Prefetch

Deletes the Windows Prefetch files. Only useful for problems – normally rather harmful.

| Property | Value |
|---|---|
| ID | `prefetch` |
| File | `modules\70-Prefetch.ps1` |
| Factory setting | off |
| Admin rights | **yes** |
| Duration | seconds |
| Undo | Windows recreates the files by itself |
| Analysis | size and number of `.pf` files |

## What the module does

It deletes `C:\Windows\Prefetch\*.pf`. In these files Windows remembers which files a program needs at startup, to preload them next time.

## When to use

- **Normally not.** The folder is small (usually under 100 MB), and after deleting it programs start more slowly for a while until Windows has recreated the files.
- Useful at most when a certain program starts noticeably slowly after an update, or to remove entries of long uninstalled programs (then with `MinAgeHours`).

## Configuration

```jsonc
"prefetch": {
  "Enabled": false,
  "MinAgeHours": 0      // e.g. 720 = only programs not started for 30 days
}
```

| Option | Default | Meaning |
|---|---|---|
| `MinAgeHours` | `0` | delete only files that are older. `720` removes only entries of programs not started for 30 days – the gentle variant |

## Possible problems

| Situation | Effect |
|---|---|
| Without admin rights | the module is skipped |
| After deleting | Windows and program starts are slower for a few days |
| Deleting automatically all the time | Windows can never use the startup acceleration – do not add it to automatic runs |

## Related articles

- [Temporary files](module-temp.md) – the more useful module for freeing space
