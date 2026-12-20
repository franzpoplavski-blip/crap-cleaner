# ProjectCleaner

Separate tool next to CrapCleaner: deletes build output and IDE caches (`bin`, `obj`, `.vs`, `.idea` …) in development repositories when Visual Studio, Rider or MSBuild choke on stale states.

| Property | Value |
|---|---|
| Start | `Start-ProjectCleaner.bat` (double-click, or drag a folder onto the file) |
| File | `ProjectCleaner.ps1` |
| Configuration | `config.json`, block `"ProjectCleaner"` (not under `"Modules"`) |
| Admin rights | no |
| Duration | seconds to a few minutes, depending on the number of folders |
| Undo | no, but everything is recreated at the next build or when the IDE opens |
| Analysis | always first: list of all matches with size, deletion only after confirmation |

## What the tool does

The given folders are searched with all subfolders. Deleted are:

| What | Default | Condition |
|---|---|---|
| folders from `Folders` | `bin`, `obj`, `.vs`, `.idea` | completely, with their content |
| of these `OnlyNextToProjectFile` | `bin`, `obj` | only if a project file lies in the same folder (`*.csproj`, `*.vbproj`, `*.fsproj`, `*.vcxproj`, `*.sqlproj`) |
| files from `Files` | none | e.g. `*.suo`, `*.csproj.user` |

Never touched:

- folders from `ExcludeFolders` (default `.git`, `node_modules`): not searched at all.
- folders and files that contain **files under Git version control** (`SkipGitTracked`). They appear in grey with "contains version-controlled files (Git) - skipped".
- junctions and symbolic links: not followed, their target stays untouched.
- drive roots, system folders and user profiles as start folders (same protection as for [Temporary files](module-temp.md)).

A matched folder is not searched further: an `obj` inside `bin` is not counted twice.

## Usage

**Menu:** double-clicking `Start-ProjectCleaner.bat` shows the repositories from config.json:

| Input | Function |
|---|---|
| Enter | all repositories from the list |
| `1 3` or `2-4` | only these repositories |
| a path, e.g. `C:\Source\MyRepo` | this folder (also without an entry in config.json; separate several with `;`) |
| `c` | edit the configuration in the browser ([config editor](config-editor.md)), reloaded automatically afterwards |
| `n` | open config.json in Notepad (reloaded automatically afterwards) |
| `q` | quit |

Then the list of matches with their size appears. Nothing is deleted before "Delete these entries now? (y/N)".

**Drag a folder onto the .bat:** cleans exactly this folder, with list of matches and confirmation.

**Parameters:**

```powershell
.\ProjectCleaner.ps1 -Path "C:\Source\MyRepo" -Analyze      # show only
.\ProjectCleaner.ps1 -Path "C:\Source\A;C:\Source\B"        # two folders, with confirmation
.\ProjectCleaner.ps1 -Yes                                    # all from config.json, without confirmation
```

| Parameter | Meaning |
|---|---|
| `-Path` | folders, several separated with `;`. Without `-Path` (and without `-Yes`) the menu starts |
| `-Analyze` | only show, delete nothing (also applies in the menu) |
| `-Yes` | delete without confirmation. Without `-Path` all repositories from config.json apply |

Every run writes a log to `logs\ProjectCleaner_<date>_<mode>.log`; retention follows `General.LogRetentionDays` (days) and `General.MaxLogFiles` (count, counted separately for ProjectCleaner logs).

## When to use

- Build errors that do not go away after "Clean Solution": outdated files in `obj` (e.g. `project.assets.json` after a package or framework change), duplicate assembly attributes, wrong references.
- IntelliSense or code analysis shows errors although the build succeeds: delete the cache in `.vs` or `.idea`.
- After switching between branches with different target frameworks or SDK versions.
- To free space: `bin`/`obj` of old projects can take up several GB.

Do **not** use it:

- with the solution open: files are locked, the result is incomplete (see below).
- for IntelliJ/Java projects where `.idea` contains the actual project configuration and is **not** checked in. Then remove `.idea` from `Folders`.

> What is lost in `.vs` and `.idea`: open files, breakpoints, window layout, startup project or run configurations that are not saved as "shared". The build itself is not affected.

