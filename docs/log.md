# Log

Change log of the project and the wiki. Newest entries first. Format: `## YYYY-MM-DD – Topic`, followed by bullet points.
This file is not published as HTML.

## 2026-12-24 – Shorter agent instructions

- The rules for the wiki moved from AGENTS.md to `docs\AGENTS.md`, so agents only load them when they work on the wiki.
- AGENTS.md starts with the safety rules, points to the wiki article Extending for modules, and no longer describes what the code shows.

## 2026-12-22 – Agent instructions in AGENTS.md

- The rules from CLAUDE.md moved to AGENTS.md without changes in content; CLAUDE.md only imports that file.

## 2026-12-20 – English localization, bilingual wiki

- All user-visible texts in English and German. Texts of the tools in `lang\en.psd1` (reference) and `lang\de.psd1`,
  read with `T 'key'`; modules and `lib\ConfigSchema.ps1` use inline `T @{ en = ...; de = ... }`.
- New option `General.Language` (`auto`/`en`/`de`, new schema type `choice`). `auto` = Windows display language if
  supported, otherwise English. The config editor switches immediately after saving.
- `ProjektCleaner` renamed to `ProjectCleaner` (script, .bat, config block, log prefix). `Initialize-ConfigFile` migrates
  existing config.json files automatically.
- Wiki split into `docs\en\` and `docs\de\` with the same English file names, language switch in the navigation,
  fixed `{#id}` anchors for headings the code links to. `build.ps1` builds both languages and checks links, anchors,
  code help links and that every page exists in both languages. Root `index.html` redirects by browser language.
- README.md (English) and README.de.md, CLAUDE.md and this log in English. Code comments in English.
- Tested in a copy: list/analyze in both languages, ProjectCleaner menu and analysis, config editor API and UI,
  migration of the old block name, build with deliberately broken links.

## 2026-12-20 – Template config.default.json, project in Git

- `config.json` is device-specific and excluded by `.gitignore` (as are `logs\` and `backup\`).
  The template `config.default.json` (defaults, empty repository list) is in the repository.
- New function `Initialize-ConfigFile`: creates a missing `config.json` from the template.

## 2026-12-20 – Ring buffer for logs and backups

- New options `General.MaxLogFiles` (default 50, counted per tool) and `General.MaxBackups` (default 20).
  When exceeded the oldest file is deleted, `0` = unlimited. `LogRetentionDays` now allows `0` = no age limit.
- New functions `Remove-OldFiles` and `Invoke-LogCleanup`. Cleanup runs at startup and after every run.

## 2026-12-20 – Config editor

- New tool `ConfigEditor.ps1` + `Start-ConfigEditor.bat` + page in `editor\`: edit config.json in the browser.
  Local web server (HttpListener on 127.0.0.1, random key in the URL), the browser is opened through explorer.exe
  (never runs with admin rights).
- Saving: validation against the schema, conflict detection via SHA-256, backup to `backup\`. Plain JSON **without
  comments** is written (decision of the user), `Enabled` first.
- Module contract extended by `Options` (schema), added to all 11 modules.
- Menus: `c` starts the editor and reloads afterwards, `n` opens Notepad.

## 2026-12-20 – Error message for single backslashes

- `Read-JsonConfig` reports invalid escapes in advance with line number and hint (a single backslash in a repository
  path had produced an unclear JSON error).
- Section "Errors in config.json" added to the wiki.

## 2026-12-20 – ProjectCleaner

- New stand-alone tool (not a module) that deletes `bin`, `obj`, `.vs`, `.idea` and configurable folders/files in repositories.
- Safety: `bin`/`obj` only next to a project file, matches with Git-tracked files are skipped, `.git`/`node_modules`
  are not searched, junctions are not followed.
- Tested on a test repository in the scratchpad (analysis, deletion, junction, Git check).

## 2026-12-19 – Wiki created

- Folder `docs\` with Markdown articles as source and generated HTML pages; `docs\build.ps1` (Markdown → HTML,
  navigation, command generator from `modules\*.ps1`).
- One article per module with "When to use" and "Possible problems".

## 2026-12-19 – config.json

- `config.psd1` replaced by a commented `config.json`; the menu selection is saved in `"Enabled"`.
- Options per module; temp folders as a freely extendable list (`temp.Folders`) with `%VAR%`, `{USER}`, `*`.
- Protection against emptying system folders (`Test-ProtectedPath`).
- A real cleanup run with the previous version freed 10.73 GB, 10.38 GB of it through Disk Cleanup.

## 2026-12-19 – Split of the old batch file

- The original batch file was split into PowerShell modules: `CrapCleaner.ps1`, `lib\Common.ps1`, `modules\NN-*.ps1`,
  `Start-CrapCleaner.bat`. Analyze mode, summary, logs, automatic UAC prompt.
- Bugs of the batch file fixed (temp folder recreated, order SFC/DISM, `/sagerun` without `/sageset`, `/ResetBase` always on).
