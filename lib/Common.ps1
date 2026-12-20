# ============================================================================
#  CrapCleaner - shared helper functions
#  Dot-sourced by CrapCleaner.ps1, ProjectCleaner.ps1, ConfigEditor.ps1 and
#  docs\build.ps1. Modules call these functions while they run.
# ============================================================================

# ------------------------------------------------------------- Localization --
# Texts of the scripts live in lang\<code>.psd1 (en = complete reference).
# Modules and option schemas carry their texts inline: T @{ en = '...'; de = '...' }.
# Note: the variables are read without "$script:" on purpose. Module files run in
# their own script scope and find the values through the caller chain.

$script:CCLangDir   = Join-Path (Split-Path -Parent $PSScriptRoot) 'lang'
$script:CCLanguages = @('en', 'de')

# "auto" (or anything unknown) = Windows display language if supported, else English.
function Resolve-Language {
    param([string]$Language)
    $l = "$Language".Trim().ToLower()
    if ($CCLanguages -contains $l) { return $l }
    $ui = (Get-UICulture).TwoLetterISOLanguageName
    if ($CCLanguages -contains $ui) { return $ui }
    return 'en'
}

# Loads the texts of a language. Keys missing in that language fall back to English.
function Set-Language {
    param([string]$Language = 'auto')
    $lang = Resolve-Language $Language
    if ($script:CCLanguage -eq $lang -and $script:CCStrings) { return }
    $strings = @{}
    foreach ($l in (@('en', $lang) | Select-Object -Unique)) {
        $file = Join-Path $CCLangDir "$l.psd1"
        if (-not (Test-Path -LiteralPath $file)) { continue }
        $data = Import-PowerShellDataFile -LiteralPath $file
        foreach ($k in $data.Keys) { $strings[$k] = $data[$k] }
    }
    $script:CCStrings  = $strings
    $script:CCLanguage = $lang
}

# Sets the language from the "General.Language" option of a loaded configuration.
function Set-ConfigLanguage {
    param($Config)
    Set-Language "$(Get-Option (Get-Option $Config 'General' $null) 'Language' 'auto')"
}

function Get-Language { $CCLanguage }

# Localized text. $Key is a key from lang\*.psd1 or a hashtable @{ en = '...'; de = '...' }.
# Further arguments fill the placeholders {0}, {1}, ...
function T {
    param($Key)
    if ($Key -is [hashtable]) {
        $s = $Key[$CCLanguage]
        if ($null -eq $s) { $s = $Key['en'] }
    } else {
        $s = $CCStrings["$Key"]
        if ($null -eq $s) { $s = "$Key" }
    }
    if ($args.Count) { return ($s -f $args) }
    return $s
}

# ------------------------------------------------------------------ General --

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    (New-Object Security.Principal.WindowsPrincipal $id).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Format-Size {
    param([double]$Bytes)
    if ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    if ($Bytes -ge 1MB) { return '{0:N1} MB' -f ($Bytes / 1MB) }
    if ($Bytes -ge 1KB) { return '{0:N0} KB' -f ($Bytes / 1KB) }
    return '{0:N0} B' -f $Bytes
}

function Format-ExitCode {
    param($Code)
    if ($Code -eq 0) { return 'OK' }
    return "ExitCode $Code"
}

function Get-FreeSpace {
    (New-Object System.IO.DriveInfo $env:SystemDrive).AvailableFreeSpace
}

# All real user profiles (no system profiles). Without admin rights only your own.
function Get-UserProfilePaths {
    if ($script:CachedProfilePaths) { return $script:CachedProfilePaths }
    $paths = @($env:USERPROFILE)
    if (Test-IsAdmin) {
        try {
            $paths = @(Get-CimInstance -ClassName Win32_UserProfile -ErrorAction Stop |
                Where-Object { -not $_.Special -and $_.LocalPath -and (Test-Path -LiteralPath $_.LocalPath) } |
                ForEach-Object { $_.LocalPath })
        } catch { }
    }
    $script:CachedProfilePaths = $paths
    return $paths
}

