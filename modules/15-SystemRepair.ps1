# Check and repair system files (DISM + SFC)
# The order matters: DISM first repairs the component store,
# then SFC can restore broken system files from it.
# Options (config.json -> Modules.repair): RunDism, RunSfc, DismSource, DismLimitAccess
[pscustomobject]@{
    Id            = 'repair'
    Name          = T @{ en = 'Repair system files'; de = 'Systemdateien reparieren' }
    Description   = T @{ en = 'DISM /RestoreHealth, then sfc /scannow'; de = 'DISM /RestoreHealth, danach sfc /scannow' }
    RequiresAdmin = $true
    Default       = $false
    Warning       = T @{ en = 'Takes 10-60 minutes depending on the system.'; de = 'Dauert je nach System 10-60 Minuten.' }
    Options       = @(
        @{ Name = 'RunDism';         Type = 'bool';   Default = $true;  Label = (T @{ en = 'Run DISM /Online /Cleanup-Image /RestoreHealth'; de = 'DISM /Online /Cleanup-Image /RestoreHealth ausführen' }) }
        @{ Name = 'RunSfc';          Type = 'bool';   Default = $true;  Label = (T @{ en = 'Run sfc /scannow (always after DISM)'; de = 'sfc /scannow ausführen (läuft immer nach DISM)' }) }
        @{ Name = 'DismSource';      Type = 'string'; Default = '';     Label = (T @{ en = 'Own repair source instead of Windows Update, e.g. wim:D:\sources\install.wim:1'; de = 'Eigene Reparaturquelle statt Windows Update, z. B. wim:D:\sources\install.wim:1' }) }
        @{ Name = 'DismLimitAccess'; Type = 'bool';   Default = $false; Label = (T @{ en = 'Do not use Windows Update as a source (/LimitAccess, only useful with DismSource)'; de = 'Windows Update nicht als Quelle nutzen (/LimitAccess, nur mit DismSource sinnvoll)' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        if ($Mode -eq 'Analyze') {
            $code = Invoke-External -FilePath 'dism.exe' -Arguments '/Online /Cleanup-Image /CheckHealth'
            return New-CleanupResult -Label (T @{ en = 'DISM CheckHealth (quick test)'; de = 'DISM CheckHealth (Schnelltest)' }) -Note (Format-ExitCode $code)
        }

        if (Get-Option $Opt 'RunDism' $true) {
            $dismArgs = '/Online /Cleanup-Image /RestoreHealth'
            $source = "$(Get-Option $Opt 'DismSource' '')".Trim()
            if ($source) { $dismArgs += " /Source:$source" }
            if (Get-Option $Opt 'DismLimitAccess' $false) { $dismArgs += ' /LimitAccess' }
            $code = Invoke-External -FilePath 'dism.exe' -Arguments $dismArgs
            New-CleanupResult -Label 'DISM RestoreHealth' -Note (Format-ExitCode $code)
        }

        if (Get-Option $Opt 'RunSfc' $true) {
            $code = Invoke-External -FilePath 'sfc.exe' -Arguments '/scannow'
            New-CleanupResult -Label 'sfc /scannow' -Note (Format-ExitCode $code)
        }
    }
}
