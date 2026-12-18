#Requires -Version 7.0
[CmdletBinding()]
param([switch]$Verify)
. (Join-Path $PSScriptRoot 'Common.ps1')
$templates = Join-Path $root '.local/templates/windows_release_x86_64.exe'
if (-not (Test-Path -LiteralPath $templates)) { throw 'Run pwsh -File tools/Setup.ps1 -WithTemplates first.' }
$dir = Join-Path $root 'dist/EmberOutpost-Win64'
New-Item -ItemType Directory -Path $dir -Force | Out-Null
Import-EmberProject
$exe = Join-Path $dir 'EmberOutpost.exe'
Invoke-EmberGodot 'export' @('--headless','--export-release','Windows x64',$exe)
Copy-Item -LiteralPath (Join-Path $root 'licenses') -Destination $dir -Recurse -Force
Copy-Item -LiteralPath (Join-Path $root 'docs/PLAY.txt') -Destination $dir -Force
Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Compatibility.cmd') -Destination $dir -Force
foreach ($file in $releaseFiles) {
    if (-not (Test-Path -LiteralPath (Join-Path $dir $file))) { throw "Missing file $file" }
}
if ($Verify) {
    Test-EmberExport -Directory $dir -Profile 'win-compat' -Compatibility
    Test-EmberExport -Directory $dir -Profile 'win-vulkan' -Repeat -Screenshots
    Test-EmberExport -Directory $dir -Profile 'win-survival-compat' -Survival -Compatibility
    Test-EmberExport -Directory $dir -Profile 'win-survival' -Survival -Screenshots
    Test-EmberExport -Directory $dir -Profile 'win-lab-compat' -Lab -Compatibility
    Test-EmberExport -Directory $dir -Profile 'win-lab' -Lab -Screenshots
}
$archive = Join-Path $root 'dist/EmberOutpost-Win64.zip'
New-EmberArchive -Directory $dir -Archive $archive
