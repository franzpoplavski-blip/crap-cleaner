# Temporary files - the folder list is in config.json (Modules.temp.Folders).
# Only the CONTENT is deleted; the folders themselves stay (otherwise permissions
# are lost - a problem especially for C:\Windows\Temp).
[pscustomobject]@{
    Id            = 'temp'
    Name          = T @{ en = 'Temporary files'; de = 'Temporäre Dateien' }
    Description   = T @{ en = 'All folders from config.json -> temp.Folders (only files older than MinAgeHours)'; de = 'Alle Ordner aus config.json -> temp.Folders (nur Dateien älter als MinAgeHours)' }
    RequiresAdmin = $false   # without admin: only accessible folders / own profile
    Default       = $true
    Warning       = $null
    Options       = @(
        @{ Name = 'MinAgeHours'; Type = 'int'; Default = 24; Min = 0
           Label = (T @{ en = 'Default minimum age in hours for all folders without their own value (0 = everything)'; de = 'Standard-Mindestalter in Stunden für alle Ordner ohne eigenen Wert (0 = alles)' }) }
        @{ Name = 'Folders'; Type = 'folders'; Default = @()
           Label = (T @{ en = 'Folder list: only the content is deleted, the folder itself stays'; de = 'Ordnerliste: gelöscht wird nur der Inhalt, der Ordner selbst bleibt' })
           Help = 'module-temp.html#adding-your-own-folders'
           Templates = @(
               @{ Label = 'Windows\Temp';                                                      Path = '%windir%\Temp' }
               @{ Label = (T @{ en = 'User temp'; de = 'Benutzer-Temp' });                       Path = '{USER}\AppData\Local\Temp' }
               @{ Label = (T @{ en = 'Internet cache (INet)'; de = 'Internet-Cache (INet)' });   Path = '{USER}\AppData\Local\Microsoft\Windows\INetCache'; MinAgeHours = 0 }
               @{ Label = (T @{ en = 'DirectX shader cache'; de = 'DirectX Shader-Cache' });     Path = '{USER}\AppData\Local\D3DSCache'; MinAgeHours = 0 }
               @{ Label = (T @{ en = 'NVIDIA shader cache'; de = 'NVIDIA Shader-Cache' });       Path = '{USER}\AppData\Local\NVIDIA\DXCache'; MinAgeHours = 0 }
               @{ Label = (T @{ en = 'Discord cache'; de = 'Discord-Cache' });                   Path = '{USER}\AppData\Roaming\discord\Cache'; MinAgeHours = 0 }
               @{ Label = (T @{ en = 'Teams cache'; de = 'Teams-Cache' });                       Path = '{USER}\AppData\Local\Packages\MSTeams_*\LocalCache\Microsoft\MSTeams\EBWebView\Default\Cache' }
               @{ Label = (T @{ en = 'Program logs (example)'; de = 'Programm-Logs (Beispiel)' }); Path = (T @{ en = 'C:\Program Files\MyProgram\Logs'; de = 'C:\Programme\MeinProgramm\Logs' }); Pattern = @('*.log', '*.old'); MinAgeHours = 168 }
           ) }
    )
    Action        = {
        param([string]$Mode, $Opt)
        $defaultAge = [int](Get-Option $Opt 'MinAgeHours' 24)
        $folders    = @(Get-Option $Opt 'Folders' @())

        if ($folders.Count -eq 0) {
            return New-CleanupResult -Label 'Temp' -Note (T @{ en = 'no folders listed in config.json (temp.Folders)'; de = 'keine Ordner in config.json (temp.Folders) hinterlegt' })
        }

        foreach ($f in $folders) {
            if ($f -is [string]) { $f = [pscustomobject]@{ Path = $f } }   # short form: path only
            if (-not (Get-Option $f 'Enabled' $true)) { continue }

            $path = "$(Get-Option $f 'Path' '')".Trim()
            if (-not $path) {
                New-CleanupResult -Label (T @{ en = '(no path)'; de = '(ohne Pfad)' }) -Note (T @{ en = 'entry in temp.Folders without "Path" - skipped'; de = 'Eintrag in temp.Folders ohne "Path" - übersprungen' })
                continue
            }
            $label   = Get-Option $f 'Label' $path
            $age     = [int](Get-Option $f 'MinAgeHours' $defaultAge)
            $pattern = @(Get-Option $f 'Pattern' @('*'))
            $recurse = [bool](Get-Option $f 'Recurse' $true)

            foreach ($t in Expand-CleanPath $path) {
                $l = if ($t.Suffix) { "$label ($($t.Suffix))" } else { $label }
                if (Test-ProtectedPath $t.Path) {
                    New-CleanupResult -Label $l -Note (T @{ en = 'BLOCKED - protected folder: {0}'; de = 'GESPERRT - geschützter Ordner: {0}' } $t.Path)
                    continue
                }
                Invoke-FolderCleanup -Path $t.Path -Label $l -Pattern $pattern -OlderThanHours $age -NoRecurse:(-not $recurse) -Mode $Mode
            }
        }
    }
}
