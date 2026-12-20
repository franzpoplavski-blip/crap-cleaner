#requires -Version 5.1
<#
.SYNOPSIS
    CrapCleaner - simplified system cleaner for the command line.

.DESCRIPTION
    Loads all modules from .\modules (order = file name) and the settings from
    .\config.json. Offers an interactive menu or a non-interactive call with
    parameters. Requests administrator rights via UAC when needed.
    Language of the output: General.Language in config.json (auto, en, de).

.PARAMETER Modules
    Module IDs (comma separated). Special values:
      "config"  = modules with "Enabled": true in config.json (alias: "default")
      "all"     = all modules
    Without -Modules the interactive menu starts.

.PARAMETER Analyze
    Analyze only - nothing is deleted.

.PARAMETER Yes
    No confirmation before cleaning (for scheduled tasks).

.PARAMETER List
    List the available modules.

.PARAMETER NoElevate
    Do not request administrator rights; modules that need them are skipped.

.EXAMPLE
    .\CrapCleaner.ps1
    .\CrapCleaner.ps1 -List
    .\CrapCleaner.ps1 -Modules temp,browser,dns -Analyze
    .\CrapCleaner.ps1 -Modules config -Yes
#>
[CmdletBinding()]
param(
    [string[]]$Modules,
    [switch]$Analyze,
    [switch]$Yes,
    [switch]$List,
    [switch]$NoElevate,
    [switch]$PauseAtEnd   # internal: keeps the window opened via UAC open
)

$ErrorActionPreference = 'Continue'
$Root       = $PSScriptRoot
$ConfigPath = Join-Path $Root 'config.json'
. (Join-Path $Root 'lib\Common.ps1')

if ($Modules) {
    # "-File" passes "a,b" as one string -> split it ourselves
    $Modules = @($Modules -split ',' | ForEach-Object { $_.Trim().ToLower() } | Where-Object { $_ })
}

$IsAdmin = Test-IsAdmin

