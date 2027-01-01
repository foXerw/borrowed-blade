#requires -Version 7.0
## Validate the M11 design tables and build a standalone, offline reading copy.
[CmdletBinding()]
param([switch] $CheckOnly)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$pages = [ordered]@{
    world = '01_story/world.md'
    story = '01_story/main-story.md'
    levels = '02_levels/campaign.md'
    combat = '02_levels/encounters.md'
    qa = '06_qa/m11.md'
}
$paths = @{}
$docs = @{}
foreach ($page in $pages.Keys) {
    $path = (Resolve-Path -LiteralPath (Join-Path $root "docs/$($pages[$page])")).Path
    $paths[$path] = $page
    $docs[$page] = [IO.File]::ReadAllText($path)
}

# Read the published table directly. A route consists of all mandatory rows,
# three island visits in any order, optional detours and one epilogue.
$rows = [ordered]@{}
foreach ($line in ($docs.levels -split '\r?\n')) {
    if ($line -notmatch '^\| [A-Z][0-9]{2} \|') { continue }
    $fields = $line.Trim('|').Split('|').Trim()
    $id = $fields[0]
    if ($fields.Count -ne 6 -or $fields -contains '' -or $rows.Contains($id)) { throw "Invalid or duplicate row $id" }
    if ($docs.story -notmatch "\b$id\b") { throw "Missing story scene $id" }
    $rows[$id] = @{ minutes = [int]$fields[2]; battles = [int]$fields[3] }
    if ($rows[$id].minutes -le 0 -or $rows[$id].battles -lt 0) { throw "Invalid duration or count at $id" }
}
$expected = foreach ($key in 'P','B','T','R','F','K','S','E') {
    $n = if ($key -in 'P','S','E') { 3 } else { 5 }
    1..$n | ForEach-Object { '{0}{1:00}' -f $key,$_ }
}
if (Compare-Object $expected @($rows.Keys) -CaseSensitive) { throw 'Check the chapter IDs against the 34 planned scenes' }
$side = @{ B03='S01'; T04='S02'; R02='S03' }
$sequence = foreach ($id in ($expected -notmatch '^S')) {
    $id
    if ($side.ContainsKey($id)) { $side[$id] }
}
if (($sequence -join ',') -cne ($rows.Keys -join ',')) { throw 'Check chapter order and detour locations' }
$totals = @($docs.levels -split '\r?\n' | Where-Object { $_ -match '^\| [^|]+ \| [^|]+ \| \d+ 分 \| \d+ \|' })
if ($totals.Count -ne 7) { throw 'Expected six chapters and an epilogue in the overview' }
foreach ($i in 0..6) {
    $chapter = 'PBTRFKE'[$i]
    $summary = $totals[$i].Trim('|').Split('|').Trim()
    $minutes = [int]($summary[2] -replace ' 分$','')
    $battles = [int]$summary[3]
    if ($chapter -eq 'E') {
        foreach ($id in ($expected -match '^E')) {
            if ($rows[$id].minutes -ne $minutes -or $rows[$id].battles -ne $battles) { throw "Check $id against overview" }
        }
    } else {
        foreach ($id in ($expected -match "^$chapter")) {
            $minutes -= $rows[$id].minutes
            $battles -= $rows[$id].battles
        }
        if ($minutes -ne 0 -or $battles -ne 0) { throw "Check chapter $chapter against overview" }
    }
}
foreach ($doc in $docs.Values) {
    foreach ($ref in [regex]::Matches($doc,'\b[PBTRFKSE][0-9]{2}\b')) {
        if (!$rows.Contains($ref.Value)) { throw "Unknown reference $ref" }
    }
}
$orders = '123','132','213','231','312','321'
$cases = 0
foreach ($order in $orders) {
    foreach ($mask in 0..7) {
        $route = foreach ($id in $rows.Keys) {
            if ($id -match '^[SE]') { continue }
            if ($id -match '^T0([123])$') { 'T0' + $order[[int]$Matches[1] - 1] } else { $id }
            if ($side.ContainsKey($id) -and ($mask -band (1 -shl ([int]$side[$id].Substring(2) - 1)))) { $side[$id] }
        }
        if (($route | Sort-Object -Unique).Count -ne $route.Count -or $route[-1] -ne 'K05') { throw "Invalid route $order/$mask" }
        $visits = $route[0..($route.IndexOf('T04')-1)] -match '^T0[123]$'
        if ((($visits -replace '^T0','') -join '') -ne $order) { throw 'Wrong island evidence order at T04' }
        $budget = 164
        if ($mask -band 1) { $budget += 5 }
        if ($mask -band 2) { $budget += 6 }
        if ($mask -band 4) { $budget += 7 }
        $endings = @('E01','E02')
        if (@($route -match '^S').Count -eq 3) { $endings += 'E03' }
        foreach ($ending in $endings) {
            $minutes = $battles = 0
            foreach ($id in ($route + $ending)) {
                $minutes += $rows[$id].minutes
                $battles += $rows[$id].battles
            }
            if ($battles -ne 28 -or $minutes -ne $budget) {
                throw "Budget mismatch $order/$mask/$ending"
            }
            $cases++
        }
    }
}
if ($cases -ne 102) { throw "Unexpected number of paths: $cases" }

