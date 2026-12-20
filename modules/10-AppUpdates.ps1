# Program updates via winget
# Options (config.json -> Modules.updates): Silent, IncludeUnknown, ExtraArguments
[pscustomobject]@{
    Id            = 'updates'
    Name          = T @{ en = 'Program updates (winget)'; de = 'Programm-Updates (winget)' }
    Description   = T @{ en = 'Updates installed programs with winget upgrade --all'; de = 'Aktualisiert installierte Programme mit winget upgrade --all' }
    RequiresAdmin = $false
    Default       = $false
    Warning       = T @{ en = 'Updates ALL programs. Define exceptions with: winget pin add <Id>'; de = 'Aktualisiert ALLE Programme. Ausnahmen festlegen mit: winget pin add <Id>' }
    Options       = @(
        @{ Name = 'Silent';         Type = 'bool';   Default = $false; Label = (T @{ en = 'Run installers without windows (--silent)'; de = 'Installer ohne Fenster ausführen (--silent)' }) }
        @{ Name = 'IncludeUnknown'; Type = 'bool';   Default = $false; Label = (T @{ en = 'Also update programs with an unknown version (--include-unknown)'; de = 'Auch Programme mit unbekannter Version aktualisieren (--include-unknown)' }) }
        @{ Name = 'ExtraArguments'; Type = 'string'; Default = '';     Label = (T @{ en = 'Further parameters for "winget upgrade", e.g. --scope machine'; de = 'Weitere Parameter für "winget upgrade", z. B. --scope machine' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
        if (-not $winget) {
            return New-CleanupResult -Label 'winget' -Note (T @{ en = 'winget not found (install App Installer from the Microsoft Store)'; de = 'winget nicht gefunden (App-Installer aus dem Microsoft Store installieren)' })
        }

        $common = '--accept-source-agreements'
        if (Get-Option $Opt 'IncludeUnknown' $false) { $common += ' --include-unknown' }

        if ($Mode -eq 'Analyze') {
            $code = Invoke-External -FilePath $winget.Source -Arguments "upgrade $common"
            return New-CleanupResult -Label (T @{ en = 'Available updates'; de = 'Verfügbare Updates' }) -Note (T @{ en = 'see list above ({0})'; de = 'siehe Liste oben ({0})' } (Format-ExitCode $code))
        }

        $wgArgs = "upgrade --all $common --accept-package-agreements"
        if (Get-Option $Opt 'Silent' $false) { $wgArgs += ' --silent' }
        $extra = "$(Get-Option $Opt 'ExtraArguments' '')".Trim()
        if ($extra) { $wgArgs += " $extra" }

        $code = Invoke-External -FilePath $winget.Source -Arguments $wgArgs
        New-CleanupResult -Label 'winget upgrade --all' -Note (Format-ExitCode $code)
    }
}
