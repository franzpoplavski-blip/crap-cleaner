# ============================================================================
#  CrapCleaner - schema and validation of config.json (for the config editor)
#  Dot-sourced by ConfigEditor.ps1 after lib\Common.ps1.
#
#  Option description (hashtable), same structure as "Options" in the modules:
#    Name         name in config.json
#    Type         bool | int | string | choice | list | map | folders
#    Default      default value (as in the code with Get-Option)
#    Label        short explanation in the page, T @{ en = '...'; de = '...' }
#    Min, Max     limits for int
#    Choices      allowed values for choice: @( @{ Value = '...'; Label = '...' } )
#    Keys         fixed keys for map (values are bool, Default applies to all)
#    ItemPattern  regex for every entry of a list (ItemHint = explanation)
#    CheckPaths   'repo' = entries of a list are folders that are searched
#    Help         wiki page with anchor (default: help link of the section)
#    Danger       warning shown when bool = true
#    Templates    templates for folders
# ============================================================================

function Get-GeneralSchema {
    [pscustomobject]@{
        Kind = 'general'; Id = 'General'; Name = (T @{ en = 'General'; de = 'Allgemein' })
        Description = (T @{ en = 'Settings for CrapCleaner and ProjectCleaner'; de = 'Einstellungen für CrapCleaner und ProjectCleaner' })
        Help = 'configuration.html#general-options'
        Options = @(
            @{ Name = 'Language'; Type = 'choice'; Default = 'auto'
               Label = (T @{ en = 'Language of menus, messages and config editor'; de = 'Sprache von Menüs, Meldungen und Config-Editor' })
               Choices = @(
                   @{ Value = 'auto'; Label = (T @{ en = 'Automatic (Windows display language, otherwise English)'; de = 'Automatisch (Windows-Anzeigesprache, sonst Englisch)' }) }
                   @{ Value = 'en'; Label = 'English' }
                   @{ Value = 'de'; Label = 'Deutsch' }
               ) }
            @{ Name = 'LogRetentionDays'; Type = 'int'; Default = 30; Min = 0; Max = 3650
               Label = (T @{ en = 'Delete logs in logs\ older than this many days (0 = no age limit)'; de = 'Protokolle in logs\ löschen, die älter als so viele Tage sind (0 = ohne Altersgrenze)' }) }
            @{ Name = 'MaxLogFiles'; Type = 'int'; Default = 50; Min = 0; Max = 10000
               Label = (T @{ en = 'Keep at most this many logs per tool (CrapCleaner, ProjectCleaner). When exceeded the oldest is deleted (0 = unlimited)'; de = 'Höchstens so viele Protokolle behalten, je Werkzeug (CrapCleaner, ProjectCleaner). Bei Überschreiten wird das älteste gelöscht (0 = unbegrenzt)' }) }
            @{ Name = 'MaxBackups'; Type = 'int'; Default = 20; Min = 0; Max = 1000
               Label = (T @{ en = 'Keep at most this many backups of config.json in backup\. When exceeded the oldest is deleted (0 = unlimited)'; de = 'Höchstens so viele Sicherungen der config.json in backup\ behalten. Bei Überschreiten wird die älteste gelöscht (0 = unbegrenzt)' }) }
            @{ Name = 'SaveSelection'; Type = 'bool'; Default = $true
               Label = (T @{ en = 'Write the menu selection to the "Enabled" values of config.json automatically'; de = 'Menüauswahl automatisch in die "Enabled"-Werte der config.json schreiben' }) }
        )
    }
}