# ------------------------------------------------------------ Configuration --

# Creates config.json from the template config.default.json if it is missing.
# config.json belongs to the device and is not in the Git repository; the template is.
# Also updates older files: block "ProjektCleaner" -> "ProjectCleaner".
# Returns $true if the file was created.
function Initialize-ConfigFile {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        $default = Join-Path (Split-Path -Parent $Path) 'config.default.json'
        if (-not (Test-Path -LiteralPath $default)) { throw (T 'config.noTemplate' $Path $default) }
        Copy-Item -LiteralPath $default -Destination $Path -ErrorAction Stop
        Write-Host "  $(T 'config.created')" -ForegroundColor Yellow
        return $true
    }
    $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    if ($text -match '"ProjektCleaner"\s*:' -and $text -notmatch '"ProjectCleaner"\s*:') {
        $new = [regex]::Replace($text, '"ProjektCleaner"(\s*:)', '"ProjectCleaner"$1')
        [IO.File]::WriteAllText($Path, $new, (New-Object Text.UTF8Encoding $false))
        Write-Host "  $(T 'config.migrated')" -ForegroundColor Yellow
    }
    return $false
}

# Reads JSON with comments (// and /* */) and trailing commas.
# Windows PowerShell 5.1 cannot do that with ConvertFrom-Json alone.
# (The config editor writes plain JSON; older files with comments stay readable.)
function Read-JsonConfig {
    param([Parameter(Mandatory)][string]$Path)
    $text = [IO.File]::ReadAllText($Path, [Text.Encoding]::UTF8)
    (ConvertTo-PlainJson $text) | ConvertFrom-Json
}

# Removes comments and trailing commas and returns plain JSON text.
# Throws a message with line number for a single backslash inside a string.
function ConvertTo-PlainJson {
    param([Parameter(Mandatory)][AllowEmptyString()][string]$Text)
    $text = $Text

    # Most common mistake: a single backslash in a path ("C:\Temp" instead of "C:\\Temp").
    # Report it with a line number first - ConvertFrom-Json only names a character
    # position in the text without comments.
    foreach ($m in [regex]::Matches($text, '"(?:\\.|[^"\\\r\n])*"|//[^\r\n]*|/\*[\s\S]*?\*/')) {
        if ($m.Value[0] -ne '"') { continue }
        # Read escapes pairwise from the left so that "\\" counts as one
        $bad = @([regex]::Matches($m.Value, '\\(u[0-9a-fA-F]{4}|.)') | Where-Object { $_.Groups[1].Value -cnotmatch '^(["\\/bfnrt]|u[0-9a-fA-F]{4})$' })
        if ($bad.Count) {
            $line = ([regex]::Matches($text.Substring(0, $m.Index), "`n")).Count + 1
            throw (T 'config.backslash' $line $m.Value)
        }
    }

    # Strings stay untouched (group 1), everything else that matches is removed
    $keepStrings = [Text.RegularExpressions.MatchEvaluator] {
        param($m) if ($m.Groups[1].Success) { $m.Groups[1].Value } else { '' }
    }
    $text = [regex]::Replace($text, '("(?:\\.|[^"\\])*")|//[^\r\n]*|/\*[\s\S]*?\*/', $keepStrings)
    [regex]::Replace($text, '("(?:\\.|[^"\\])*")|,(?=\s*[}\]])', $keepStrings)
}

# Ring buffer for logs and backups: of the files in $Path matching $Filter, keeps only the
# $MaxCount newest (0 = unlimited) and also deletes all older than $MaxAgeDays days
# (0 = no age limit). "Newest" goes by the name (it contains date and time).
function Remove-OldFiles {
    param([Parameter(Mandatory)][string]$Path, [Parameter(Mandatory)][string]$Filter, [int]$MaxAgeDays = 0, [int]$MaxCount = 0)
    if (-not [IO.Directory]::Exists($Path)) { return }
    $files  = @(Get-ChildItem -LiteralPath $Path -Filter $Filter -File -ErrorAction SilentlyContinue | Sort-Object Name -Descending)
    $cutoff = (Get-Date).AddDays(-$MaxAgeDays)
    for ($i = 0; $i -lt $files.Count; $i++) {
        $tooMany = $MaxCount -gt 0 -and $i -ge $MaxCount
        $tooOld  = $MaxAgeDays -gt 0 -and $files[$i].LastWriteTime -lt $cutoff
        if ($tooMany -or $tooOld) { try { $files[$i].Delete() } catch { } }
    }
}

