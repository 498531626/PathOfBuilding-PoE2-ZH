#Requires -Version 7.0
param(
    [Parameter(Mandatory)][string]$EnglishZip,
    [Parameter(Mandatory)][string]$Results
)
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$zip = (Resolve-Path -LiteralPath $EnglishZip).Path
$expected = '4dfb354faa4be433d7de7b48478b406c591117d24daab57d10a6db9d0ff96358'
if ((Get-FileHash -LiteralPath $zip).Hash -ne $expected) { throw 'Expected official v0.26.0 portable ZIP' }
if (Test-Path -LiteralPath $Results) { throw 'Choose a new directory for this run' }
$base = (New-Item -ItemType Directory -Path $Results).FullName
$probe = Get-Content -LiteralPath "$PSScriptRoot/probe.lua" -Raw -Encoding utf8
foreach ($lang in 'en','zh') {
    $dir = (New-Item -ItemType Directory -Path "$base/$lang").FullName
    tar.exe -xf $zip -C $dir
    if ($LASTEXITCODE) { throw 'Unzip failed' }
    if ($lang -eq 'zh') {
        foreach ($file in (Get-Content -LiteralPath "$PSScriptRoot/overlay.txt")) {
            if ($file -notmatch '^(Classes|Modules|Localization)/[A-Za-z0-9_-]+\.(lua|png|txt)$') { throw "Invalid overlay $file" }
            New-Item -ItemType Directory -Force -Path (Split-Path "$dir/$file") | Out-Null
            Copy-Item -LiteralPath "$repo/src/$file" -Destination "$dir/$file"
        }
    }
    Add-Content -LiteralPath "$dir/Launch.lua" -Value ([Environment]::NewLine + $probe) -Encoding utf8
    $proc = Start-Process -FilePath "$dir/Path of Building-PoE2.exe" -WorkingDirectory $dir -WindowStyle Hidden -PassThru
    if (-not $proc.WaitForExit(90000)) {
        $proc.Kill()
        throw "Timeout for isolated $lang probe"
    }
    Get-Content -LiteralPath "$dir/probe.log"
    if ((Get-Content -LiteralPath "$dir/probe.log" -Tail 1) -ne 'done') { throw "Probe failed for $lang" }
}
foreach ($file in 'baseline-values.txt','baseline.xml','baseline.txt','example.xml','example.txt','reloaded.xml') {
    if ((Get-FileHash "$base/en/$file").Hash -ne (Get-FileHash "$base/zh/$file").Hash) { throw "Mismatch in $file" }
    Write-Output "Identical $file"
}
