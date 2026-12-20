# Flush the DNS cache
[pscustomobject]@{
    Id            = 'dns'
    Name          = T @{ en = 'Flush DNS cache'; de = 'DNS-Cache leeren' }
    Description   = T @{ en = 'Same as ipconfig /flushdns'; de = 'Entspricht ipconfig /flushdns' }
    RequiresAdmin = $false
    Default       = $true
    Warning       = $null
    Options       = @()
    Action        = {
        param([string]$Mode, $Opt)
        $entries = @(Get-DnsClientCache -ErrorAction SilentlyContinue).Count
        $label   = T @{ en = 'DNS cache'; de = 'DNS-Cache' }

        if ($Mode -eq 'Analyze') {
            return New-CleanupResult -Label $label -Note (T @{ en = '{0} entries'; de = '{0} Einträge' } $entries)
        }

        try {
            Clear-DnsClientCache -ErrorAction Stop
            New-CleanupResult -Label $label -Note (T @{ en = '{0} entries removed'; de = '{0} Einträge entfernt' } $entries)
        } catch {
            $code = Invoke-External -FilePath 'ipconfig.exe' -Arguments '/flushdns'
            New-CleanupResult -Label $label -Note (Format-ExitCode $code)
        }
    }
}
