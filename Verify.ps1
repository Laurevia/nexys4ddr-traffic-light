$ErrorActionPreference = "Stop"
$base = $PSScriptRoot
$n = 0
foreach ($line in Get-Content -Encoding UTF8 -LiteralPath (Join-Path $base 'SHA256SUMS.txt')) {
    if ($line -notmatch '^([a-f0-9]{64})  (.+)$') { throw "Invalid manifest line" }
    $expected = $Matches[1]
    $name = $Matches[2]
    $path = Join-Path $base $name
    if ((Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash -ne $expected) { throw "Mismatch: $name" }
    $n++
}
if (!$n) { throw "No manifest entries" }
Write-Host "SHA256_PASS $n files"
