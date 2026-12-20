# Windows Error Reporting (WER) and memory dumps (crash dumps)
# Options (config.json -> Modules.errors):
#   MinAgeHours, SystemReports, Minidumps, MemoryDump, LiveKernelReports, UserReports
[pscustomobject]@{
    Id            = 'errors'
    Name          = T @{ en = 'Error reports & dumps'; de = 'Fehlerberichte & Dumps' }
    Description   = T @{ en = 'Windows error reports, minidumps, MEMORY.DMP, crash dumps of the users'; de = 'Windows-Fehlerberichte, Minidumps, MEMORY.DMP, CrashDumps der Benutzer' }
    RequiresAdmin = $false   # without admin: only your own reports
    Default       = $true
    Warning       = $null
    Options       = @(
        @{ Name = 'MinAgeHours';       Type = 'int';  Default = 0; Min = 0; Label = (T @{ en = 'Only files older than X hours (0 = all)'; de = 'Nur Dateien älter als X Stunden (0 = alle)' }) }
        @{ Name = 'SystemReports';     Type = 'bool'; Default = $true; Label = 'ProgramData\Microsoft\Windows\WER (Admin)' }
        @{ Name = 'Minidumps';         Type = 'bool'; Default = $true; Label = 'C:\Windows\Minidump (Admin)' }
        @{ Name = 'MemoryDump';        Type = 'bool'; Default = $true; Label = (T @{ en = 'C:\Windows\MEMORY.DMP, can be several GB (Admin)'; de = 'C:\Windows\MEMORY.DMP, kann mehrere GB groß sein (Admin)' }) }
        @{ Name = 'LiveKernelReports'; Type = 'bool'; Default = $true; Label = 'C:\Windows\LiveKernelReports\*.dmp (Admin)' }
        @{ Name = 'UserReports';       Type = 'bool'; Default = $true; Label = (T @{ en = 'AppData\Local\CrashDumps and WER of the users'; de = 'AppData\Local\CrashDumps und WER der Benutzer' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $age = [int](Get-Option $Opt 'MinAgeHours' 0)

        if (Test-IsAdmin) {
            if (Get-Option $Opt 'SystemReports' $true) {
                $wer = Join-Path $env:ProgramData 'Microsoft\Windows\WER'
                Invoke-FolderCleanup -Path (Join-Path $wer 'ReportArchive') -Label (T @{ en = 'WER archive (system)'; de = 'WER-Archiv (System)' })        -OlderThanHours $age -Mode $Mode
                Invoke-FolderCleanup -Path (Join-Path $wer 'ReportQueue')   -Label (T @{ en = 'WER queue (system)'; de = 'WER-Warteschlange (System)' }) -OlderThanHours $age -Mode $Mode
                Invoke-FolderCleanup -Path (Join-Path $wer 'Temp')          -Label (T @{ en = 'WER temp (system)'; de = 'WER-Temp (System)' })          -OlderThanHours $age -Mode $Mode
            }
            if (Get-Option $Opt 'Minidumps' $true) {
                Invoke-FolderCleanup -Path (Join-Path $env:windir 'Minidump') -Label 'Minidumps' -OlderThanHours $age -Mode $Mode
            }
            if (Get-Option $Opt 'LiveKernelReports' $true) {
                Invoke-FolderCleanup -Path (Join-Path $env:windir 'LiveKernelReports') -Label 'LiveKernelReports' -Pattern '*.dmp' -OlderThanHours $age -Mode $Mode
            }
            if (Get-Option $Opt 'MemoryDump' $true) {
                Invoke-FolderCleanup -Path $env:windir -Label 'MEMORY.DMP' -Pattern 'MEMORY.DMP' -NoRecurse -OlderThanHours $age -Mode $Mode
            }
        }

        if (Get-Option $Opt 'UserReports' $true) {
            foreach ($p in Get-UserProfilePaths) {
                $user  = Split-Path $p -Leaf
                $local = Join-Path $p 'AppData\Local'
                $results = @(
                    Invoke-FolderCleanup -Path (Join-Path $local 'CrashDumps') -OlderThanHours $age -Mode $Mode
                    Invoke-FolderCleanup -Path (Join-Path $local 'Microsoft\Windows\WER\ReportArchive') -OlderThanHours $age -Mode $Mode
                    Invoke-FolderCleanup -Path (Join-Path $local 'Microsoft\Windows\WER\ReportQueue') -OlderThanHours $age -Mode $Mode
                )
                Merge-CleanupResults -Label (T @{ en = 'Error reports ({0})'; de = 'Fehlerberichte ({0})' } $user) -Results $results
            }
        }
    }
}
