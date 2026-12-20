#requires -Version 5.1
<#
.SYNOPSIS
    ProjectCleaner - deletes build output and IDE caches (bin, obj, .vs, .idea ...)
    in development repositories.

.DESCRIPTION
    Stand-alone companion tool to CrapCleaner (same lib\Common.ps1, same
    config.json, block "ProjectCleaner"). Searches the given folders recursively
    for the configured folder and file names, shows them with their size and deletes
    them after confirmation. Needs no administrator rights.

    Safety rules:
      - bin/obj (OnlyNextToProjectFile) only if a project file lies next to them
      - folders containing files under Git version control are skipped (SkipGitTracked)
      - .git, node_modules etc. (ExcludeFolders) are not searched
      - junctions/symlinks are never followed

.PARAMETER Path
    Repository folders (separate several with ";"). Without -Path: selection menu with
    the entries from config.json (ProjectCleaner.Repositories).

.PARAMETER Analyze
    Only show what would be deleted.

.PARAMETER Yes
    Delete without confirmation. Without -Path all repositories from config.json are cleaned.

.EXAMPLE
    .\ProjectCleaner.ps1
    .\ProjectCleaner.ps1 -Path "C:\Source\MyRepo" -Analyze
    .\ProjectCleaner.ps1 -Path "C:\Source\A;C:\Source\B" -Yes
    .\ProjectCleaner.ps1 -Yes
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string[]]$Path,
    [switch]$Analyze,
    [switch]$Yes,
    [switch]$PauseAtEnd   # set by Start-ProjectCleaner.bat: keep the window open after a single run
)

$ErrorActionPreference = 'Continue'
$Root       = $PSScriptRoot
$ConfigPath = Join-Path $Root 'config.json'
. (Join-Path $Root 'lib\Common.ps1')

if ($Path) {
    # "-File" passes "a;b" as one string -> split it ourselves
    $Path = @($Path -split ';' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ })
}

# ================================================================= Functions ==

function Import-ProjectConfig {
    Initialize-ConfigFile -Path $ConfigPath | Out-Null
    try { $cfg = Read-JsonConfig -Path $ConfigPath }
    catch { throw (T 'config.invalid' $_.Exception.Message) }
    Set-ConfigLanguage $cfg
    $o = Get-Option $cfg 'ProjectCleaner' $null
    [pscustomobject]@{
        General          = Get-Option $cfg 'General' $null
        Repositories     = @(Get-Option $o 'Repositories' @())
        Folders          = @(Get-Option $o 'Folders' @('bin', 'obj', '.vs', '.idea'))
        Files            = @(Get-Option $o 'Files' @())
        ProjectOnly      = @(Get-Option $o 'OnlyNextToProjectFile' @('bin', 'obj'))
        ProjectPatterns  = @(Get-Option $o 'ProjectFilePatterns' @('*.csproj', '*.vbproj', '*.fsproj', '*.vcxproj', '*.sqlproj'))
        Exclude          = @(Get-Option $o 'ExcludeFolders' @('.git', 'node_modules'))
        SkipGitTracked   = [bool](Get-Option $o 'SkipGitTracked' $true)
        RemoveFolders    = [bool](Get-Option $o 'RemoveFolders' $true)
        WarnIfRunning    = @(Get-Option $o 'WarnIfRunning' @('devenv', 'rider64', 'MSBuild'))
        ShutdownServers  = [bool](Get-Option $o 'ShutdownBuildServers' $false)
    }
}

function Test-NameLike {
    param([string]$Name, [string[]]$Patterns)
    foreach ($p in $Patterns) { if ($p -and $Name -like $p) { return $true } }
    return $false
}