# Cleans up logs\ (General.LogRetentionDays and General.MaxLogFiles, counted per tool).
function Invoke-LogCleanup {
    param([Parameter(Mandatory)][string]$LogDir, $General)
    $days  = [int](Get-Option $General 'LogRetentionDays' 30)
    $count = [int](Get-Option $General 'MaxLogFiles' 50)
    foreach ($f in 'CrapCleaner_*.log', 'ProjectCleaner_*.log') {
        Remove-OldFiles -Path $LogDir -Filter $f -MaxAgeDays $days -MaxCount $count
    }
}

# Starts the config editor (browser) in the same console window and waits until it ends.
# Returns $null or an error message.
function Invoke-ConfigEditor {
    param([Parameter(Mandatory)][string]$Root)
    $script = Join-Path $Root 'ConfigEditor.ps1'
    if (-not (Test-Path -LiteralPath $script)) { return (T 'editor.notFound' $script) }
    try {
        $p = Start-Process -FilePath 'powershell.exe' -NoNewWindow -Wait -PassThru -ErrorAction Stop `
            -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$script`"")
        if ($p.ExitCode -ne 0) { return (T 'editor.exitCode' $p.ExitCode) }
        return $null
    } catch {
        return (T 'editor.startFailed' $_.Exception.Message)
    }
}

# Reads an option from a (JSON) object; if it is missing, $Default applies.
# Note: wrap lists in @( ) when calling.
function Get-Option {
    param($Object, [string]$Name, $Default)
    if ($null -ne $Object -and $Object -isnot [string] -and
        $Object.PSObject.Properties[$Name] -and $null -ne $Object.$Name) {
        return $Object.$Name
    }
    return $Default
}

# Resolves a path from the configuration: %VARIABLES%, {USER} (every profile)
# and wildcards * ? for folder names. Returns objects with Path and Suffix (for the label).
function Expand-CleanPath {
    param([Parameter(Mandatory)][string]$Path)
    $p = [Environment]::ExpandEnvironmentVariables($Path)

    $bases = if ($p -match '(?i)\{USER\}') {
        foreach ($u in Get-UserProfilePaths) {
            [pscustomobject]@{ Path = [regex]::Replace($p, '(?i)\{USER\}', $u.Replace('$', '$$')); Suffix = Split-Path $u -Leaf }
        }
    } else {
        [pscustomobject]@{ Path = $p; Suffix = '' }
    }

    foreach ($b in $bases) {
        if ($b.Path -match '[\*\?]') {
            foreach ($d in Get-Item -Path $b.Path -Force -ErrorAction SilentlyContinue | Where-Object { $_.PSIsContainer }) {
                $s = (@($b.Suffix, $d.Name) | Where-Object { $_ }) -join ', '
                [pscustomobject]@{ Path = $d.FullName; Suffix = $s }
            }
        } else {
            $b
        }
    }
}

