#requires -Version 5.1
<#
.SYNOPSIS
    Config editor - edit config.json in the browser.

.DESCRIPTION
    Starts a small web server (System.Net.HttpListener) on 127.0.0.1 only and opens
    the editing page in the default browser. No installation and no admin rights needed.
    - Access only with the random key from the URL (other web pages cannot change anything).
    - The browser is opened via explorer.exe and therefore always runs without admin rights,
      even if the editor was started from an admin window.
    - Before every save the old file is copied to backup\ (count: General.MaxBackups).
    - Saves plain JSON without comments; the help is in the wiki (docs\).
    - Language of page and messages: General.Language (auto, en, de).
    - End: "Done" in the browser, closing the tab, or Enter/q in this window.

.PARAMETER NoBrowser
    Do not open the browser, only show the address (for testing).

.PARAMETER Port
    Fixed port (default: a free port).

.PARAMETER Token
    Fixed access key (default: random; for testing only).

.EXAMPLE
    .\ConfigEditor.ps1
#>
[CmdletBinding()]
param(
    [switch]$NoBrowser,
    [int]$Port = 0,
    [string]$Token
)

$ErrorActionPreference = 'Stop'
$Root       = $PSScriptRoot
$ConfigPath = Join-Path $Root 'config.json'
$BackupDir  = Join-Path $Root 'backup'
. (Join-Path $Root 'lib\Common.ps1')
. (Join-Path $Root 'lib\ConfigSchema.ps1')
Initialize-ConfigFile -Path $ConfigPath | Out-Null
try { Set-ConfigLanguage (Read-JsonConfig -Path $ConfigPath) } catch { }   # invalid file: the page shows the error

$Utf8NoBom = New-Object Text.UTF8Encoding $false
$StaticRoots = @{
    'editor' = Join-Path $Root 'editor'
    'docs'   = Join-Path $Root 'docs'
}
$MimeTypes = @{
    '.html' = 'text/html; charset=utf-8'; '.css' = 'text/css; charset=utf-8'
    '.js'   = 'application/javascript; charset=utf-8'; '.json' = 'application/json; charset=utf-8'
    '.svg'  = 'image/svg+xml'; '.png' = 'image/png'; '.ico' = 'image/x-icon'
}

# ================================================================= Functions ==

function Get-FileStamp {
    if (-not (Test-Path -LiteralPath $ConfigPath)) { return '' }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($ConfigPath))).Replace('-', '') }
    finally { $sha.Dispose() }
}

# Texts of the page: all keys "ed.*" of the current language, without the prefix.
function Get-EditorTexts {
    $ui = @{}
    foreach ($k in $CCStrings.Keys) { if ($k.StartsWith('ed.')) { $ui[$k.Substring(3)] = $CCStrings[$k] } }
    $ui
}

function Send-Response {
    param($Ctx, [int]$Status = 200, [string]$Type = 'application/json; charset=utf-8', [byte[]]$Bytes)
    $res = $Ctx.Response
    try {
        $res.StatusCode = $Status
        $res.ContentType = $Type
        $res.Headers['Cache-Control'] = 'no-store'
        $res.Headers['X-Content-Type-Options'] = 'nosniff'
        if ($Bytes) { $res.ContentLength64 = $Bytes.Length; $res.OutputStream.Write($Bytes, 0, $Bytes.Length) }
    } catch { } finally { try { $res.Close() } catch { } }
}

function Send-Json {
    param($Ctx, $Object, [int]$Status = 200)
    $json = ConvertTo-Json -InputObject $Object -Depth 12 -Compress
    Send-Response -Ctx $Ctx -Status $Status -Bytes $Utf8NoBom.GetBytes($json)
}

function Send-NotFound {
    param($Ctx)
    Send-Response $Ctx 404 'text/plain; charset=utf-8' ($Utf8NoBom.GetBytes((T 'ce.notFound')))
}

function Read-Body {
    param($Req)
    $sr = New-Object IO.StreamReader($Req.InputStream, [Text.Encoding]::UTF8)
    try { $sr.ReadToEnd() } finally { $sr.Dispose() }
}

