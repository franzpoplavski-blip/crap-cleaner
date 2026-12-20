#requires -Version 5.1
<#
.SYNOPSIS
    Builds the wiki: turns docs\<language>\*.md into the matching .html pages.

.DESCRIPTION
    The Markdown files are the source. The .html files are rewritten completely on
    every run - never edit them by hand.
    - One folder per language (docs\en, docs\de) with the same file names.
      Every page links to the same page in the other language.
    - Navigation: general articles (order $GeneralOrder), then the module articles
      in the order of ..\modules\*.ps1 (module-<Id>.md).
    - Links to *.md become *.html. "## Heading {#id}" sets a fixed anchor.
    - The placeholder <!-- GENERATOR --> is replaced by the command generator
      (the module list is read directly from ..\modules, names in the page language).
    - Checks links between pages, anchors and the help links used by the code;
      problems are reported as warnings.

.EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File docs\build.ps1
#>
$ErrorActionPreference = 'Stop'
$Docs = $PSScriptRoot
$Root = Split-Path $Docs -Parent
$Utf8 = New-Object Text.UTF8Encoding $false
. (Join-Path $Root 'lib\Common.ps1')
. (Join-Path $Root 'lib\ConfigSchema.ps1')

$Languages    = @('en', 'de')
$GeneralOrder = @('usage', 'configuration', 'config-editor', 'projectcleaner', 'extending')
$script:WarningCount = 0

function Write-BuildWarning { param([string]$Text) $script:WarningCount++; Write-Warning $Text }

# ------------------------------------------------------------------ Helpers --

function ConvertTo-Escaped {
    param([string]$s)
    $s.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}

function Convert-Inline {
    param([string]$Text)
    $codes = New-Object System.Collections.Generic.List[string]
    $t = [regex]::Replace($Text, '`([^`]+)`', [Text.RegularExpressions.MatchEvaluator] {
            param($m)
            $c = $m.Groups[1].Value.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
            $codes.Add('<code>' + $c + '</code>')
            '@@C' + ($codes.Count - 1) + '@@'
        }.GetNewClosure())
    $t = ConvertTo-Escaped $t
    $t = [regex]::Replace($t, '\[([^\]]+)\]\(([^)\s]+)\)', [Text.RegularExpressions.MatchEvaluator] {
            param($m)
            $url = $m.Groups[2].Value
            if ($url -match '^https?://') { return '<a href="' + $url + '" target="_blank" rel="noopener">' + $m.Groups[1].Value + '</a>' }
            $url = [regex]::Replace($url, '\.md(?=#|$)', '.html')
            '<a href="' + $url + '">' + $m.Groups[1].Value + '</a>'
        })
    $t = [regex]::Replace($t, '\*\*(.+?)\*\*', '<strong>$1</strong>')
    [regex]::Replace($t, '@@C(\d+)@@', [Text.RegularExpressions.MatchEvaluator] {
            param($m) $codes[[int]$m.Groups[1].Value]
        }.GetNewClosure())
}

function Get-Slug {
    param([string]$Text)
    $s = $Text.ToLower().Replace('ä', 'ae').Replace('ö', 'oe').Replace('ü', 'ue').Replace('ß', 'ss')
    ([regex]::Replace($s, '[^a-z0-9]+', '-')).Trim('-')
}

# Splits "Heading {#id}" into text and anchor; without {#id} the anchor comes from the text.
function Split-Heading {
    param([string]$Text)
    if ($Text -match '^(.*?)\s*\{#([a-z0-9\-]+)\}\s*$') { return @($Matches[1], $Matches[2]) }
    return @($Text, (Get-Slug $Text))
}

function Split-TableRow {
    param([string]$Line)
    $l = $Line.Trim().Replace('\|', '@@PIPE@@')
    if ($l.StartsWith('|')) { $l = $l.Substring(1) }
    if ($l.EndsWith('|'))   { $l = $l.Substring(0, $l.Length - 1) }
    @($l.Split('|') | ForEach-Object { $_.Trim().Replace('@@PIPE@@', '|') })
}

