#Requires -Version 7.0
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$archive = Join-Path $dist 'EmberOutpost-Source.zip'
# Deliberately exclude caches, editor state, local executables and the separate movie.
$files = @(
    Get-Item -LiteralPath (Join-Path $root '.gitignore'), (Join-Path $root 'README.md') -Force
    Get-Item -LiteralPath (Join-Path $root '.gitattributes') -Force -ErrorAction SilentlyContinue
    Get-ChildItem -LiteralPath (Join-Path $root 'game') -File -Recurse -Force |
        Where-Object { $_.FullName -notmatch '[/\\]\.godot[/\\]' -and $_.Extension -in @(
            '.cfg','.gd','.gdshader','.godot','.import','.svg','.tres','.tscn','.ttf','.uid','.wav') }
    Get-ChildItem -LiteralPath (Join-Path $root 'licenses') -File | Where-Object Extension -In @('.md','.txt')
    Get-ChildItem -LiteralPath (Join-Path $root 'tools') -File |
        Where-Object Extension -In @('.ps1','.py','.cmd','.txt')
    Get-ChildItem -LiteralPath (Join-Path $root 'docs') -File -Recurse |
        Where-Object Extension -In @('.md','.txt','.png')
)
$stream = [IO.File]::Create($archive)
try {
    $zip = [IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create,$true)
    try {
        foreach ($file in $files) {
            $rel = [IO.Path]::GetRelativePath($root,$file.FullName).Replace('\','/')
            $entry = 'EmberOutpost-Source/'+$rel
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file.FullName,$entry) | Out-Null
        }
    } finally { $zip.Dispose() }
} finally { $stream.Dispose() }
$hash = Get-FileHash -LiteralPath $archive -Algorithm SHA256
Set-Content -LiteralPath "$archive.sha256" -Encoding ascii -Value "$($hash.Hash.ToLowerInvariant())  EmberOutpost-Source.zip"
Write-Host "Packed $($files.Count) files into $archive"
Write-Host "SHA-256 $($hash.Hash)"
