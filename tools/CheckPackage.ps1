#Requires -Version 7.0
[CmdletBinding()]
param([switch]$RealTime)
. (Join-Path $PSScriptRoot 'Common.ps1')
$archive = Join-Path $root 'dist/EmberOutpost-Win64.zip'
$source = Join-Path $root 'dist/EmberOutpost-Win64'
$expected = ((Get-Content -LiteralPath "$archive.sha256" -Raw) -split '\s+')[0]
if ((Get-FileHash -LiteralPath $archive).Hash -ne $expected) { throw 'Archive checksum mismatch.' }
$folder = Join-Path $root '.local/解压测试 Win64'
Expand-Archive -LiteralPath $archive -DestinationPath $folder -Force
$dir = Join-Path $folder 'EmberOutpost-Win64'
$files = $releaseFiles
foreach ($file in $files) {
    if ((Get-FileHash -LiteralPath (Join-Path $dir $file)).Hash -ne (Get-FileHash -LiteralPath (Join-Path $source $file)).Hash) {
        throw "Extracted data differs for $file"
    }
}
$zip = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    $entries = @($zip.Entries | Where-Object Name)
    if ($entries.Count -ne $files.Count) { throw 'Unexpected files in archive.' }
} finally { $zip.Dispose() }
Write-Host "Package verified, $($files.Count) matching files."
Test-EmberExport -Directory $dir -Profile 'unpacked' -RealTime:$RealTime
Test-EmberExport -Directory $dir -Profile 'unpacked-survival' -Survival -RealTime:$RealTime
Test-EmberExport -Directory $dir -Profile 'unpacked-lab' -Lab -RealTime:$RealTime
