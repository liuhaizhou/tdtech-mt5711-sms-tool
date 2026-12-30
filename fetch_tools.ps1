# Download and verify official PuTTY and Zadig (not bundled in this repo)
# Run: powershell -NoProfile -ExecutionPolicy Bypass -File fetch_tools.ps1

$ErrorActionPreference = 'Stop'
$out = Join-Path $PSScriptRoot 'third_party'
New-Item -ItemType Directory -Force -Path $out | Out-Null

$putty = Join-Path $out 'putty.exe'
$sums  = Join-Path $out 'sha256sums.txt'
$zadig = Join-Path $out 'zadig-2.9.exe'

Write-Host '=== PuTTY 0.85 (official) ==='
Invoke-WebRequest -Uri 'https://the.earth.li/~sgtatham/putty/latest/w64/putty.exe' -OutFile $putty -UseBasicParsing -TimeoutSec 90
Invoke-WebRequest -Uri 'https://the.earth.li/~sgtatham/putty/latest/sha256sums' -OutFile $sums -UseBasicParsing -TimeoutSec 90
$local = (Get-FileHash $putty -Algorithm SHA256).Hash.ToLower()
$line  = (Select-String -Path $sums -Pattern 'w64/putty\.exe$' | Select-Object -First 1).Line
$expected = $line.Split(' ')[0].ToLower()
if ($local -ne $expected) { throw "PuTTY SHA256 mismatch: $local vs $expected" }
Write-Host "OK SHA256=$local"

Write-Host '=== Zadig 2.9 (official GitHub release) ==='
Invoke-WebRequest -Uri 'https://github.com/pbatard/libwdi/releases/download/v1.5.1/zadig-2.9.exe' -OutFile $zadig -UseBasicParsing -TimeoutSec 90
$sig = Get-AuthenticodeSignature $zadig
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Akeo Consulting') {
    throw "Zadig signature check failed: $($sig.Status) / $($sig.SignerCertificate.Subject)"
}
Write-Host "OK SIGNER=$($sig.SignerCertificate.Subject)"
Write-Host "Done. Files saved in $out"