function Send-StaticFile {
    param($Ctx, [string]$UrlPath)
    $rel = [Uri]::UnescapeDataString($UrlPath.TrimStart('/'))
    if ($rel -eq '' -or $rel -eq 'index.html') { $rel = 'editor/index.html' }
    $parts = $rel -split '/', 2
    $base = $StaticRoots[$parts[0]]
    if (-not $base -or $parts.Count -lt 2 -or -not $parts[1]) { Send-NotFound $Ctx; return }
    $baseFull = [IO.Path]::GetFullPath($base).TrimEnd('\') + '\'
    try { $full = [IO.Path]::GetFullPath((Join-Path $base ($parts[1] -replace '/', '\'))) } catch { $full = '' }
    $ext = [IO.Path]::GetExtension($full).ToLower()
    if (-not $full.StartsWith($baseFull, [StringComparison]::OrdinalIgnoreCase) -or -not $MimeTypes.ContainsKey($ext) -or
        -not [IO.File]::Exists($full)) {
        Send-NotFound $Ctx; return
    }
    Send-Response -Ctx $Ctx -Type $MimeTypes[$ext] -Bytes ([IO.File]::ReadAllBytes($full))
}

function Get-EditorState {
    $state = [ordered]@{
        lang = Get-Language; ui = Get-EditorTexts
        configPath = $ConfigPath; backupDir = $BackupDir
        stamp = Get-FileStamp; configText = ''; hasComments = $false; error = ''
        schema = Get-ConfigSchema -Root $Root
    }
    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        $state.configText = '{}'
        $state.error = T 'ce.missing'
        return $state
    }
    $raw = [IO.File]::ReadAllText($ConfigPath, [Text.Encoding]::UTF8)
    try {
        $plain = ConvertTo-PlainJson $raw
        $null = $plain | ConvertFrom-Json
        $state.configText = $plain
        $state.hasComments = ([regex]::Replace($raw, '\s', '') -ne [regex]::Replace($plain, '\s', ''))
    } catch {
        $state.error = T 'ce.invalid' $_.Exception.Message
    }
    $state
}

# Copies the previous file to backup\ and keeps only the $MaxCount newest (0 = all).
function Save-ConfigBackup {
    param([int]$MaxCount = 20)
    if (-not (Test-Path -LiteralPath $ConfigPath)) { return '' }
    New-Item -ItemType Directory -Path $BackupDir -Force | Out-Null
    $target = Join-Path $BackupDir ('config_{0:yyyyMMdd_HHmmss}.json' -f (Get-Date))
    Copy-Item -LiteralPath $ConfigPath -Destination $target -Force
    Remove-OldFiles -Path $BackupDir -Filter 'config_*.json' -MaxCount $MaxCount
    return $target
}

function Invoke-Save {
    param($Ctx)
    try { $req = (Read-Body $Ctx.Request) | ConvertFrom-Json } catch { Send-Json $Ctx @{ error = (T 'ce.badRequest') } 400; return }
    if ("$($req.stamp)" -ne (Get-FileStamp)) {
        Send-Json $Ctx @{ error = 'changed'; message = (T 'ce.changed') } 409
        return
    }
    $text = "$($req.configText)"
    try { $data = $text | ConvertFrom-Json } catch { Send-Json $Ctx @{ error = (T 'ce.notJson' $_.Exception.Message) } 400; return }
    if ($data -isnot [System.Management.Automation.PSCustomObject]) { Send-Json $Ctx @{ error = (T 'ce.notObject') } 400; return }

    $check = Test-ConfigData -Data $data -Schema (Get-ConfigSchema -Root $Root)
    if ($check.Errors.Count) { Send-Json $Ctx @{ error = 'invalid'; errors = $check.Errors; warnings = $check.Warnings } 422; return }

    try {
        $backup = Save-ConfigBackup -MaxCount ([int](Get-Option (Get-Option $data 'General' $null) 'MaxBackups' 20))
        $text = ($text -replace "`r?`n", "`r`n").TrimEnd() + "`r`n"
        [IO.File]::WriteAllText($ConfigPath, $text, $Utf8NoBom)
    } catch {
        Send-Json $Ctx @{ error = (T 'ce.saveFailed' $_.Exception.Message) } 500; return
    }
    Set-ConfigLanguage $data   # the page reloads itself if the language changed
    Write-Info (T 'ce.saved' (Get-Date -Format 'HH:mm:ss'))
    Send-Json $Ctx @{ ok = $true; stamp = Get-FileStamp; backup = $backup; warnings = $check.Warnings; lang = Get-Language }
}

function Test-StopKey {
    if (-not $script:ConsoleKeys) { return $false }
    try {
        while ([Console]::KeyAvailable) {
            $k = [Console]::ReadKey($true)
            if ($k.Key -in 'Enter', 'Escape', 'Q') { return $true }
        }
    } catch { $script:ConsoleKeys = $false }
    return $false
}

# ===================================================================== Main ===

if (-not $Token) { $Token = [guid]::NewGuid().ToString('N') }
if ($Port -le 0) {
    $tcp = New-Object Net.Sockets.TcpListener ([Net.IPAddress]::Loopback, 0)
    $tcp.Start(); $Port = $tcp.LocalEndpoint.Port; $tcp.Stop()
}

$listener = New-Object Net.HttpListener
$listener.Prefixes.Add("http://127.0.0.1:$Port/")
try { $listener.Start() } catch {
    Write-Host ('  ' + (T 'ce.serverFailed' $_.Exception.Message)) -ForegroundColor Red
    exit 1
}

$url = "http://127.0.0.1:$Port/?t=$Token"
Write-Section (T 'ce.title')
Write-Info (T 'ce.editing' $ConfigPath)
Write-Info (T 'ce.inBrowser' $url)
Write-Host ''
Write-Host ('  ' + (T 'ce.howToStop')) -ForegroundColor Cyan
if (-not $NoBrowser) {
    # explorer.exe passes the address to the default browser, always without admin rights
    try { Start-Process -FilePath 'explorer.exe' -ArgumentList "`"$url`"" } catch { Write-Warn (T 'ce.browserFailed') }
}

$script:ConsoleKeys = $true
$lastSeen  = $null      # last contact of the page
$closingAt = $null      # page reported "closing"
$stop      = $false

try {
    while (-not $stop) {
        $async = $listener.BeginGetContext($null, $null)
        while (-not $async.AsyncWaitHandle.WaitOne(250)) {
            if (Test-StopKey) { $stop = $true; break }
            # Tab closed (no reload within 4 s)
            if ($closingAt -and ((Get-Date) - $closingAt).TotalSeconds -gt 4) { Write-Info (T 'ce.tabClosed'); $stop = $true; break }
            # Page does not report any more (background tabs report at most once a minute)
            if ($lastSeen -and ((Get-Date) - $lastSeen).TotalMinutes -gt 10) { Write-Info (T 'ce.noContact'); $stop = $true; break }
        }
        if ($stop) { break }
        try { $ctx = $listener.EndGetContext($async) } catch { continue }

        try {
            $req  = $ctx.Request
            $path = $req.Url.AbsolutePath
            if (-not $path.StartsWith('/api/')) {
                if ($req.HttpMethod -ne 'GET') { Send-Response $ctx 405; continue }
                Send-StaticFile $ctx $path
                continue
            }

            $given = $req.Headers['X-Token']
            if (-not $given) { $given = $req.QueryString['t'] }
            if ($given -ne $Token) { Send-Json $ctx @{ error = (T 'ce.denied') } 403; continue }
            $lastSeen = Get-Date
            $closingAt = $null

            switch ("$($req.HttpMethod) $path") {
                'GET /api/state'    { Send-Json $ctx (Get-EditorState); break }
                'POST /api/save'    { Invoke-Save $ctx; break }
                'POST /api/ping'    { Send-Json $ctx @{ ok = $true }; break }
                'POST /api/closing' { $closingAt = Get-Date; Send-Json $ctx @{ ok = $true }; break }
                'POST /api/exit'    { Send-Json $ctx @{ ok = $true }; $stop = $true; break }
                default             { Send-Json $ctx @{ error = (T 'ce.unknownRequest') } 404 }
            }
        } catch {
            Write-Warn (T 'ce.requestError' $ctx.Request.Url.AbsolutePath $_.Exception.Message)
            Send-Json $ctx @{ error = (T 'ce.internal' $_.Exception.Message) } 500
        }
    }
} finally {
    try { $listener.Stop(); $listener.Close() } catch { }
}
Write-Info (T 'ce.ended')
exit 0
