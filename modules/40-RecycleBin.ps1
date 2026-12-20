# Recycle bin of the current user
# Options (config.json -> Modules.recyclebin): Drives (empty = all local drives)
[pscustomobject]@{
    Id            = 'recyclebin'
    Name          = T @{ en = 'Empty recycle bin'; de = 'Papierkorb leeren' }
    Description   = T @{ en = 'Empties the recycle bin of the current user (drives configurable)'; de = 'Leert den Papierkorb des aktuellen Benutzers (Laufwerke einstellbar)' }
    RequiresAdmin = $false
    Default       = $false
    Warning       = T @{ en = 'Deleted files cannot be restored afterwards.'; de = 'Gelöschte Dateien sind danach nicht mehr wiederherstellbar.' }
    Options       = @(
        @{ Name = 'Drives'; Type = 'list'; Default = @()
           Label = (T @{ en = 'Only these drives, e.g. C and D (one letter per line). Empty = all local drives'; de = 'Nur diese Laufwerke, z. B. C und D (ein Buchstabe pro Zeile). Leer = alle lokalen Laufwerke' })
           ItemPattern = '^[A-Za-z]:?\\?$'; ItemHint = (T @{ en = 'drive letter, e.g. C'; de = 'Laufwerksbuchstabe, z. B. C' }) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $sid    = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
        $wanted = @(Get-Option $Opt 'Drives' @()) | ForEach-Object { "$_".Trim().TrimEnd(':', '\').ToUpper() } | Where-Object { $_ }

        foreach ($drv in [IO.DriveInfo]::GetDrives()) {
            if ($drv.DriveType -ne 'Fixed' -or -not $drv.IsReady) { continue }
            $letter = $drv.Name.Substring(0, 1).ToUpper()
            if ($wanted -and $wanted -notcontains $letter) { continue }

            $label = T @{ en = 'Recycle bin {0}:'; de = 'Papierkorb {0}:' } $letter
            $bin   = Join-Path $drv.RootDirectory.FullName ('$Recycle.Bin\' + $sid)
            $files = Get-CleanupFiles -Path $bin -Pattern '$R*'   # $R* = content, $I* = metadata
            if ($files.Count -eq 0) { New-CleanupResult -Label $label -Note (T @{ en = 'empty'; de = 'leer' }); continue }

            $bytes = Get-FilesSize $files
            if ($Mode -eq 'Analyze') { New-CleanupResult -Label $label -Bytes $bytes -Files $files.Count; continue }

            try {
                Clear-RecycleBin -DriveLetter $letter -Force -ErrorAction Stop
                New-CleanupResult -Label $label -Bytes $bytes -Files $files.Count
            } catch {
                New-CleanupResult -Label $label -Note (T @{ en = 'Error: {0}'; de = 'Fehler: {0}' } $_.Exception.Message)
            }
        }
    }
}