function Get-ProjectCleanerSchema {
    [pscustomobject]@{
        Kind = 'tool'; Id = 'ProjectCleaner'; Name = 'ProjectCleaner'
        Description = (T @{ en = 'Separate tool (Start-ProjectCleaner.bat): deletes build output and IDE caches in repositories'; de = 'Eigenes Werkzeug (Start-ProjectCleaner.bat): löscht Build-Ausgaben und IDE-Caches in Repositories' })
        Help = 'projectcleaner.html#configuration'
        Options = @(
            @{ Name = 'Repositories'; Type = 'list'; Default = @(); CheckPaths = 'repo'
               Label = (T @{ en = 'Folders to search (with all subfolders), one path per line. %VARIABLES% are allowed'; de = 'Ordner, die durchsucht werden (mit allen Unterordnern), ein Pfad pro Zeile. %VARIABLEN% sind erlaubt' }) }
            @{ Name = 'Folders'; Type = 'list'; Default = @('bin', 'obj', '.vs', '.idea')
               Label = (T @{ en = 'Folder names that are deleted completely (* and ? allowed), e.g. TestResults, _ReSharper.Caches'; de = 'Ordnernamen, die komplett gelöscht werden (* und ? erlaubt), z. B. TestResults, _ReSharper.Caches' }) }
            @{ Name = 'Files'; Type = 'list'; Default = @()
               Label = (T @{ en = 'File names that are deleted, e.g. *.suo, *.csproj.user, *.DotSettings.user'; de = 'Dateinamen, die gelöscht werden, z. B. *.suo, *.csproj.user, *.DotSettings.user' }) }
            @{ Name = 'OnlyNextToProjectFile'; Type = 'list'; Default = @('bin', 'obj')
               Label = (T @{ en = 'Delete these folders only if a project file lies in the same folder'; de = 'Diese Ordner nur löschen, wenn im selben Ordner eine Projektdatei liegt' }) }
            @{ Name = 'ProjectFilePatterns'; Type = 'list'; Default = @('*.csproj', '*.vbproj', '*.fsproj', '*.vcxproj', '*.sqlproj')
               Label = (T @{ en = 'File patterns that count as a project file'; de = 'Dateimuster, die als Projektdatei zählen' }) }
            @{ Name = 'ExcludeFolders'; Type = 'list'; Default = @('.git', 'node_modules')
               Label = (T @{ en = 'Folders that are not searched at all (saves time and protects their content)'; de = 'Ordner, die gar nicht durchsucht werden (spart Zeit und schützt deren Inhalt)' }) }
            @{ Name = 'SkipGitTracked'; Type = 'bool'; Default = $true
               Label = (T @{ en = 'Skip matches that contain files under Git version control (needs git in PATH)'; de = 'Treffer überspringen, die Dateien unter Git-Versionskontrolle enthalten (braucht git im PATH)' }) }
            @{ Name = 'RemoveFolders'; Type = 'bool'; Default = $true
               Label = (T @{ en = 'Also remove the emptied folder itself (off = the empty folder stays)'; de = 'Den geleerten Ordner selbst auch entfernen (aus = leerer Ordner bleibt stehen)' }) }
            @{ Name = 'WarnIfRunning'; Type = 'list'; Default = @('devenv', 'rider64', 'MSBuild')
               Label = (T @{ en = 'Warn if these programs are running (they lock files in obj/.vs/.idea)'; de = 'Warnen, wenn diese Programme laufen (sie sperren Dateien in obj/.vs/.idea)' }) }
            @{ Name = 'ShutdownBuildServers'; Type = 'bool'; Default = $false
               Label = (T @{ en = 'Run "dotnet build-server shutdown" before deleting (stops MSBuild nodes and VBCSCompiler)'; de = 'Vor dem Löschen "dotnet build-server shutdown" ausführen (beendet MSBuild-Knoten und VBCSCompiler)' }) }
        )
    }
}

# All sections in display order: General, modules (order of the file names), ProjectCleaner.
function Get-ConfigSchema {
    param([Parameter(Mandatory)][string]$Root)
    $sections = New-Object System.Collections.Generic.List[object]
    $sections.Add((Get-GeneralSchema))
    foreach ($file in (Get-ChildItem -Path (Join-Path $Root 'modules') -Filter '*.ps1' | Sort-Object Name)) {
        try { $m = & $file.FullName } catch { continue }
        if (-not $m -or -not $m.Id) { continue }
        $warn = if ($m.Warning -is [string]) { $m.Warning } else { '' }
        $sections.Add([pscustomobject]@{
            Kind = 'module'; Id = $m.Id; Name = $m.Name; Description = $m.Description
            RequiresAdmin = [bool]$m.RequiresAdmin; Default = [bool]$m.Default; Warning = $warn
            Help = "module-$($m.Id).html#configuration"
            Options = @(if ($m.PSObject.Properties['Options']) { $m.Options })
        })
    }
    $sections.Add((Get-ProjectCleanerSchema))
    , $sections.ToArray()
}

function Test-IsWholeNumber { param($v) $v -is [int] -or $v -is [long] }

