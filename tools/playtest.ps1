[CmdletBinding()]
param(
    [string] $Godot = 'godot',
    [switch] $Matrix,
    [switch] $Export
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $root
try {
    $suites = @('smoke', 'combat', 'borrow', 'front', 'pattern', 'save_store', 'relics',
        'journey', 'pilgrimage', 'expedition', 'routes', 'boss', 'controls', 'rescue',
        'stale', 'oath', 'marathon', 'package', 'weave', 'voyage', 'tide_foes',
        'tide_regions', 'tide_ui', 'relay', 'sea_run', 'lastlight', 'belltower', 'cindertide_story', 'sails', 'reed_cart', 'river',
        'foundry_lesson', 'foundry', 'city_kitchen', 'mornings', 'citadel', 'lamps', 'trials', 'shelf')
    function Invoke-GameProbe {
        param([string] $Suite, [string[]] $Extra = @())
        $lines = & $Godot --headless --path game --fixed-fps 60 --quit-after 300000 --script "res://tests/$Suite.gd" @Extra 2>&1
        $code = $LASTEXITCODE
        $lines | ForEach-Object { Write-Host $_ }
        if ($code -ne 0 -or ($lines -match 'ERROR|WARNING|FAIL:') -or -not ($lines -match 'checks / 0 failures')) {
            throw "Regression in $Suite"
        }
    }
    foreach ($suite in $suites) { Invoke-GameProbe -Suite $suite }
    if ($Matrix) {
        Invoke-GameProbe -Suite 'marathon' -Extra @('--', '--matrix')
        Invoke-GameProbe -Suite 'sea_run' -Extra @('--', '--matrix')
        Invoke-GameProbe -Suite 'trials' -Extra @('--', '--matrix')
        Invoke-GameProbe -Suite 'save_store' -Extra @('--', '--stress')
    }
    if ($Export) {
        $folder = 'build/M20-Win64'
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        $log = & $Godot --headless --path game --export-release Windows ../build/M20-Win64/BorrowedBlade-M20.exe 2>&1
        if ($LASTEXITCODE -ne 0 -or ($log -match 'ERROR')) {
            $log | ForEach-Object { Write-Host $_ }
            throw 'Export failed'
        }
        & $Godot --headless --path game --script res://tests/notices.gd
        if ($LASTEXITCODE -ne 0) { throw 'Engine license notices missing' }
        Copy-Item -LiteralPath docs/06_qa/play-m20.txt -Destination "$folder/README.txt"
        $zip = 'build/BorrowedBlade-M20-Win64.zip'
        $files = @("$folder/BorrowedBlade-M20.exe","$folder/Godot-Notices.txt","$folder/README.txt")
        $other = Get-ChildItem -LiteralPath $folder | Where-Object { "$folder/$($_.Name)" -notin $files }
        if ($other) { throw 'Use a clean build/M20-Win64 folder before packaging' }
        Compress-Archive -LiteralPath $folder -DestinationPath $zip -Force
        Get-FileHash -LiteralPath $zip
    }
} finally {
    Pop-Location
}