# $true if a path must never be emptied (drive root, system folders,
# user profiles with their important subfolders).
function Test-ProtectedPath {
    param([string]$Path)
    try { $full = [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { return $true }
    if ($full -match '^[A-Za-z]:$' -or $full -match '^\\\\[^\\]+\\[^\\]+$') { return $true }

    $protected = New-Object System.Collections.Generic.List[string]
    foreach ($p in @($env:windir, "$env:windir\System32", "$env:windir\SysWOW64", "$env:windir\WinSxS",
                     $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData,
                     (Split-Path $env:USERPROFILE -Parent))) {
        if ($p) { $protected.Add($p.TrimEnd('\')) }
    }
    $profileSubs = '', 'AppData', 'AppData\Local', 'AppData\Roaming', 'AppData\LocalLow', 'Desktop', 'Documents',
                   'Downloads', 'Pictures', 'Videos', 'Music', 'OneDrive', 'Favorites', 'Contacts', 'Saved Games'
    foreach ($u in @(Get-UserProfilePaths) + $env:USERPROFILE) {
        foreach ($s in $profileSubs) { $protected.Add((Join-Path $u $s).TrimEnd('\')) }
    }
    foreach ($p in $protected) {
        if ([string]::Equals($full, $p, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

# ------------------------------------------------------------------- Output --

function Write-Section {
    param([string]$Text)
    Write-Host ''
    Write-Host ('=' * 70) -ForegroundColor DarkCyan
    Write-Host " $Text" -ForegroundColor Cyan
    Write-Host ('=' * 70) -ForegroundColor DarkCyan
}

function Write-Info { param([string]$Text) Write-Host "  $Text" -ForegroundColor Gray }
function Write-Warn { param([string]$Text) Write-Host "  ! $Text" -ForegroundColor Yellow }

# Yes/no question. Accepts y/yes and j/ja for yes, n/no/nein for no, in every language.
function Read-YesNo {
    param([string]$Prompt, [bool]$Default = $false)
    $hint = if ($Default) { T 'yesno.defaultYes' } else { T 'yesno.defaultNo' }
    while ($true) {
        $a = "$(Read-Host "$Prompt $hint")".Trim().ToLower()
        if ($a -eq '') { return $Default }
        if ($a -in 'j', 'ja', 'y', 'yes') { return $true }
        if ($a -in 'n', 'nein', 'no') { return $false }
    }
}

# ------------------------------------------------------------------- Result --
# Every module returns one or more of these result lines.

function New-CleanupResult {
    param(
        [string]$Label,
        [long]$Bytes = 0,
        [int]$Files = 0,
        [int]$Failed = 0,
        [string]$Note = ''
    )
    [pscustomobject]@{
        PSTypeName = 'CrapCleaner.Result'
        Label      = $Label
        Bytes      = $Bytes
        Files      = $Files
        Failed     = $Failed
        Note       = $Note
    }
}

# Merges several results (e.g. several cache folders of one browser) into one line.
function Merge-CleanupResults {
    param([string]$Label, [object[]]$Results, [string]$Note = '')
    $r = @($Results | Where-Object { $_ })
    if ($r.Count -eq 0) { return }
    New-CleanupResult -Label $Label `
        -Bytes  ([long](($r | Measure-Object -Property Bytes  -Sum).Sum)) `
        -Files  ([int](($r  | Measure-Object -Property Files  -Sum).Sum)) `
        -Failed ([int](($r  | Measure-Object -Property Failed -Sum).Sum)) `
        -Note $Note
}

# --------------------------------------------------------------- File system --

# Collects files below $Path. Deliberately follows NO junctions/symlinks
# (Remove-Item -Recurse in PowerShell 5.1 may otherwise delete the target as well!).
function Get-CleanupFiles {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string[]]$Pattern = @('*'),
        [int]$OlderThanHours = 0,
        [switch]$NoRecurse
    )
    $result = New-Object System.Collections.Generic.List[System.IO.FileInfo]
    if (-not [IO.Directory]::Exists($Path)) { return , $result }

    $cutoff = (Get-Date).AddHours(-$OlderThanHours)
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Path)

    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        try { $entries = (New-Object IO.DirectoryInfo $dir).GetFileSystemInfos() } catch { continue }
        foreach ($e in $entries) {
            if ($e.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
            if ($e -is [IO.DirectoryInfo]) {
                if (-not $NoRecurse) { $stack.Push($e.FullName) }
                continue
            }
            if ($OlderThanHours -gt 0 -and $e.LastWriteTime -gt $cutoff) { continue }
            foreach ($p in $Pattern) {
                if ($e.Name -like $p) { $result.Add($e); break }
            }
        }
    }
    return , $result
}

function Get-FilesSize {
    param($Files)
    if (-not $Files -or $Files.Count -eq 0) { return [long]0 }
    [long](($Files | Measure-Object -Property Length -Sum).Sum)
}

function Remove-CleanupFiles {
    param($Files)
    [long]$bytes = 0; $ok = 0; $fail = 0
    foreach ($f in $Files) {
        try {
            $len = $f.Length
            if ($f.Attributes -band [IO.FileAttributes]::ReadOnly) {
                $f.Attributes = $f.Attributes -bxor [IO.FileAttributes]::ReadOnly
            }
            $f.Delete()
            $bytes += $len; $ok++
        } catch {
            $fail++   # usually: file is in use -> skipped
        }
    }
    [pscustomobject]@{ Bytes = $bytes; Files = $ok; Failed = $fail }
}

# Removes empty subfolders (deepest first). The root folder itself stays,
# so that its permissions (ACLs) are kept.
function Remove-EmptyDirectories {
    param([string]$Root)
    $dirs = New-Object System.Collections.Generic.List[string]
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($Root)
    while ($stack.Count -gt 0) {
        $d = $stack.Pop()
        try { $subs = [IO.Directory]::GetDirectories($d) } catch { continue }
        foreach ($s in $subs) {
            try { $attr = [IO.File]::GetAttributes($s) } catch { continue }
            if ($attr -band [IO.FileAttributes]::ReparsePoint) { continue }
            $dirs.Add($s); $stack.Push($s)
        }
    }
    foreach ($d in ($dirs | Sort-Object -Property Length -Descending)) {
        try { [IO.Directory]::Delete($d, $false) } catch { }
    }
}

# Core function: analyze or delete the contents of a folder.
function Invoke-FolderCleanup {
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$Label,
        [string[]]$Pattern = @('*'),
        [int]$OlderThanHours = 0,
        [switch]$NoRecurse,
        [ValidateSet('Analyze', 'Clean')][string]$Mode = 'Analyze'
    )
    if (-not $Label) { $Label = $Path }
    if (-not [IO.Directory]::Exists($Path)) { return }

    $files = Get-CleanupFiles -Path $Path -Pattern $Pattern -OlderThanHours $OlderThanHours -NoRecurse:$NoRecurse

    if ($Mode -eq 'Analyze') {
        return New-CleanupResult -Label $Label -Bytes (Get-FilesSize $files) -Files $files.Count
    }

    $r = Remove-CleanupFiles $files
    if (-not $NoRecurse) { Remove-EmptyDirectories -Root $Path }
    New-CleanupResult -Label $Label -Bytes $r.Bytes -Files $r.Files -Failed $r.Failed
}

# -------------------------------------------------------- External programs --

# Starts a program in the same console window (output/progress visible)
# and returns only its exit code.
function Invoke-External {
    param([Parameter(Mandatory)][string]$FilePath, [string]$Arguments)
    Write-Host "  > $FilePath $Arguments" -ForegroundColor DarkGray
    $sp = @{ FilePath = $FilePath; NoNewWindow = $true; Wait = $true; PassThru = $true }
    if ($Arguments) { $sp.ArgumentList = $Arguments }
    try {
        $p = Start-Process @sp -ErrorAction Stop
        return $p.ExitCode
    } catch {
        Write-Warn (T 'external.startFailed' $FilePath $_.Exception.Message)
        return -1
    }
}

# Runs $Script and measures the space gained on the system drive.
function Invoke-WithSpaceDelta {
    param([string]$Label, [scriptblock]$Script)
    $spaceBefore = Get-FreeSpace
    $exitCode = & $Script | Select-Object -Last 1
    $spaceAfter = Get-FreeSpace
    $delta = [math]::Max([long]0, [long]($spaceAfter - $spaceBefore))
    $note = if ($exitCode -ne 0) { Format-ExitCode $exitCode } else { T 'result.spaceDelta' $env:SystemDrive }
    New-CleanupResult -Label $Label -Bytes $delta -Note $note
}

# Language for the messages until the configuration is loaded
Set-Language 'auto'