# Checks the values from the editor against the schema.
# Returns @{ Errors = @(...); Warnings = @(...) } with entries @{ Section; Option; Message }.
function Test-ConfigData {
    param([Parameter(Mandatory)]$Data, [Parameter(Mandatory)][object[]]$Schema)
    $errors   = New-Object System.Collections.Generic.List[object]
    $warnings = New-Object System.Collections.Generic.List[object]
    function Add-Msg { param($List, $Sec, $Opt, $Msg) $List.Add([pscustomobject]@{ Section = $Sec; Option = $Opt; Message = $Msg }) }

    $modules = Get-Option $Data 'Modules' $null
    foreach ($sec in $Schema) {
        $obj = switch ($sec.Kind) {
            'module' { Get-Option $modules $sec.Id $null }
            default  { Get-Option $Data $sec.Id $null }
        }
        if ($null -eq $obj) { continue }
        if ($obj -isnot [System.Management.Automation.PSCustomObject]) { Add-Msg $errors $sec.Id '' (T 'val.section'); continue }

        if ($sec.Kind -eq 'module') {
            $en = Get-Option $obj 'Enabled' $null
            if ($null -ne $en -and $en -isnot [bool]) { Add-Msg $errors $sec.Id 'Enabled' (T 'val.bool') }
        }

        foreach ($o in @($sec.Options)) {
            if (-not $obj.PSObject.Properties[$o.Name]) { continue }
            $v = $obj.($o.Name); $n = $o.Name; $id = $sec.Id
            if ($null -eq $v) { continue }
            switch ($o.Type) {
                'bool'   { if ($v -isnot [bool]) { Add-Msg $errors $id $n (T 'val.bool') } }
                'string' { if ($v -isnot [string]) { Add-Msg $errors $id $n (T 'val.text') } }
                'choice' {
                    $allowed = @($o.Choices | ForEach-Object { $_.Value })
                    if ($v -isnot [string] -or $allowed -notcontains $v) { Add-Msg $errors $id $n (T 'val.choice' ($allowed -join ', ')) }
                }
                'int' {
                    if (-not (Test-IsWholeNumber $v)) { Add-Msg $errors $id $n (T 'val.int'); break }
                    if ($null -ne $o.Min -and $v -lt $o.Min) { Add-Msg $errors $id $n (T 'val.min' $o.Min) }
                    if ($null -ne $o.Max -and $v -gt $o.Max) { Add-Msg $errors $id $n (T 'val.max' $o.Max) }
                }
                'map' {
                    if ($v -isnot [System.Management.Automation.PSCustomObject]) { Add-Msg $errors $id $n (T 'val.object'); break }
                    foreach ($p in $v.PSObject.Properties) {
                        if ($p.Value -isnot [bool]) { Add-Msg $errors $id $n (T 'val.keyBool' $p.Name) }
                    }
                }
                'list' {
                    $items = @($v)
                    if ($v -is [string] -or @($items | Where-Object { $_ -isnot [string] }).Count) { Add-Msg $errors $id $n (T 'val.list'); break }
                    foreach ($it in $items) {
                        if ($o.ItemPattern -and $it -notmatch $o.ItemPattern) { Add-Msg $errors $id $n (T 'val.item' $it $o.ItemHint) }
                        if ($o.CheckPaths -eq 'repo' -and $it.Trim()) {
                            $p = [Environment]::ExpandEnvironmentVariables($it.Trim())
                            if (Test-ProtectedPath $p) { Add-Msg $errors $id $n (T 'val.repoProtected' $it) }
                            elseif (-not [IO.Directory]::Exists($p)) { Add-Msg $warnings $id $n (T 'val.repoMissing' $it) }
                        }
                    }
                }
                'folders' { Test-FolderEntries -Value $v -Section $id -Option $n -Errors $errors -Warnings $warnings }
            }
        }
    }
    @{ Errors = $errors.ToArray(); Warnings = $warnings.ToArray() }
}

# Checks the entries of temp.Folders (same rules as in the module temp).
function Test-FolderEntries {
    param($Value, [string]$Section, [string]$Option, $Errors, $Warnings)
    $i = 0
    foreach ($f in @($Value)) {
        $i++
        $name = T 'val.entry' $i
        if ($f -is [string]) { $f = [pscustomobject]@{ Path = $f } }
        if ($f -isnot [System.Management.Automation.PSCustomObject]) { $Errors.Add([pscustomobject]@{ Section = $Section; Option = $Option; Message = "${name}: $(T 'val.object')" }); continue }
        $label = "$(Get-Option $f 'Label' '')"
        if ($label) { $name += " ($label)" }
        $msgs = @()
        $path = Get-Option $f 'Path' ''
        if ($path -isnot [string] -or -not $path.Trim()) { $msgs += T 'val.pathMissing' }
        foreach ($b in 'Recurse', 'Enabled') {
            $bv = Get-Option $f $b $null
            if ($null -ne $bv -and $bv -isnot [bool]) { $msgs += T 'val.keyBool' $b }
        }
        $age = Get-Option $f 'MinAgeHours' $null
        if ($null -ne $age -and (-not (Test-IsWholeNumber $age) -or $age -lt 0)) { $msgs += T 'val.age' }
        $pat = Get-Option $f 'Pattern' $null
        if ($null -ne $pat -and @(@($pat) | Where-Object { $_ -isnot [string] }).Count) { $msgs += T 'val.pattern' }
        foreach ($m in $msgs) { $Errors.Add([pscustomobject]@{ Section = $Section; Option = $Option; Message = "${name}: $m" }) }
        if ($msgs -or -not (Get-Option $f 'Enabled' $true)) { continue }

        $targets = @(Expand-CleanPath $path.Trim())
        $protected = @($targets | Where-Object { Test-ProtectedPath $_.Path })
        if ($protected) {
            $Errors.Add([pscustomobject]@{ Section = $Section; Option = $Option; Message = "${name}: $(T 'val.folderProtected' $protected[0].Path)" })
        } elseif (-not @($targets | Where-Object { [IO.Directory]::Exists($_.Path) })) {
            $Warnings.Add([pscustomobject]@{ Section = $Section; Option = $Option; Message = "${name}: $(T 'val.folderMissing')" })
        }
    }
}
