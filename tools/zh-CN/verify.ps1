#Requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$EnglishZip,
    [Parameter(Mandatory)][string]$Results,
    [string]$ChineseZip,
    [switch]$StrictLocalization
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$zip = (Resolve-Path -LiteralPath $EnglishZip).Path
$expected = (Get-Content "$PSScriptRoot/baseline.json" -Raw | ConvertFrom-Json).digest
if ((Get-FileHash -LiteralPath $zip).Hash -ne $expected) { throw 'Expected official baseline portable ZIP' }
if (Test-Path -LiteralPath $Results) { throw 'Choose a new directory for this run' }
$base = (New-Item -ItemType Directory -Path $Results).FullName
$hideWindow = Get-Content -LiteralPath "$PSScriptRoot/hidden.lua" -Raw -Encoding utf8
$probe = $hideWindow + [Environment]::NewLine + (Get-Content -LiteralPath "$PSScriptRoot/probe.lua" -Raw -Encoding utf8)
foreach ($lang in 'en','zh') {
    $dir = (New-Item -ItemType Directory -Path "$base/$lang").FullName
    $package = if ($lang -eq 'zh' -and $ChineseZip) { (Resolve-Path -LiteralPath $ChineseZip).Path } else { $zip }
    tar.exe -xf $package -C $dir
    if ($LASTEXITCODE) { throw 'Unzip failed' }
    if ($lang -eq 'zh') {
        foreach ($file in (Get-Content -LiteralPath "$PSScriptRoot/overlay.txt")) {
            if ($file -ne "Launch.lua" -and $file -notmatch '^(Classes|Modules|Localization)/[A-Za-z0-9_-]+\.(lua|png|txt)$') { throw "Invalid overlay $file" }
            New-Item -ItemType Directory -Force -Path (Split-Path "$dir/$file") | Out-Null
            if ($ChineseZip) {
                if ((Get-FileHash "$repo/src/$file").Hash -ne (Get-FileHash "$dir/$file").Hash) { throw "Incorrect overlay $file" }
            } else {
                Copy-Item -LiteralPath "$repo/src/$file" -Destination "$dir/$file"
            }
        }
    }
    Copy-Item -LiteralPath "$dir/Launch.lua" -Destination "$dir/Launch.original"
    Add-Content -LiteralPath "$dir/Launch.lua" -Value ([Environment]::NewLine + $probe) -Encoding utf8
    $proc = Start-Process -FilePath "$dir/Path of Building-PoE2.exe" -WorkingDirectory $dir -WindowStyle Hidden -PassThru
    if (-not $proc.WaitForExit(90000)) {
        $proc.Kill()
        throw "Timeout for isolated $lang probe"
    }
    Get-Content -LiteralPath "$dir/probe.log"
    if ((Get-Content -LiteralPath "$dir/probe.log" -Tail 1) -ne 'done') { throw "Probe failed for $lang" }
}
foreach ($file in 'baseline-values.txt','baseline.xml','baseline.txt','example.xml','example.txt','reloaded.xml','example-values.txt','reloaded-values.txt') {
    if ((Get-FileHash "$base/en/$file").Hash -ne (Get-FileHash "$base/zh/$file").Hash) { throw "Mismatch in $file" }
    Write-Output "Identical $file"
}
$exchange = $hideWindow + [Environment]::NewLine + (Get-Content -LiteralPath "$PSScriptRoot/exchange.lua" -Raw -Encoding utf8)
foreach ($leg in 1,2) {
    foreach ($lang in 'en','zh') {
        $dir = "$base/$lang"
        $other = if ($lang -eq 'en') { 'zh' } else { 'en' }
        $origin = if ($leg -eq 1) { 'example' } else { 'leg1' }
        foreach ($ext in 'xml','txt') {
            Copy-Item -LiteralPath "$base/$other/$origin.$ext" -Destination "$dir/in.$ext"
        }
        Copy-Item -LiteralPath "$dir/Launch.original" -Destination "$dir/Launch.lua"
        Add-Content -LiteralPath "$dir/Launch.lua" -Value ([Environment]::NewLine + $exchange) -Encoding utf8
        Set-Content -LiteralPath "$dir/exchange.log" -Value 'starting'
        $proc = Start-Process -FilePath "$dir/Path of Building-PoE2.exe" -WorkingDirectory $dir -WindowStyle Hidden -PassThru
        if (-not $proc.WaitForExit(90000)) {
            $proc.Kill()
            throw "Timeout for $lang leg $leg"
        }
        $log = Get-Content "$dir/exchange.log" -Raw
        if ($log -ne 'done') { throw "Exchange $lang leg $leg failed $log" }
        foreach ($ext in 'xml','txt') {
            Copy-Item -LiteralPath "$dir/out.$ext" -Destination "$dir/leg$leg.$ext"
            $changes = Compare-Object (Get-Content "$base/en/example-values.txt") (Get-Content "$dir/out-$ext-values.txt")
            if ($changes) { $changes | Out-File "$dir/diff-$leg-$ext.txt"; throw "Numeric difference $lang/$leg/$ext" }
            Write-Output "$other -> $lang leg $leg $ext identical numeric outputs"
        }
    }
    foreach ($ext in 'xml','txt') {
        if ((Get-FileHash "$base/en/leg$leg.$ext").Hash -ne (Get-FileHash "$base/zh/leg$leg.$ext").Hash) { throw "Cross-client mismatch $ext" }
    }
}

# Keep the functional comparison independent of the extra UI and tooltip enumeration.
& "$PSScriptRoot/audit.ps1" -Results $base -Strict:$StrictLocalization
