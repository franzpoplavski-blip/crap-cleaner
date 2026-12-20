# Browser caches (Chrome, Edge, Brave, Firefox) - NO passwords, cookies or history
# Options (config.json -> Modules.browser): Browsers.{Chrome,Edge,Brave,Firefox}, SkipIfRunning
[pscustomobject]@{
    Id            = 'browser'
    Name          = T @{ en = 'Browser cache'; de = 'Browser-Cache' }
    Description   = T @{ en = 'Cache of Chrome, Edge, Brave, Firefox (no cookies/passwords/history)'; de = 'Cache von Chrome, Edge, Brave, Firefox (keine Cookies/Passwörter/Verlauf)' }
    RequiresAdmin = $false
    Default       = $true
    Warning       = $null
    Options       = @(
        @{ Name = 'Browsers'; Type = 'map'; Keys = @('Chrome', 'Edge', 'Brave', 'Firefox'); Default = $true; Label = (T @{ en = 'Clean these browsers'; de = 'Diese Browser bereinigen' }) }
        @{ Name = 'SkipIfRunning'; Type = 'bool'; Default = $true
           Label = (T @{ en = 'Skip a browser while it is running (recommended). Off = clean anyway, locked files are skipped'; de = 'Browser überspringen, solange er läuft (empfohlen). Aus = trotzdem bereinigen, gesperrte Dateien werden übersprungen' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)

        $enabled       = Get-Option $Opt 'Browsers' $null
        $skipIfRunning = [bool](Get-Option $Opt 'SkipIfRunning' $true)

        $browsers = @(
            @{ Name = 'Chrome';  Process = 'chrome';  Root = 'Google\Chrome\User Data';               Type = 'Chromium' }
            @{ Name = 'Edge';    Process = 'msedge';  Root = 'Microsoft\Edge\User Data';              Type = 'Chromium' }
            @{ Name = 'Brave';   Process = 'brave';   Root = 'BraveSoftware\Brave-Browser\User Data'; Type = 'Chromium' }
            @{ Name = 'Firefox'; Process = 'firefox'; Root = 'Mozilla\Firefox\Profiles';              Type = 'Firefox' }
        ) | Where-Object { Get-Option $enabled $_.Name $true }

        $chromiumProfileCaches = 'Cache', 'Code Cache', 'GPUCache', 'DawnGraphiteCache', 'DawnWebGPUCache'
        $chromiumGlobalCaches  = 'ShaderCache', 'GrShaderCache', 'GraphiteDawnCache'
        $firefoxCaches         = 'cache2', 'startupCache', 'thumbnails', 'jumpListCache'

        foreach ($userPath in Get-UserProfilePaths) {
            $user  = Split-Path $userPath -Leaf
            $local = Join-Path $userPath 'AppData\Local'

            foreach ($b in $browsers) {
                $root = Join-Path $local $b.Root
                if (-not (Test-Path -LiteralPath $root)) { continue }
                $label   = "$($b.Name) ($user)"
                $running = [bool](Get-Process -Name $b.Process -ErrorAction SilentlyContinue)

                if ($running -and $skipIfRunning -and $Mode -eq 'Clean') {
                    New-CleanupResult -Label $label -Note (T @{ en = 'skipped - browser is running, please close it'; de = 'übersprungen - Browser läuft, bitte schließen' })
                    continue
                }

                $paths = @()
                if ($b.Type -eq 'Chromium') {
                    foreach ($g in $chromiumGlobalCaches) { $paths += Join-Path $root $g }
                    # Profile folders are recognized by the file "Preferences" (Default, Profile 1, ...)
                    foreach ($prof in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
                        if (-not (Test-Path -LiteralPath (Join-Path $prof.FullName 'Preferences'))) { continue }
                        foreach ($c in $chromiumProfileCaches) { $paths += Join-Path $prof.FullName $c }
                    }
                } else {
                    foreach ($prof in Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue) {
                        foreach ($c in $firefoxCaches) { $paths += Join-Path $prof.FullName $c }
                    }
                }

                $results = foreach ($p in $paths) { Invoke-FolderCleanup -Path $p -Mode $Mode }
                $note = ''
                if ($running -and $skipIfRunning) { $note = T @{ en = 'browser is running - would be skipped when cleaning'; de = 'Browser läuft - würde bei Bereinigung übersprungen' } }
                elseif ($running) { $note = T @{ en = 'browser is running - locked files are skipped'; de = 'Browser läuft - gesperrte Dateien werden übersprungen' } }
                Merge-CleanupResults -Label $label -Results $results -Note $note
            }
        }
    }
}
