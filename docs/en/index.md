# CrapCleaner Wiki

Quick overview of all ways to use and configure CrapCleaner. Every module has its own article: what it does, how to configure it, when to use it and where problems can occur.

## Getting started

| Article | What it covers | Read it if … |
|---|---|---|
| [Usage](usage.md) | starting, menu, parameters, Task Scheduler, logs, language | you use CrapCleaner for the first time or want to automate it |
| [Configuration](configuration.md) | structure and rules of config.json, saved selection, language | you want to change settings permanently or config.json reports an error |
| [Config editor](config-editor.md) | edit config.json in the browser (`c` in the menu, `Start-ConfigEditor.bat`), with validation and backup | you want to change options or temp folders without writing JSON by hand |
| [ProjectCleaner](projectcleaner.md) | separate tool (`Start-ProjectCleaner.bat`): deletes `bin`, `obj`, `.vs`, `.idea` in repositories | Visual Studio or Rider build stale states after a branch switch, or build folders take up a lot of space |

## Modules

| Article | What it does | Read it if … | Related |
|---|---|---|---|
| [Program updates](module-updates.md) | updates all programs with winget | you want to update programs or exclude some of them | [Repair](module-repair.md) |
| [Repair system files](module-repair.md) | DISM + SFC repair damaged Windows files | Windows crashes, misbehaves or updates fail | [WinSxS](module-winsxs.md), [Update cache](module-wucache.md) |
| [Temporary files](module-temp.md) | empties temp and cache folders from a freely extendable list | you want to add **your own folders** for other programs | [Browser](module-browser.md), [Error reports](module-errors.md), [Extending](extending.md) |
| [Browser cache](module-browser.md) | empties the caches of Chrome, Edge, Brave, Firefox | the browser is skipped or web pages load incorrectly | [Temp](module-temp.md), [DNS](module-dns.md) |
| [Recycle bin](module-recyclebin.md) | empties the recycle bin, optionally only certain drives | you want to empty the recycle bin automatically | [Disk Cleanup](module-diskcleanup.md) |
| [Windows Update cache](module-wucache.md) | deletes downloaded update packages | Windows Update hangs or the cache is very large | [Disk Cleanup](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| [Error reports & dumps](module-errors.md) | deletes error reports and crash memory dumps | you are investigating crashes (then do **not** delete) | [Repair](module-repair.md), [Temp](module-temp.md) |
| [Prefetch](module-prefetch.md) | deletes the Windows startup acceleration files | you are thinking about enabling it – usually better not | [Temp](module-temp.md) |
| [Disk Cleanup](module-diskcleanup.md) | Windows cleanmgr with automatically set categories | you need a lot of space or want to exclude categories | [WinSxS](module-winsxs.md), [Update cache](module-wucache.md), [Recycle bin](module-recyclebin.md) |
| [WinSxS cleanup](module-winsxs.md) | cleans up the component store after updates | you want to enable `ResetBase` or DISM reports errors | [Disk Cleanup](module-diskcleanup.md), [Repair](module-repair.md) |
| [DNS cache](module-dns.md) | flushes the DNS cache | a web page cannot be reached after a change | [Browser](module-browser.md) |

## Which module for what?

| Goal | Modules |
|---|---|
| Free space quickly and safely | [Temporary files](module-temp.md), [Browser cache](module-browser.md), [Error reports](module-errors.md) |
| Free a lot of space on `C:` | additionally [Disk Cleanup](module-diskcleanup.md), [WinSxS](module-winsxs.md), [Update cache](module-wucache.md) |
| Windows has problems | [Repair system files](module-repair.md), then [Update cache](module-wucache.md) |
| Web pages load incorrectly | [Browser cache](module-browser.md), [DNS cache](module-dns.md) |
| Build problems with Visual Studio / Rider | no module, but the separate tool [ProjectCleaner](projectcleaner.md) |
| Weekly, automatically | factory setting, without [Repair](module-repair.md) and [Updates](module-updates.md) |

## Modules with special requirements

| Requirement | Modules |
|---|---|
| Admin rights only | [Repair](module-repair.md), [Update cache](module-wucache.md), [Prefetch](module-prefetch.md), [Disk Cleanup](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| Limited without admin | [Temp](module-temp.md), [Browser](module-browser.md), [Error reports](module-errors.md) (own profile only) |
| Cannot be undone | [Recycle bin](module-recyclebin.md), [WinSxS with ResetBase](module-winsxs.md), [Disk Cleanup with "Previous Installations"](module-diskcleanup.md#recommended-exclusions) |
| Long run time | [Repair](module-repair.md), [Updates](module-updates.md), [Disk Cleanup](module-diskcleanup.md), [WinSxS](module-winsxs.md) |
| Program must be closed | [Browser cache](module-browser.md), [Updates](module-updates.md) |

## Build a command

Check modules, choose options and copy the finished command, e.g. for the Task Scheduler.

<!-- GENERATOR -->

## Further reading

| Article | What it covers | Read it if … |
|---|---|---|
| [Extending](extending.md) | writing your own modules, texts in both languages, helper functions | a folder entry in Temp is not enough |
