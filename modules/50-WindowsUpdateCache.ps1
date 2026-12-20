# Windows Update download cache + Delivery Optimization cache
# Options (config.json -> Modules.wucache): CleanDownloadCache, CleanDeliveryOptimization
[pscustomobject]@{
    Id            = 'wucache'
    Name          = T @{ en = 'Windows Update cache'; de = 'Windows-Update-Cache' }
    Description   = T @{ en = 'SoftwareDistribution\Download + Delivery Optimization (already installed update packages)'; de = 'SoftwareDistribution\Download + Übermittlungsoptimierung (bereits installierte Update-Pakete)' }
    RequiresAdmin = $true
    Default       = $false
    Warning       = T @{ en = 'Briefly stops the services wuauserv and BITS. Do not use while updates are being installed.'; de = 'Stoppt kurz die Dienste wuauserv und BITS. Nicht während einer Update-Installation nutzen.' }
    Options       = @(
        @{ Name = 'CleanDownloadCache';        Type = 'bool'; Default = $true; Label = (T @{ en = 'Empty C:\Windows\SoftwareDistribution\Download (briefly stops wuauserv and BITS)'; de = 'C:\Windows\SoftwareDistribution\Download leeren (stoppt kurz wuauserv und BITS)' }) }
        @{ Name = 'CleanDeliveryOptimization'; Type = 'bool'; Default = $true; Label = (T @{ en = 'Empty the Delivery Optimization cache'; de = 'Cache der Übermittlungsoptimierung (Delivery Optimization) leeren' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $doDownload = [bool](Get-Option $Opt 'CleanDownloadCache' $true)
        $doDO       = [bool](Get-Option $Opt 'CleanDeliveryOptimization' $true)
        $path    = Join-Path $env:windir 'SoftwareDistribution\Download'
        $label   = T @{ en = 'Windows Update download cache'; de = 'Windows Update Download-Cache' }
        $doLabel = T @{ en = 'Delivery Optimization'; de = 'Übermittlungsoptimierung' }

        if ($Mode -eq 'Analyze') {
            if ($doDownload) { Invoke-FolderCleanup -Path $path -Label $label -Mode Analyze }
            if ($doDO) { New-CleanupResult -Label $doLabel -Note (T @{ en = 'size is only measured when cleaning'; de = 'Größe wird erst beim Bereinigen gemessen' }) }
            return
        }

        if ($doDownload) {
            # Safety net: if an installation is running, do not touch anything
            if ((Get-Service -Name TrustedInstaller -ErrorAction SilentlyContinue).Status -eq 'Running') {
                New-CleanupResult -Label $label -Note (T @{ en = 'skipped - Windows is installing updates (TrustedInstaller is running)'; de = 'übersprungen - Windows installiert gerade Updates (TrustedInstaller läuft)' })
            } else {
                $services   = 'wuauserv', 'bits'
                $wasRunning = @($services | Where-Object { (Get-Service -Name $_ -ErrorAction SilentlyContinue).Status -eq 'Running' })
                $stopped    = $true
                foreach ($s in $services) {
                    try { Stop-Service -Name $s -Force -ErrorAction Stop }
                    catch { $stopped = $false; $stopError = $_.Exception.Message }
                }
                try {
                    if ($stopped) { Invoke-FolderCleanup -Path $path -Label $label -Mode Clean }
                    else { New-CleanupResult -Label $label -Note (T @{ en = 'service could not be stopped: {0}'; de = 'Dienst konnte nicht gestoppt werden: {0}' } $stopError) }
                } finally {
                    foreach ($s in $wasRunning) { Start-Service -Name $s -ErrorAction SilentlyContinue }
                }
            }
        }

        if ($doDO -and (Get-Command Delete-DeliveryOptimizationCache -ErrorAction SilentlyContinue)) {
            Invoke-WithSpaceDelta -Label $doLabel -Script {
                try { Delete-DeliveryOptimizationCache -Force -ErrorAction Stop | Out-Null; 0 } catch { 1 }
            }
        }
    }
}
