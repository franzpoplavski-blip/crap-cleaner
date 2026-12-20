# Prefetch files
# Prefetch speeds up the start of frequently used programs. Deleting it usually
# gains nothing, Windows rebuilds the files. Only for problems.
# Options (config.json -> Modules.prefetch): MinAgeHours
[pscustomobject]@{
    Id            = 'prefetch'
    Name          = 'Prefetch'
    Description   = T @{ en = 'Windows\Prefetch\*.pf - only useful for problems'; de = 'Windows\Prefetch\*.pf - nur bei Problemen sinnvoll' }
    RequiresAdmin = $true
    Default       = $false
    Warning       = T @{ en = 'Programs start more slowly for a while until Windows has rebuilt Prefetch.'; de = 'Programme starten danach vorübergehend langsamer, bis Windows Prefetch neu aufgebaut hat.' }
    Options       = @(
        @{ Name = 'MinAgeHours'; Type = 'int'; Default = 0; Min = 0
           Label = (T @{ en = 'Only Prefetch files older than X hours (0 = all, 720 = not started for 30 days)'; de = 'Nur Prefetch-Dateien älter als X Stunden (0 = alle, 720 = seit 30 Tagen nicht gestartet)' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $age = [int](Get-Option $Opt 'MinAgeHours' 0)
        Invoke-FolderCleanup -Path (Join-Path $env:windir 'Prefetch') -Label 'Prefetch' -Pattern '*.pf' -NoRecurse -OlderThanHours $age -Mode $Mode
    }
}
