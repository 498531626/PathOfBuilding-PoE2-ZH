#Requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$Results,
    [switch]$Strict
)
$ErrorActionPreference = 'Stop'
$base = (Resolve-Path -LiteralPath $Results).Path
$dir = Join-Path $base 'zh'
$report = Join-Path $base 'audit'
if (Test-Path -LiteralPath $report) { throw 'Use a new report directory' }
$entry = Join-Path $dir 'Launch.lua'
$original = Join-Path $dir 'Launch.original'
if (!(Test-Path -LiteralPath "$dir/example.xml") -or !(Test-Path -LiteralPath $original) -or
    (Get-Content -LiteralPath "$dir/probe.log" -Tail 1) -ne 'done') { throw 'Run verify.ps1 first in an isolated test directory' }
if ((Get-FileHash $original).Hash -ne (Get-FileHash "$PSScriptRoot/../../src/Launch.lua").Hash) { throw 'Wrong test launch script' }
foreach ($item in Get-Content "$PSScriptRoot/overlay.txt") {
    if ($item -ne 'Launch.lua' -and (Get-FileHash "$dir/$item").Hash -ne (Get-FileHash "$PSScriptRoot/../../src/$item").Hash) {
        throw "Source changed since validation: $item"
    }
}
New-Item -Type Directory -Path "$report/screens" | Out-Null
python "$PSScriptRoot/audit.py" collect $base
if ($LASTEXITCODE) { throw 'Source inventory failed' }
$prior = @(Get-ChildItem "$dir/SimpleGraphic/Screenshots/*.jpg" | ForEach-Object Name)
$backup = [IO.File]::ReadAllBytes($entry)
try {
    Copy-Item -LiteralPath $original -Destination $entry
    foreach ($file in 'hidden.lua','audit.lua') {
        Add-Content -LiteralPath $entry -Value ([Environment]::NewLine + (Get-Content "$PSScriptRoot/$file" -Raw -Encoding utf8)) -Encoding utf8
    }
    $app = Start-Process -FilePath "$dir/Path of Building-PoE2.exe" -WorkingDirectory $dir -WindowStyle Hidden -PassThru
    if (-not $app.WaitForExit(240000)) {
        $app.Kill()
        $app.WaitForExit()
        throw 'Isolated audit timed out'
    }
    if ($app.ExitCode -ne 0) { throw "Audit process failed $($app.ExitCode)" }
} finally {
    [IO.File]::WriteAllBytes($entry,$backup)
}
Get-ChildItem "$dir/SimpleGraphic/Screenshots/*.jpg" | Where-Object Name -NotIn $prior | Copy-Item -Destination "$report/screens"
$extra = if ($Strict) { @('--strict') } else { @() }
python "$PSScriptRoot/audit.py" report $base @extra
if ($LASTEXITCODE) { throw "See audit report in $report" }
