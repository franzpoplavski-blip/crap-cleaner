# Windows Disk Cleanup (cleanmgr)
# "cleanmgr /sagerun:N" only works if the categories were set before.
# With AutoConfigure CrapCleaner does this directly in the registry.
# Options (config.json -> Modules.diskcleanup): Profile, AutoConfigure, Exclude
[pscustomobject]@{
    Id            = 'diskcleanup'
    Name          = T @{ en = 'Disk Cleanup'; de = 'Datenträgerbereinigung' }
    Description   = T @{ en = 'cleanmgr with automatically set categories (exceptions in config.json)'; de = 'cleanmgr mit automatisch gesetzten Kategorien (Ausnahmen in config.json)' }
    RequiresAdmin = $true
    Default       = $true
    Warning       = $null
    Options       = @(
        @{ Name = 'Profile';       Type = 'int';  Default = 42; Min = 0; Max = 9999; Label = (T @{ en = 'Profile number for cleanmgr /sagerun:N'; de = 'Profilnummer für cleanmgr /sagerun:N' }) }
        @{ Name = 'AutoConfigure'; Type = 'bool'; Default = $true
           Label = (T @{ en = 'Set the categories automatically (all except the exclusions). Off = the selection from cleanmgr /sageset applies'; de = 'Kategorien selbst setzen (alle außer den Ausschlüssen). Aus = es gilt die Auswahl aus cleanmgr /sageset' }) }
        @{ Name = 'Exclude'; Type = 'list'; Default = @('DownloadsFolder', 'Windows ESD installation files', 'Recycle Bin')
           Label = (T @{ en = 'Categories that are never checked automatically (one name per line)'; de = 'Kategorien, die nie automatisch angehakt werden (ein Name pro Zeile)' })
           Help = 'module-diskcleanup.html#recommended-exclusions' }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $profileNo = [int](Get-Option $Opt 'Profile' 42)
        $autoConf  = [bool](Get-Option $Opt 'AutoConfigure' $true)
        $exclude   = @(Get-Option $Opt 'Exclude' @('DownloadsFolder', 'Windows ESD installation files', 'Recycle Bin'))
        $flagName  = 'StateFlags{0:D4}' -f $profileNo
        $key       = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches'
        $handlers  = @(Get-ChildItem -Path $key -ErrorAction SilentlyContinue)
        $active    = @($handlers | Where-Object { $exclude -notcontains $_.PSChildName })
        $label     = T @{ en = 'Disk Cleanup'; de = 'Datenträgerbereinigung' }

        if ($Mode -eq 'Analyze') {
            if ($autoConf) {
                Write-Info (T @{ en = 'Active categories ({0}): {1}'; de = 'Aktive Kategorien ({0}): {1}' } $active.Count (($active | ForEach-Object PSChildName) -join ', '))
            } else {
                Write-Info (T @{ en = "Uses the manual selection from 'cleanmgr /sageset:{0}'"; de = "Nutzt die manuelle Auswahl aus 'cleanmgr /sageset:{0}'" } $profileNo)
            }
            return New-CleanupResult -Label $label -Note (T @{ en = 'size can only be measured after cleaning'; de = 'Größe erst nach der Bereinigung messbar' })
        }

        if ($autoConf) {
            foreach ($h in $handlers) {
                if ($exclude -contains $h.PSChildName) {
                    Remove-ItemProperty -Path $h.PSPath -Name $flagName -ErrorAction SilentlyContinue
                } else {
                    New-ItemProperty -Path $h.PSPath -Name $flagName -Value 2 -PropertyType DWord -Force -ErrorAction SilentlyContinue | Out-Null
                }
            }
        }

        Invoke-WithSpaceDelta -Label $label -Script {
            Invoke-External -FilePath 'cleanmgr.exe' -Arguments "/sagerun:$profileNo"
        }
    }
}