# ------------------------------------------------------------ Self-elevation --
if (-not $IsAdmin -and -not $NoElevate -and -not $List) {
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$PSCommandPath`"")
    if ($Modules) { $argList += @('-Modules', ($Modules -join ','), '-PauseAtEnd') }
    if ($Analyze) { $argList += '-Analyze' }
    if ($Yes)     { $argList += '-Yes' }
    try {
        Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $argList -ErrorAction Stop | Out-Null
        exit 0
    } catch {
        Write-Warn (T 'cc.noAdmin')
        Start-Sleep -Seconds 2
    }
}

# ================================================================= Functions ==

function Import-CleanerConfig {
    Initialize-ConfigFile -Path $ConfigPath | Out-Null
    try { $cfg = Read-JsonConfig -Path $ConfigPath }
    catch { throw (T 'config.invalid' $_.Exception.Message) }
    Set-ConfigLanguage $cfg
    $cfg
}

function Import-CleanerModules {
    @(
        foreach ($file in (Get-ChildItem -Path (Join-Path $Root 'modules') -Filter '*.ps1' | Sort-Object Name)) {
            try {
                $m = & $file.FullName
                if ($m -and $m.Id -and $m.Action) { $m } else { Write-Warn (T 'cc.invalidModule' $file.Name) }
            } catch {
                Write-Warn (T 'cc.moduleLoadFailed' $file.Name $_.Exception.Message)
            }
        }
    )
}

function Get-ModuleOptions {
    param([string]$Id)
    Get-Option (Get-Option $Config 'Modules' $null) $Id $null
}

function Get-ModuleWarning {
    param($M)
    if ($M.Warning -is [scriptblock]) { return "$(& $M.Warning (Get-ModuleOptions $M.Id))" }
    return "$($M.Warning)"
}

function Test-ModuleAvailable { param($M) -not $M.RequiresAdmin -or $IsAdmin }

function Format-YesNo { param($Value) if ($Value) { T 'word.yes' } else { '-' } }

# Selection according to config.json ("Enabled"); if missing, the module default applies.
function Get-ConfigSelection {
    $sel = @{}
    foreach ($m in $AllModules) { $sel[$m.Id] = [bool](Get-Option (Get-ModuleOptions $m.Id) 'Enabled' $m.Default) }
    $sel
}

# Writes the selection back to config.json as "Enabled": true/false.
# Only these values are replaced in the text - formatting (and comments, if any) stay.
# "Enabled" must come before nested entries; the config editor always writes it first.
# Returns $null or an error message.
function Save-ModuleSelection {
    param([hashtable]$Selection)
    if (-not (Get-Option (Get-Option $Config 'General' $null) 'SaveSelection' $true)) { return $null }
    try {
        $text    = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
        $new     = $text
        $missing = @()
        foreach ($id in $Selection.Keys) {
            $val = if ($Selection[$id]) { 'true' } else { 'false' }
            $rx  = New-Object regex ('("' + [regex]::Escape($id) + '"\s*:\s*\{[^{}]*?"Enabled"\s*:\s*)(?:true|false)')
            if ($rx.IsMatch($new)) { $new = $rx.Replace($new, '${1}' + $val, 1) } else { $missing += $id }
        }
        if ($new -ne $text) { [IO.File]::WriteAllText($ConfigPath, $new, (New-Object Text.UTF8Encoding $false)) }
        if ($missing) { return (T 'cc.noEnabled' ($missing -join ', ')) }
        return $null
    } catch {
        return (T 'cc.saveSelectionFailed' $_.Exception.Message)
    }
}

function Write-ResultLine {
    param($R)
    $line = '    {0,-40} {1,11}' -f $R.Label, (Format-Size $R.Bytes)
    if ($R.Files) { $line += '  ' + (T 'result.files' $R.Files) }
    Write-Host $line -NoNewline
    if ($R.Failed) { Write-Host ('  ' + (T 'result.failed' $R.Failed)) -ForegroundColor Yellow -NoNewline }
    if ($R.Note)   { Write-Host "  - $($R.Note)" -ForegroundColor DarkGray -NoNewline }
    Write-Host ''
}

function Invoke-CleanerRun {
    param([object[]]$Selected, [ValidateSet('Analyze', 'Clean')][string]$Mode)

    $logFile = Join-Path $LogDir ('CrapCleaner_{0:yyyyMMdd_HHmmss}_{1}.log' -f (Get-Date), $Mode)
    try { Start-Transcript -Path $logFile -Force | Out-Null } catch { $logFile = $null }

    $title = if ($Mode -eq 'Analyze') { T 'cc.titleAnalyze' } else { T 'cc.titleClean' }
    Write-Section "CrapCleaner - $title"

    $summary = New-Object System.Collections.Generic.List[object]
    $i = 0
    foreach ($m in $Selected) {
        $i++
        Write-Host ''
        Write-Host ('[{0}/{1}] {2}' -f $i, $Selected.Count, $m.Name) -ForegroundColor Cyan

        if (-not (Test-ModuleAvailable $m)) {
            Write-Warn (T 'cc.skippedAdmin')
            $summary.Add([pscustomobject]@{ Name = $m.Name; Bytes = 0; Files = 0; Failed = 0; Seconds = 0; Note = (T 'cc.noteNoAdmin') })
            continue
        }

        $opt = Get-ModuleOptions $m.Id
        $sw  = [Diagnostics.Stopwatch]::StartNew()
        try {
            $results = @(& $m.Action $Mode $opt | Where-Object { $_ -and $_.PSObject.TypeNames -contains 'CrapCleaner.Result' })
        } catch {
            $results = @(New-CleanupResult -Label (T 'cc.error') -Note $_.Exception.Message)
        }
        $sw.Stop()

        if ($results.Count -eq 0) { Write-Info (T 'common.nothingFound') }
        foreach ($r in $results) { Write-ResultLine $r }

        $summary.Add([pscustomobject]@{
            Name    = $m.Name
            Bytes   = [long](($results | Measure-Object -Property Bytes  -Sum).Sum)
            Files   = [int](($results  | Measure-Object -Property Files  -Sum).Sum)
            Failed  = [int](($results  | Measure-Object -Property Failed -Sum).Sum)
            Seconds = [int]$sw.Elapsed.TotalSeconds
            Note    = ''
        })
    }

    # --- Summary ---
    Write-Section (T 'cc.summary')
    $filesWord = T 'word.files'
    foreach ($s in $summary) {
        $line = '  {0,-32} {1,11} {2,8} {3} {4,6}s' -f $s.Name, (Format-Size $s.Bytes), $s.Files, $filesWord, $s.Seconds
        if ($s.Note) { Write-Host "$line  ($($s.Note))" -ForegroundColor DarkYellow } else { Write-Host $line }
    }
    $total = [long](($summary | Measure-Object -Property Bytes -Sum).Sum)
    $verb  = if ($Mode -eq 'Analyze') { T 'cc.toFree' } else { T 'cc.freed' }
    Write-Host ('  ' + ('-' * 66)) -ForegroundColor DarkGray
    Write-Host ('  {0,-32} {1,11}' -f $verb, (Format-Size $total)) -ForegroundColor Green

    try { Stop-Transcript | Out-Null } catch { }
    if ($logFile) { Write-Info (T 'common.log' $logFile) }
    # Ring buffer: delete the oldest log after the new one if needed
    Invoke-LogCleanup -LogDir $LogDir -General (Get-Option $Config 'General' $null)
}

function Show-ModuleList {
    $sel = Get-ConfigSelection
    $fmt = '  {0,-12} {1,-30} {2,-8} {3,-9} {4}'
    Write-Host ''
    Write-Host ($fmt -f 'ID', (T 'list.name'), (T 'list.active'), (T 'list.default'), 'Admin') -ForegroundColor Cyan
    foreach ($m in $AllModules) {
        Write-Host ($fmt -f $m.Id, $m.Name, (Format-YesNo $sel[$m.Id]), (Format-YesNo $m.Default), (Format-YesNo $m.RequiresAdmin))
    }
    Write-Host ''
    Write-Host ('  ' + (T 'list.legend')) -ForegroundColor DarkGray
    Write-Host ''
}

function Resolve-ModuleSelection {
    param([string[]]$Ids)
    if ($Ids -contains 'all') { return $AllModules }
    if ($Ids -contains 'config' -or $Ids -contains 'default') {
        $sel = Get-ConfigSelection
        return @($AllModules | Where-Object { $sel[$_.Id] })
    }
    $unknown = @($Ids | Where-Object { $AllModules.Id -notcontains $_ })
    if ($unknown) {
        Write-Warn (T 'cc.unknownIds' ($unknown -join ', '))
        Show-ModuleList
        return $null
    }
    @($AllModules | Where-Object { $Ids -contains $_.Id })   # keep the module order
}

function Confirm-Clean {
    param([object[]]$Selected)
    Write-Host ''
    Write-Host ('  ' + (T 'cc.willRun')) -ForegroundColor Cyan
    foreach ($m in $Selected) {
        Write-Host "   - $($m.Name)"
        $w = Get-ModuleWarning $m
        if ($w) { Write-Warn "   $w" }
    }
    Write-Host ''
    Read-YesNo -Prompt ('  ' + (T 'cc.confirmClean')) -Default $false
}

function Get-ConsoleWidth {
    try { return [Math]::Max(80, $Host.UI.RawUI.WindowSize.Width) } catch { return 120 }
}

function Show-Menu {
    $sel = Get-ConfigSelection
    $msg = ''

    while ($true) {
        Clear-Host
        $status = if ($IsAdmin) { T 'menu.modeAdmin' } else { T 'menu.modeLimited' }
        Write-Host ''
        Write-Host '  CrapCleaner' -ForegroundColor Cyan -NoNewline
        Write-Host ('   ' + (T 'menu.status' $status $env:SystemDrive (Format-Size (Get-FreeSpace)))) -ForegroundColor DarkGray
        Write-Host ''

        $width = Get-ConsoleWidth
        for ($i = 0; $i -lt $AllModules.Count; $i++) {
            $m    = $AllModules[$i]
            $box  = if ($sel[$m.Id]) { '[x]' } else { '[ ]' }
            $mark = ' '; $color = 'White'
            if (-not (Test-ModuleAvailable $m)) { $mark = 'A'; $color = 'DarkGray' }
            elseif (Get-ModuleWarning $m)      { $mark = '!'; $color = 'Yellow' }
            $head = ' {0,3}  {1} {2} {3,-28}' -f ($i + 1), $box, $mark, $m.Name
            $desc = "$($m.Description)"
            $max  = $width - $head.Length - 3
            if ($desc.Length -gt $max) { $desc = $desc.Substring(0, [Math]::Max(0, $max - 3)) + '...' }
            Write-Host $head -ForegroundColor $color -NoNewline
            Write-Host " $desc" -ForegroundColor DarkGray
        }

        $saveHint = if (Get-Option (Get-Option $Config 'General' $null) 'SaveSelection' $true) { T 'menu.saveOn' } else { T 'menu.saveOff' }
        Write-Host ''
        Write-Host ('  ' + (T 'menu.legend' $saveHint)) -ForegroundColor DarkGray
        Write-Host ''
        Write-Host ('  ' + (T 'menu.keys1'))
        Write-Host ('  ' + (T 'menu.keys2')) -ForegroundColor Gray
        Write-Host ('  ' + (T 'menu.keys3')) -ForegroundColor Cyan
        if ($msg) { Write-Host ''; Write-Warn $msg; $msg = '' }
        Write-Host ''

        $in       = "$(Read-Host ('  ' + (T 'menu.prompt')))".Trim().ToLower()
        $selected = @($AllModules | Where-Object { $sel[$_.Id] })
        $changed  = $false

        switch -Regex ($in) {
            '^q$' { return }
            '^\*$' { foreach ($m in $AllModules) { $sel[$m.Id] = $true };  $changed = $true; break }
            '^0$'  { foreach ($m in $AllModules) { $sel[$m.Id] = $false }; $changed = $true; break }
            '^s$'  { foreach ($m in $AllModules) { $sel[$m.Id] = [bool]$m.Default }; $changed = $true; break }
            '^c$' {
                # Config editor in the browser; the menu waits until it ends and reloads afterwards
                Clear-Host
                $msg = Invoke-ConfigEditor -Root $Root
                try {
                    $script:Config     = Import-CleanerConfig
                    $script:AllModules = Import-CleanerModules
                    $sel = Get-ConfigSelection
                    if (-not $msg) { $msg = T 'menu.reloaded' }
                } catch { $msg = T 'menu.keepOld' $_.Exception.Message }
                break
            }
            '^n$' {
                try { Start-Process -FilePath 'notepad.exe' -ArgumentList "`"$ConfigPath`"" -ErrorAction Stop }
                catch { $msg = T 'menu.notepadFailed' $_.Exception.Message }
                if (-not $msg) { $msg = T 'menu.notepadHint' }
                break
            }
            '^r$' {
                try {
                    $script:Config     = Import-CleanerConfig
                    $script:AllModules = Import-CleanerModules
                    $sel = Get-ConfigSelection
                    $msg = T 'menu.jsonReloaded'
                } catch { $msg = T 'menu.keepOld' $_.Exception.Message }
                break
            }
            '^a$' {
                if (-not $selected) { $msg = T 'menu.noneSelected'; break }
                Invoke-CleanerRun -Selected $selected -Mode Analyze
                Read-Host ("`n  " + (T 'menu.backToMenu')) | Out-Null
                break
            }
            '^b$' {
                if (-not $selected) { $msg = T 'menu.noneSelected'; break }
                if (Confirm-Clean $selected) {
                    Invoke-CleanerRun -Selected $selected -Mode Clean
                    Read-Host ("`n  " + (T 'menu.backToMenu')) | Out-Null
                }
                break
            }
            '^i\s*(\d+)$' {
                $n = [int]$Matches[1]
                if ($n -lt 1 -or $n -gt $AllModules.Count) { $msg = T 'common.invalidNumber' $n; break }
                $m = $AllModules[$n - 1]
                Write-Section $m.Name
                Write-Info (T 'info.id' $m.Id)
                Write-Info (T 'info.description' $m.Description)
                Write-Info (T 'info.admin' $(if ($m.RequiresAdmin) { T 'word.yes' } else { T 'word.no' }))
                Write-Info (T 'info.default' $(if ($m.Default) { T 'word.active' } else { T 'word.inactive' }))
                $w = Get-ModuleWarning $m
                if ($w) { Write-Warn (T 'info.note' $w) }
                $opt = Get-ModuleOptions $m.Id
                if ($opt) {
                    Write-Host ''
                    Write-Info (T 'info.options')
                    foreach ($line in ($opt | ConvertTo-Json -Depth 5) -split "`r?`n") { Write-Host "    $line" -ForegroundColor DarkGray }
                }
                Read-Host ("`n  " + (T 'common.enterBack')) | Out-Null
                break
            }
            default {
                if ($in -eq '') { break }
                foreach ($tok in ($in -split '[\s,;]+' | Where-Object { $_ })) {
                    $nums = @()
                    if ($tok -match '^(\d+)-(\d+)$') { $nums = [int]$Matches[1]..[int]$Matches[2] }
                    elseif ($tok -match '^\d+$')     { $nums = @([int]$tok) }
                    else { $msg = T 'menu.unknownInput' $tok; continue }
                    foreach ($n in $nums) {
                        if ($n -lt 1 -or $n -gt $AllModules.Count) { $msg = T 'common.invalidNumber' $n; continue }
                        $m = $AllModules[$n - 1]
                        $sel[$m.Id] = -not $sel[$m.Id]
                        $changed = $true
                    }
                }
            }
        }

        if ($changed) {
            $err = Save-ModuleSelection $sel
            if ($err) { $msg = $err }
        }
    }
}

# ===================================================================== Main ===

try {
    $Config = Import-CleanerConfig
} catch {
    Write-Host ''
    Write-Host ('  ' + (T 'common.error' $_.Exception.Message)) -ForegroundColor Red
    if (-not $List) { Read-Host ("`n  " + (T 'common.enterQuit')) | Out-Null }
    exit 1
}
$AllModules = Import-CleanerModules

$LogDir = Join-Path $Root 'logs'
New-Item -ItemType Directory -Path $LogDir -Force | Out-Null
Invoke-LogCleanup -LogDir $LogDir -General (Get-Option $Config 'General' $null)

if ($List) { Show-ModuleList; return }

if ($Modules) {
    $selected = Resolve-ModuleSelection $Modules
    if ($selected) {
        $mode = if ($Analyze) { 'Analyze' } else { 'Clean' }
        if ($mode -eq 'Analyze' -or $Yes -or (Confirm-Clean $selected)) {
            Invoke-CleanerRun -Selected $selected -Mode $mode
        }
    }
    if ($PauseAtEnd) { Read-Host ("`n  " + (T 'common.enterQuit')) | Out-Null }
    return
}

Show-Menu