# Checks the path of a repository. Returns the full path or $null (with a message).
function Resolve-RepoPath {
    param([string]$RepoPath)
    $p = [Environment]::ExpandEnvironmentVariables($RepoPath.Trim().Trim('"'))
    try { $full = [IO.Path]::GetFullPath($p).TrimEnd('\') } catch { Write-Warn (T 'pc.invalidPath' $RepoPath); return $null }
    if (-not [IO.Directory]::Exists($full)) { Write-Warn (T 'pc.notFound' $full); return $null }
    if (Test-ProtectedPath $full) { Write-Warn (T 'pc.protected' $full); return $null }
    return $full
}

# Finds all targets (folders and files) below $RepoRoot.
function Find-ProjectTargets {
    param([string]$RepoRoot, $Cfg)
    $found = New-Object System.Collections.Generic.List[object]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($RepoRoot)

    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        try { $entries = (New-Object IO.DirectoryInfo $dir).GetFileSystemInfos() } catch { continue }
        $hasProject = $null   # determined only when needed

        foreach ($e in $entries) {
            if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($e -is [IO.DirectoryInfo]) {
                if (Test-NameLike $e.Name $Cfg.Exclude) { continue }
                if (Test-NameLike $e.Name $Cfg.Folders) {
                    if (Test-NameLike $e.Name $Cfg.ProjectOnly) {
                        if ($null -eq $hasProject) {
                            $hasProject = $false
                            foreach ($x in $entries) {
                                if ($x -isnot [IO.DirectoryInfo] -and (Test-NameLike $x.Name $Cfg.ProjectPatterns)) { $hasProject = $true; break }
                            }
                        }
                        if (-not $hasProject) { $stack.Push($e.FullName); continue }
                    }
                    $found.Add([pscustomobject]@{ Type = 'Folder'; Path = $e.FullName; Parent = $dir; Name = $e.Name })
                    continue
                }
                $stack.Push($e.FullName)
            } elseif ($Cfg.Files.Count -gt 0 -and (Test-NameLike $e.Name $Cfg.Files)) {
                $found.Add([pscustomobject]@{ Type = 'File'; Path = $e.FullName; Parent = $dir; Name = $e.Name; Info = $e })
            }
        }
    }
    return , $found
}

# Returns the names from $Names under which Git knows versioned files in $Parent.
# If $Parent is not a Git repository (or Git is missing), nothing is returned.
function Get-GitTrackedNames {
    param([string]$Parent, [string[]]$Names)
    $tracked = @{}
    $out = & git --literal-pathspecs -C $Parent ls-files -- @($Names) 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $out) { return $tracked }
    foreach ($line in @($out)) {
        $first = ($line -split '/', 2)[0]
        foreach ($n in $Names) { if ([string]::Equals($first, $n, [StringComparison]::OrdinalIgnoreCase)) { $tracked[$n] = $true } }
    }
    return $tracked
}

# Determines size and Git status of all targets of a repository.
function Measure-ProjectTargets {
    param($Targets, $Cfg)
    $useGit = $Cfg.SkipGitTracked -and [bool](Get-Command git -ErrorAction SilentlyContinue)
    $gitByParent = @{}
    if ($useGit) {
        foreach ($g in ($Targets | Group-Object -Property Parent)) {
            $gitByParent[$g.Name] = Get-GitTrackedNames -Parent $g.Name -Names @($g.Group | ForEach-Object { $_.Name })
        }
    }
    foreach ($t in $Targets) {
        $skip = ''
        if ($useGit -and $gitByParent[$t.Parent].ContainsKey($t.Name)) { $skip = T 'pc.gitSkip' }
        if ($t.Type -eq 'Folder') {
            $files = Get-CleanupFiles -Path $t.Path
            $bytes = Get-FilesSize $files; $count = $files.Count
        } else {
            $bytes = $t.Info.Length; $count = 1
        }
        $t | Add-Member -NotePropertyName Bytes -NotePropertyValue ([long]$bytes) -Force
        $t | Add-Member -NotePropertyName Files -NotePropertyValue ([int]$count) -Force
        $t | Add-Member -NotePropertyName Skip  -NotePropertyValue $skip -Force
    }
}

function Write-TargetLine {
    param([string]$Rel, [long]$Bytes, [int]$Files, [int]$Failed = 0, [string]$Note = '', [string]$Color = 'White')
    $line = '    {0,-56} {1,11} {2,7} {3}' -f $Rel, (Format-Size $Bytes), $Files, (T 'word.files')
    Write-Host $line -ForegroundColor $Color -NoNewline
    if ($Failed) { Write-Host ('  ' + (T 'pc.inUse' $Failed)) -ForegroundColor Yellow -NoNewline }
    if ($Note)   { Write-Host "  - $Note" -ForegroundColor DarkGray -NoNewline }
    Write-Host ''
}

