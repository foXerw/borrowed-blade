#requires -Version 7.4
## Verify the locally exported archive, including the external Godot probes.
## Each process gets its own log and user:// directory under build/.
[CmdletBinding()]
param([ValidateRange(1,4)][int] $Jobs = 3)
$ErrorActionPreference = 'Stop'
if (-not $IsWindows) { throw 'Run the Win64 package on Windows.' }
$root = Split-Path -Parent $PSScriptRoot
$preset = Get-Content -Raw -Encoding utf8 -LiteralPath (Join-Path $root 'game/export_presets.cfg')
if ($preset -notmatch 'export_path="\.\./build/(M\d+-Win64)/(BorrowedBlade-M\d+\.exe)"') {
    throw 'Check the Windows export preset and build directory.'
}
$folder = $Matches[1]
$binary = $Matches[2]
$build = Join-Path $root 'build'
$zip = Join-Path $build "BorrowedBlade-$folder.zip"
$stage = Join-Path $build "probe-$folder-$([guid]::NewGuid().ToString('N'))"
Expand-Archive -LiteralPath $zip -DestinationPath $stage
$dir = Join-Path $stage $folder
$exe = Join-Path $dir $binary
$expected = @($binary, 'Godot-Notices.txt', 'README.txt')
$entries = @(Get-ChildItem -LiteralPath $stage -Recurse -Force -File)
if ($entries.Count -ne 3) { throw 'Unexpected archive contents' }
foreach ($name in $expected) {
    $src = Join-Path $build $folder $name
    $dest = Join-Path $dir $name
    if ((Get-FileHash -LiteralPath $src).Hash -ne (Get-FileHash -LiteralPath $dest).Hash) {
        throw "Archive mismatch for $name"
    }
}
Write-Host "Three files verified. Logs under $stage"
$cases = @('citadel','english','foundry','river','sails','belltower','lastlight','lamps',
    'mornings','city_kitchen','foundry_lesson','reed_cart','cindertide_story','tide_foes',
    'package','sea_run','trials','shelf','title')
$results = $cases | ForEach-Object -ThrottleLimit $Jobs -Parallel {
    $ErrorActionPreference = 'Stop'
    $name = $_
    $profileDir = (New-Item -ItemType Directory -Path (Join-Path $using:stage $name)).FullName
    $out = Join-Path $profileDir 'stdout.log'
    $err = Join-Path $profileDir 'stderr.log'
    $arguments = @('--headless','--fixed-fps','60','--quit-after')
    if ($name -eq 'title') {
        $arguments += '120'
    } else {
        $test = if ($name -eq 'english') { 'citadel' } else { $name }
        $script = Join-Path $using:root "game/tests/$test.gd"
        $arguments += @('80000','--script',('"' + $script + '"'))
        if ($name -eq 'english') { $arguments += @('--','--english','--walk-only','--lamps') }
    }
    $process = Start-Process -FilePath $using:exe -WorkingDirectory $using:dir -WindowStyle Hidden -Wait -PassThru -ArgumentList $arguments -Environment @{APPDATA=$profileDir; LOCALAPPDATA=$profileDir} -RedirectStandardOutput $out -RedirectStandardError $err
    $lines = Get-Content -Encoding utf8 -LiteralPath $out,$err
    $summary = [regex]::Match(($lines -join [Environment]::NewLine),'(\d+) checks / 0 failures')
    if ($process.ExitCode -ne 0 -or ($lines -match 'ERROR|WARNING|FAIL:') -or ($name -ne 'title' -and -not $summary.Success)) {
        throw "Probe $name failed. See $profileDir"
    }
    $count = if ($summary.Success) { [int]$summary.Groups[1].Value } else { 0 }
    Write-Host "Passed $name ($count)"
    $count
}
if ($results.Count -ne $cases.Count) { throw 'Incomplete package checks' }
Write-Host "$($results.Count - 1) suites and title startup passed. $(($results | Measure-Object -Sum).Sum) checks."
Get-FileHash -LiteralPath $zip | Format-List Hash,Path