# Small Markdown converter: headings, paragraphs, lists (one level),
# tables, code blocks, quotes (-> note box), raw HTML, ---.
# Adds the anchors of all headings to $Ids.
function Convert-Markdown {
    param([string[]]$Lines, [System.Collections.Generic.List[string]]$Ids)
    $out  = New-Object System.Text.StringBuilder
    $para = New-Object System.Collections.Generic.List[string]
    $i = 0

    function Add-Para {
        if ($para.Count -gt 0) {
            [void]$out.AppendLine('<p>' + (Convert-Inline ($para -join ' ')) + '</p>')
            $para.Clear()
        }
    }

    while ($i -lt $Lines.Count) {
        $line = $Lines[$i]

        if ($line -match '^```') {
            Add-Para
            $code = New-Object System.Collections.Generic.List[string]
            $i++
            while ($i -lt $Lines.Count -and $Lines[$i] -notmatch '^```') { $code.Add($Lines[$i]); $i++ }
            $i++
            [void]$out.AppendLine('<div class="codeblock"><pre><code>' + (ConvertTo-Escaped ($code -join "`n")) + '</code></pre></div>')
            continue
        }
        if ($line.Trim() -eq '') { Add-Para; $i++; continue }

        if ($line -match '^(#{1,4})\s+(.+)$') {
            Add-Para
            $lvl = $Matches[1].Length
            $txt, $slug = Split-Heading $Matches[2].Trim()
            $id = ''
            if ($lvl -ge 2) { $id = ' id="' + $slug + '"'; $Ids.Add($slug) }
            [void]$out.AppendLine("<h$lvl$id>" + (Convert-Inline $txt) + "</h$lvl>")
            $i++; continue
        }
        if ($line -match '^\s*---+\s*$') { Add-Para; [void]$out.AppendLine('<hr>'); $i++; continue }

        if ($line -match '^\s*\|') {
            Add-Para
            $rows = New-Object System.Collections.Generic.List[string]
            while ($i -lt $Lines.Count -and $Lines[$i] -match '^\s*\|') { $rows.Add($Lines[$i]); $i++ }
            [void]$out.AppendLine('<div class="tablewrap"><table>')
            $head = Split-TableRow $rows[0]
            [void]$out.AppendLine('<thead><tr>' + (($head | ForEach-Object { '<th>' + (Convert-Inline $_) + '</th>' }) -join '') + '</tr></thead><tbody>')
            for ($r = 1; $r -lt $rows.Count; $r++) {
                if ($rows[$r] -match '^\s*\|[\s\-:\|]+\|?\s*$') { continue }
                $cells = Split-TableRow $rows[$r]
                [void]$out.AppendLine('<tr>' + (($cells | ForEach-Object { '<td>' + (Convert-Inline $_) + '</td>' }) -join '') + '</tr>')
            }
            [void]$out.AppendLine('</tbody></table></div>')
            continue
        }

        if ($line -match '^>\s?') {
            Add-Para
            $q = New-Object System.Collections.Generic.List[string]
            while ($i -lt $Lines.Count -and $Lines[$i] -match '^>\s?(.*)$') { $q.Add($Matches[1]); $i++ }
            [void]$out.AppendLine('<div class="note">' + (Convert-Inline (($q | Where-Object { $_ }) -join ' ')) + '</div>')
            continue
        }

        if ($line -match '^\s*([-*]|\d+\.)\s+') {
            Add-Para
            $tag   = if ($line -match '^\s*\d+\.') { 'ol' } else { 'ul' }
            $items = New-Object System.Collections.Generic.List[string]
            while ($i -lt $Lines.Count) {
                $l = $Lines[$i]
                if ($l -match '^\s*(?:[-*]|\d+\.)\s+(.*)$') { $items.Add($Matches[1]) }
                elseif ($l -match '^\s{2,}\S' -and $items.Count) { $items[$items.Count - 1] += ' ' + $l.Trim() }
                else { break }
                $i++
            }
            [void]$out.AppendLine("<$tag>" + (($items | ForEach-Object { '<li>' + (Convert-Inline $_) + '</li>' }) -join '') + "</$tag>")
            continue
        }

        if ($line -match '^\s*<') {
            Add-Para
            while ($i -lt $Lines.Count -and $Lines[$i].Trim() -ne '') { [void]$out.AppendLine($Lines[$i]); $i++ }
            continue
        }

        $para.Add($line.Trim()); $i++
    }
    Add-Para
    $out.ToString()
}