function Get-RelativePath {
    param([string]$Full, [string]$Base)
    if ($Full.StartsWith($Base + '\', [StringComparison]::OrdinalIgnoreCase)) { return $Full.Substring($Base.Length + 1) }
    return $Full
}

function Show-RunningIdes {
    param($Cfg)
    $names = @($Cfg.WarnIfRunning | Where-Object { $_ })
    if (-not $names) { return }
    $running = @(Get-Process -Name $names -ErrorAction SilentlyContinue | Select-Object -ExpandProperty ProcessName -Unique)
    if ($running) {
        Write-Warn (T 'pc.running' ($running -join ', '))
        Write-Warn (T 'pc.closeIde')
    }
}

# Complete run: search, show, delete (after confirmation).
function Invoke-ProjectRun {
    param([string[]]$Repos, $Cfg, [bool]$AnalyzeOnly, [bool]$NoConfirm)

    $logDir = Join-Path $Root 'logs'
    New-Item -ItemType Directory -Path $logDir -Force | Out-Null
    $mode    = if ($AnalyzeOnly) { 'Analyze' } else { 'Clean' }
    $logFile = Join-Path $logDir ('ProjectCleaner_{0:yyyyMMdd_HHmmss}_{1}.log' -f (Get-Date), $mode)
    try { Start-Transcript -Path $logFile -Force | Out-Null } catch { $logFile = $null }

    try {
        Write-Section (T 'pc.titleSearch')
        $plan = New-Object System.Collections.Generic.List[object]
        foreach ($r in $Repos) {
            $full = Resolve-RepoPath $r
            if (-not $full) { continue }
            Write-Host ''
            Write-Host "  $full" -ForegroundColor Cyan
            $targets = Find-ProjectTargets -RepoRoot $full -Cfg $Cfg
            if ($targets.Count -eq 0) { Write-Info ('  ' + (T 'common.nothingFound')); continue }
            Measure-ProjectTargets -Targets $targets -Cfg $Cfg
            foreach ($t in ($targets | Sort-Object Path)) {
                $rel = Get-RelativePath $t.Path $full
                if ($t.Type -eq 'Folder') { $rel += '\' }
                if ($t.Skip) { Write-TargetLine -Rel $rel -Bytes $t.Bytes -Files $t.Files -Note $t.Skip -Color DarkGray }
                else { Write-TargetLine -Rel $rel -Bytes $t.Bytes -Files $t.Files; $plan.Add([pscustomobject]@{ Repo = $full; Rel = $rel; Target = $t }) }
            }
        }

        $total = [long](($plan | ForEach-Object { $_.Target.Bytes } | Measure-Object -Sum).Sum)
        Write-Host ''
        Write-Host ('  ' + (T 'pc.entries' $plan.Count (Format-Size $total))) -ForegroundColor Green
        if ($plan.Count -eq 0 -or $AnalyzeOnly) { return }

        Write-Host ''
        Show-RunningIdes $Cfg
        if (-not $NoConfirm -and -not (Read-YesNo -Prompt ('  ' + (T 'pc.confirm')) -Default $false)) {
            Write-Info (T 'pc.cancelled')
            return
        }

        if ($Cfg.ShutdownServers -and (Get-Command dotnet -ErrorAction SilentlyContinue)) {
            Write-Info (T 'pc.shutdown')
            Invoke-External -FilePath 'dotnet' -Arguments 'build-server shutdown' | Out-Null
        }

        Write-Section (T 'pc.titleDelete')
        [long]$freed = 0; $nFiles = 0; $nFailed = 0; $repo = ''
        foreach ($p in $plan) {
            if ($p.Repo -ne $repo) { $repo = $p.Repo; Write-Host ''; Write-Host "  $repo" -ForegroundColor Cyan }
            $t = $p.Target
            if ($t.Type -eq 'Folder') {
                $res = Invoke-FolderCleanup -Path $t.Path -Label $p.Rel -Mode Clean
                if (-not $res) { continue }
                # Remove the empty folder itself (not recursive: fails if anything is left inside)
                if ($Cfg.RemoveFolders -and $res.Failed -eq 0) { try { [IO.Directory]::Delete($t.Path, $false) } catch { } }
            } else {
                $r   = Remove-CleanupFiles @($t.Info)
                $res = New-CleanupResult -Label $p.Rel -Bytes $r.Bytes -Files $r.Files -Failed $r.Failed
            }
            Write-TargetLine -Rel $p.Rel -Bytes $res.Bytes -Files $res.Files -Failed $res.Failed
            $freed += $res.Bytes; $nFiles += $res.Files; $nFailed += $res.Failed
        }
        Write-Host ''
        Write-Host ('  ' + (T 'pc.freed' (Format-Size $freed) $nFiles)) -ForegroundColor Green
        if ($nFailed) { Write-Warn (T 'pc.failedFiles' $nFailed) }
    } finally {
        try { Stop-Transcript | Out-Null } catch { }
        if ($logFile) { Write-Info (T 'common.log' $logFile) }
        # Ring buffer: delete the oldest log after the new one if needed
        Invoke-LogCleanup -LogDir $logDir -General $Cfg.General
    }
}

function Show-ProjectMenu {
    param([bool]$AnalyzeOnly)
    $msg = ''
    while ($true) {
        try { $cfg = Import-ProjectConfig } catch { $cfg = $null; $msg = $_.Exception.Message }
        Clear-Host
        Write-Host ''
        Write-Host '  ProjectCleaner' -ForegroundColor Cyan -NoNewline
        Write-Host ('   ' + (T 'pc.subtitle')) -ForegroundColor DarkGray
        Write-Host ''
        if ($cfg) {
            if ($cfg.Repositories.Count -eq 0) { Write-Info (T 'pc.noRepos') }
            for ($i = 0; $i -lt $cfg.Repositories.Count; $i++) {
                $p = [Environment]::ExpandEnvironmentVariables("$($cfg.Repositories[$i])")
                $ok = [IO.Directory]::Exists($p)
                $line = '  {0,3}  {1}' -f ($i + 1), $p
                if ($ok) { Write-Host $line } else { Write-Host "$line  $(T 'pc.missing')" -ForegroundColor DarkGray }
            }
            $folders = @($cfg.Folders | ForEach-Object { if (Test-NameLike $_ $cfg.ProjectOnly) { "$_*" } else { $_ } }) -join ', '
            Write-Host ''
            Write-Host ('  ' + (T 'pc.folders' $folders)) -ForegroundColor DarkGray
            if ($cfg.Files.Count) { Write-Host ('  ' + (T 'pc.files' ($cfg.Files -join ', '))) -ForegroundColor DarkGray }
            Write-Host ('  ' + (T 'pc.starNote')) -ForegroundColor DarkGray
        }
        Write-Host ''
        $hint = if ($AnalyzeOnly) { T 'pc.hintAnalyze' } else { T 'pc.hintClean' }
        Write-Host "  $hint" -ForegroundColor Cyan
        Write-Host ('  ' + (T 'pc.keys')) -ForegroundColor Gray
        if ($msg) { Write-Host ''; Write-Warn $msg; $msg = '' }
        Write-Host ''

        $in = "$(Read-Host ('  ' + (T 'menu.prompt')))".Trim()
        if ($in -eq 'q') { return }
        if ($in -eq 'c') {
            # Config editor in the browser; waits, then the file is reloaded at the top of the loop
            Clear-Host
            $msg = Invoke-ConfigEditor -Root $Root
            if (-not $msg) { $msg = T 'menu.reloaded' }
            continue
        }
        if ($in -eq 'n') {
            try { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$ConfigPath`"" -ErrorAction Stop; $msg = T 'pc.notepadHint' }
            catch { $msg = T 'menu.notepadFailed' $_.Exception.Message }
            continue
        }
        if (-not $cfg) { continue }

        $repos = @()
        if ($in -eq '') {
            if ($cfg.Repositories.Count -eq 0) { $msg = T 'pc.noReposConfigured'; continue }
            $repos = $cfg.Repositories
        } elseif ($in -match '^[\d\s,;\-]+$') {
            foreach ($tok in ($in -split '[\s,;]+' | Where-Object { $_ })) {
                $nums = @()
                if ($tok -match '^(\d+)-(\d+)$') { $nums = [int]$Matches[1]..[int]$Matches[2] }
                elseif ($tok -match '^\d+$')     { $nums = @([int]$tok) }
                foreach ($n in $nums) {
                    if ($n -lt 1 -or $n -gt $cfg.Repositories.Count) { $msg = T 'common.invalidNumber' $n; continue }
                    $repos += $cfg.Repositories[$n - 1]
                }
            }
            if (-not $repos) { if (-not $msg) { $msg = T 'pc.noValidSelection' }; continue }
        } else {
            $repos = @($in -split ';' | ForEach-Object { $_.Trim().Trim('"') } | Where-Object { $_ })
        }

        Invoke-ProjectRun -Repos $repos -Cfg $cfg -AnalyzeOnly $AnalyzeOnly -NoConfirm $false
        Read-Host ("`n  " + (T 'common.enterBack')) | Out-Null
    }
}

# ===================================================================== Main ===

try {
    $Cfg = Import-ProjectConfig
} catch {
    Write-Host ''
    Write-Host ('  ' + (T 'common.error' $_.Exception.Message)) -ForegroundColor Red
    if ($PauseAtEnd -or -not $Path) { Read-Host ("`n  " + (T 'common.enterQuit')) | Out-Null }
    exit 1
}

# Clean up old logs (same retention as CrapCleaner)
Invoke-LogCleanup -LogDir (Join-Path $Root 'logs') -General $Cfg.General

if ($Path -or $Yes) {
    $repos = if ($Path) { $Path } else { $Cfg.Repositories }
    if (-not $repos) {
        Write-Warn (T 'pc.noReposGiven')
        if ($PauseAtEnd) { Read-Host ("`n  " + (T 'common.enterQuit')) | Out-Null }
        exit 1
    }
    Invoke-ProjectRun -Repos $repos -Cfg $Cfg -AnalyzeOnly ([bool]$Analyze) -NoConfirm ([bool]$Yes)
    if ($PauseAtEnd) { Read-Host ("`n  " + (T 'common.enterQuit')) | Out-Null }
    return
}

Show-ProjectMenu -AnalyzeOnly ([bool]$Analyze)