# Namespace generated heading IDs, resolve cross-document navigation and add
# deep links to individual playable sections without changing the source files.
$contents = foreach ($page in $pages.Keys) {
    $source = (Join-Path $root "docs/$($pages[$page])")
    $html = (ConvertFrom-Markdown -Path $source).Html
    $html = $html -replace '(<h[1-6] id=")([^"]+)', { $_.Groups[1].Value + $page + '-' + $_.Groups[2].Value }
    $html = $html -replace 'href="([^"]+)"', {
        $target = [IO.Path]::GetFullPath($_.Groups[1].Value,(Split-Path $source -Parent))
        if (!$paths.ContainsKey($target)) { throw "Unknown book link: $target" }
        'href="#' + $paths[$target] + '"'
    }
    if ($page -eq 'levels') {
        $html = $html -replace '<tr>\s*<td>([A-Z][0-9]{2})</td>', '<tr id="$1"><td>$1</td>'
        $html = $html -replace '^(?s)(.*?)(<h2 )', '$1<!--PLANNER-->$2'
    }
    $html = $html.Replace('<table>','<div class="scroller"><table>').Replace('</table>','</table></div>')
    '<article id="' + $page + '">' + $html + '</article>'
}
$book = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'storybook.html'))
$parts = $contents -join [Environment]::NewLine
if (!$parts.Contains('<!--PLANNER-->')) { throw 'Route planner insertion point missing' }
$planner = [regex]::Match($book,'(?s)<section id="planner".*?</section>').Value
if (!$planner) { throw 'Missing route planner' }
$book = $book.Replace($planner,'').Replace('<!--BOOK-->', $parts.Replace('<!--PLANNER-->',$planner))
$anchors = [regex]::Matches($book,'\bid="([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
if (($anchors | Sort-Object -Unique).Count -ne $anchors.Count) { throw 'Duplicate book anchor' }
foreach ($link in [regex]::Matches($book,'href="#([^"]+)"')) {
    if ($link.Groups[1].Value -notin $anchors) { throw "Unresolved book anchor: $link" }
}
foreach ($id in $expected) {
    if ($id -cnotin $anchors) { throw "Missing table link: $id" }
}
Write-Output "M11 design: $($rows.Count) scenes, 48 paths, $cases paths with endings, 28 battles, 164-182 minutes. Links verified."
if ($CheckOnly) { return }
$img = [Convert]::ToBase64String([IO.File]::ReadAllBytes((Join-Path $root 'docs/media/m5-path.png')))
$book = $book.Replace('<!--LANDSCAPE-->',$img)
$folder = New-Item -ItemType Directory -Force -Path (Join-Path $root 'build')
$output = Join-Path $folder.FullName 'BorrowedBlade-M11.html'
[IO.File]::WriteAllText($output,$book,[Text.UTF8Encoding]::new($false))
Write-Output $output