# Help links used by the code (config editor): page#anchor, must exist in every language.
function Get-CodeHelpLinks {
    param([object[]]$Modules)
    $links = @(
        (Get-GeneralSchema).Help
        (Get-ProjectCleanerSchema).Help
        'module-temp.html#placeholders-in-paths'   # editor\editor.js
        'configuration.html'                       # editor\editor.js
        'config-editor.html'                       # editor\editor.js
    )
    foreach ($m in $Modules) {
        $links += "module-$($m.id).html#configuration"
        foreach ($o in @($m.options)) { if ($o.Help) { $links += $o.Help } }
    }
    $links | Select-Object -Unique
}

# --------------------------------------------------------------- Languages --

$pageSets = @{}
foreach ($lang in $Languages) {
    Set-Language $lang
    $dir = Join-Path $Docs $lang

    # Modules with names in this language
    $modules = @(
        foreach ($f in Get-ChildItem (Join-Path $Root 'modules') -Filter '*.ps1' | Sort-Object Name) {
            try { $m = & $f.FullName } catch { Write-BuildWarning "Module $($f.Name) not readable: $_"; continue }
            if ($m -and $m.Id) {
                [pscustomobject]@{ id = $m.Id; name = $m.Name; def = [bool]$m.Default; admin = [bool]$m.RequiresAdmin; options = @($m.Options) }
            }
        }
    )

    # Collect articles
    $articles = @{}
    foreach ($f in @(Get-ChildItem $dir -Filter '*.md')) {
        $lines = [IO.File]::ReadAllLines($f.FullName, [Text.Encoding]::UTF8)
        $title = ($lines | Where-Object { $_ -match '^#\s+' } | Select-Object -First 1) -replace '^#\s+', ''
        if (-not $title) { $title = $f.BaseName }
        $articles[$f.BaseName] = [pscustomobject]@{ Name = $f.BaseName; Title = (Split-Heading $title)[0]; Lines = $lines; Ids = $null; Body = '' }
    }
    $pageSets[$lang] = $articles

    $navGeneral = @($GeneralOrder | Where-Object { $articles.ContainsKey($_) })
    $navGeneral += @($articles.Keys | Where-Object { $_ -ne 'index' -and $_ -notlike 'module-*' -and $GeneralOrder -notcontains $_ } | Sort-Object)
    $navModules = @($modules | ForEach-Object { "module-$($_.id)" } | Where-Object { $articles.ContainsKey($_) })
    $navModules += @($articles.Keys | Where-Object { $_ -like 'module-*' -and $navModules -notcontains $_ } | Sort-Object)

    foreach ($m in $modules) {
        if (-not $articles.ContainsKey("module-$($m.id)")) { Write-BuildWarning "[$lang] no article for module '$($m.id)' (docs\$lang\module-$($m.id).md is missing)" }
    }

    $other      = @($Languages | Where-Object { $_ -ne $lang })[0]
    $otherLabel = T 'wiki.otherLanguage'

    $navHtml = {
        param([string]$Current)
        $sb = New-Object System.Text.StringBuilder
        $cls = if ($Current -eq 'index') { ' class="active"' } else { '' }
        [void]$sb.AppendLine("<a href=""index.html""$cls>$(ConvertTo-Escaped (T 'wiki.overview'))</a>")
        foreach ($group in @(@{ T = (T 'wiki.general'); L = $navGeneral }, @{ T = (T 'wiki.modules'); L = $navModules })) {
            if (-not $group.L) { continue }
            [void]$sb.AppendLine("<div class=""navgroup"">$(ConvertTo-Escaped $group.T)</div>")
            foreach ($n in $group.L) {
                $cls = if ($n -eq $Current) { ' class="active"' } else { '' }
                [void]$sb.AppendLine("<a href=""$n.html""$cls>" + (ConvertTo-Escaped $articles[$n].Title) + '</a>')
            }
        }
        $sb.ToString()
    }

    $ccText = [ordered]@{}
    foreach ($k in 'copy', 'copied', 'admin', 'warnNoModules', 'warnSkipped', 'warnRecycle') { $ccText[$k] = T "wiki.$k" }
    $generatorHtml = @"
<div id="generator">
  <div class="btnrow">
    <button class="btn" type="button" data-set="default">$(T 'wiki.genFactory')</button>
    <button class="btn" type="button" data-set="all">$(T 'wiki.genAll')</button>
    <button class="btn" type="button" data-set="none">$(T 'wiki.genNone')</button>
  </div>
  <div class="builder" id="builder"></div>
  <div class="opts">
    <label><input type="checkbox" id="optAnalyze" checked> $(T 'wiki.genAnalyze') (<code>-Analyze</code>)</label>
    <label><input type="checkbox" id="optYes"> $(T 'wiki.genYes') (<code>-Yes</code>)</label>
    <label><input type="checkbox" id="optNoElevate"> $(T 'wiki.genNoElevate') (<code>-NoElevate</code>)</label>
    <label><input type="checkbox" id="optBat"> $(T 'wiki.genBat')</label>
  </div>
  <div class="codeblock"><pre><code id="cmdOut"></code></pre></div>
  <div class="note" id="cmdWarn" hidden></div>
</div>
<script>window.CC_MODULES = $(ConvertTo-Json -InputObject @($modules | Select-Object id, name, def, admin) -Compress);</script>
"@

    # --- write HTML ---
    $stamp   = Get-Date -Format (T 'wiki.dateFormat')
    $ccJson  = ConvertTo-Json -InputObject $ccText -Compress
    $written = @()
    foreach ($a in $articles.Values) {
        $ids  = New-Object System.Collections.Generic.List[string]
        $body = (Convert-Markdown $a.Lines $ids).Replace('<!-- GENERATOR -->', $generatorHtml)
        $a.Ids = $ids
        $html = @"
<!DOCTYPE html>
<html lang="$lang">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(ConvertTo-Escaped $a.Title) – CrapCleaner Wiki</title>
<link rel="stylesheet" href="../assets/style.css">
</head>
<body>
<div class="layout">
<nav>
<a class="brand" href="index.html">CrapCleaner</a>
<div class="sub">Wiki · <a class="lang" href="../$other/$($a.Name).html" hreflang="$other">$otherLabel</a></div>
$(& $navHtml $a.Name)
</nav>
<main>
<article>
$body
</article>
<footer>$(T 'wiki.footer' "$lang/$($a.Name).md" $stamp)</footer>
</main>
</div>
<script>window.CC_TEXT = $ccJson;</script>
<script src="../assets/wiki.js"></script>
</body>
</html>
"@
        [IO.File]::WriteAllText((Join-Path $dir "$($a.Name).html"), $html, $Utf8)
        $written += "$($a.Name).html"
    }

    # Remove orphaned .html files (without .md)
    foreach ($h in Get-ChildItem $dir -Filter '*.html') {
        if ($written -notcontains $h.Name) { Remove-Item $h.FullName -Force; Write-Host "Removed: $lang\$($h.Name)" }
    }

    # --- check links and anchors ---
    foreach ($a in $articles.Values) {
        foreach ($m in [regex]::Matches(($a.Lines -join "`n"), '\]\(([a-z0-9\-]+)\.md(?:#([a-z0-9\-]+))?\)')) {
            $page = $m.Groups[1].Value; $anchor = $m.Groups[2].Value
            if (-not $articles.ContainsKey($page)) { Write-BuildWarning "[$lang] $($a.Name).md: link to missing page $page.md"; continue }
            if ($anchor -and $articles[$page].Ids -notcontains $anchor) { Write-BuildWarning "[$lang] $($a.Name).md: anchor #$anchor not found in $page.md" }
        }
    }
    foreach ($link in Get-CodeHelpLinks $modules) {
        $page, $anchor = $link -split '#', 2
        $name = $page -replace '\.html$', ''
        if (-not $articles.ContainsKey($name)) { Write-BuildWarning "[$lang] help link of the code points to missing page $page"; continue }
        if ($anchor -and $articles[$name].Ids -notcontains $anchor) { Write-BuildWarning "[$lang] help link of the code: anchor #$anchor not found in $name.md (use {#$anchor})" }
    }
    Write-Host "Wiki [$lang]: $($written.Count) pages in $dir"
}

# Every page should exist in every language
$all = @($pageSets.Values | ForEach-Object { $_.Keys }) | Select-Object -Unique
foreach ($lang in $Languages) {
    foreach ($n in $all) { if (-not $pageSets[$lang].ContainsKey($n)) { Write-BuildWarning "[$lang] page $n.md is missing (exists in another language)" } }
}

# Old pages directly in docs\ (before the language folders) are removed
foreach ($h in Get-ChildItem $Docs -Filter '*.html') { Remove-Item $h.FullName -Force; Write-Host "Removed: $($h.Name)" }

if ($script:WarningCount) { Write-Host "$($script:WarningCount) warning(s)." -ForegroundColor Yellow } else { Write-Host 'No warnings.' -ForegroundColor Green }
