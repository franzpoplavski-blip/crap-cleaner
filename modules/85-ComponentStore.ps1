# Clean up WinSxS / the component store
# Options (config.json -> Modules.winsxs): ResetBase
[pscustomobject]@{
    Id            = 'winsxs'
    Name          = T @{ en = 'WinSxS cleanup'; de = 'WinSxS-Bereinigung' }
    Description   = T @{ en = 'DISM /StartComponentCleanup (remove old update components)'; de = 'DISM /StartComponentCleanup (alte Update-Komponenten entfernen)' }
    RequiresAdmin = $true
    Default       = $true
    # Warning as a script block: evaluated with the current options every time it is shown
    Warning       = {
        param($Opt)
        if (Get-Option $Opt 'ResetBase' $false) { T @{ en = '/ResetBase is active: installed updates can NO LONGER be uninstalled afterwards!'; de = '/ResetBase ist aktiv: installierte Updates sind danach NICHT mehr deinstallierbar!' } }
    }
    Options       = @(
        @{ Name = 'ResetBase'; Type = 'bool'; Default = $false; Label = (T @{ en = 'Additionally /ResetBase: saves more space'; de = 'Zusätzlich /ResetBase: spart mehr Platz' })
           Danger = (T @{ en = 'Installed updates can NO LONGER be uninstalled afterwards.'; de = 'Installierte Updates lassen sich danach NICHT mehr deinstallieren.' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        if ($Mode -eq 'Analyze') {
            $code = Invoke-External -FilePath 'dism.exe' -Arguments '/Online /Cleanup-Image /AnalyzeComponentStore'
            return New-CleanupResult -Label (T @{ en = 'WinSxS analysis'; de = 'WinSxS-Analyse' }) -Note (T @{ en = 'see DISM output above ({0})'; de = 'siehe DISM-Ausgabe oben ({0})' } (Format-ExitCode $code))
        }

        $dismArgs = '/Online /Cleanup-Image /StartComponentCleanup'
        if (Get-Option $Opt 'ResetBase' $false) { $dismArgs += ' /ResetBase' }
        Invoke-WithSpaceDelta -Label (T @{ en = 'WinSxS cleanup'; de = 'WinSxS-Bereinigung' }) -Script {
            Invoke-External -FilePath 'dism.exe' -Arguments $dismArgs
        }
    }
}