## Configuration

```jsonc
"ProjectCleaner": {
  "Repositories": [ "C:\\Source\\MyRepo", "%USERPROFILE%\\source\\repos" ],
  "Folders": [ "bin", "obj", ".vs", ".idea" ],
  "Files": [],
  "OnlyNextToProjectFile": [ "bin", "obj" ],
  "ProjectFilePatterns": [ "*.csproj", "*.vbproj", "*.fsproj", "*.vcxproj", "*.sqlproj" ],
  "ExcludeFolders": [ ".git", "node_modules" ],
  "SkipGitTracked": true,
  "RemoveFolders": true,
  "WarnIfRunning": [ "devenv", "rider64", "MSBuild" ],
  "ShutdownBuildServers": false
}
```

| Option | Default | Meaning |
|---|---|---|
| `Repositories` | empty | folders for the menu and for `-Yes`. A single repository or a folder with many. `%VARIABLES%` allowed |
| `Folders` | `bin`, `obj`, `.vs`, `.idea` | folder names that are deleted. Wildcards `*` and `?` allowed, e.g. `TestResults`, `_ReSharper.Caches` |
| `Files` | empty | file names that are deleted, e.g. `*.suo`, `*.csproj.user`, `*.DotSettings.user` |
| `OnlyNextToProjectFile` | `bin`, `obj` | delete these folders only if a project file lies next to them. Empty list = always delete |
| `ProjectFilePatterns` | `*.csproj`, `*.vbproj`, `*.fsproj`, `*.vcxproj`, `*.sqlproj` | what counts as a project file |
| `ExcludeFolders` | `.git`, `node_modules` | folders that are not searched |
| `SkipGitTracked` | `true` | skip matches that contain versioned files. Needs `git` in PATH, otherwise runs without this check |
| `RemoveFolders` | `true` | remove the emptied folder itself. `false` = the empty folder stays |
| `WarnIfRunning` | `devenv`, `rider64`, `MSBuild` | warn before deleting if these processes are running |
| `ShutdownBuildServers` | `false` | run `dotnet build-server shutdown` before deleting (stops MSBuild nodes and VBCSCompiler) |

Names in `Folders`, `Files` and `ExcludeFolders` are **names only**, not paths: `bin` matches every folder named `bin`, no matter how deep.

Older configurations with the block `"ProjektCleaner"` (former German spelling) are converted automatically at the next start.

## Possible problems

| Situation | Effect |
|---|---|
| Visual Studio / Rider is running | warning before deleting. Locked files stay ("in use"), the folder is then not removed. Close the IDE and start again. |
| "in use" although the IDE is closed | MSBuild nodes or the compiler server keep running for a few minutes. Set `ShutdownBuildServers: true` or run `dotnet build-server shutdown`. |
| `bin`/`obj` is not found | there is no project file with a matching extension in the folder (e.g. `*.esproj`, `*.wapproj`, `*.shproj`). Add the extension to `ProjectFilePatterns`. |
| Entry in grey "contains version-controlled files (Git)" | the folder contains checked-in files, e.g. shared `.idea` settings or a checked-in `bin` with tools. Intended. |
| Folder is outside a Git repository | no Git check possible, the match is deleted normally. Check the list of matches first. |
| Folder remains after deleting | it contains a junction or symlink (never followed) or locked files. |
| `.idea` deleted, project broken in IntelliJ | `.idea` was the only project configuration. Remove `.idea` from `Folders` and import the project again. |
| `packages` in `Folders` | old NuGet `packages.config` projects download the packages again at the next build (internet needed). |
| Start folder is a system folder or a user profile | "Protected folder, will not be searched". Give a subfolder, e.g. `%USERPROFILE%\source\repos`. |
| Without admin rights | no difference, the tool does not need any. Folders the user has no access to are skipped. |

## Related articles

- [Configuration](configuration.md): rules of config.json (backslashes, comments)
- [Config editor](config-editor.md): edit the options above in the browser (`c` in the menu)
- [Temporary files](module-temp.md): empty fixed cache folders regularly, e.g. the NuGet HTTP cache
- [Usage](usage.md): CrapCleaner itself
