#Requires -Version 7.0
[CmdletBinding()]
param([switch]$WithTemplates)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$local = Join-Path $root '.local'
$editor = Join-Path $local 'tools'
$templates = Join-Path $local 'templates'
$base = 'https://github.com/godotengine/godot/releases/download/4.8-stable'
New-Item -ItemType Directory -Force -Path $editor,$templates,(Join-Path $local 'logs'),(Join-Path $local 'shots') | Out-Null

function Get-EmberArchive {
    param([string]$File,[string]$Asset,[string]$Hash)
    if ((Test-Path -LiteralPath $File) -and (Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -eq $Hash) {
        Write-Host "Verified archive $File"
        return
    }
    Write-Host "Downloading $Asset"
    & curl.exe --fail --location --show-error --retry 3 --connect-timeout 30 --output "$File.partial" "$base/$Asset"
    if ($LASTEXITCODE -ne 0) { throw "Unable to download $Asset" }
    if ((Get-FileHash -LiteralPath "$File.partial" -Algorithm SHA256).Hash -ne $Hash) { throw "SHA-256 mismatch for $Asset" }
    Copy-Item -LiteralPath "$File.partial" -Destination $File -Force
    Remove-Item -LiteralPath "$File.partial"
}
function Expand-EmberFiles {
    param([string]$File,[string]$Target,[string[]]$Names)
    $archive = [IO.Compression.ZipFile]::OpenRead($File)
    try {
        foreach ($name in $Names) {
            $item = $archive.GetEntry($name)
            if (-not $item) { throw "No entry $name" }
            $output = Join-Path $Target ([IO.Path]::GetFileName($name))
            if ((Test-Path -LiteralPath $output) -and (Get-Item -LiteralPath $output).Length -eq $item.Length) {
                $inputStream = $item.Open()
                $hasher = [Security.Cryptography.SHA256]::Create()
                try {
                    $wanted = [BitConverter]::ToString($hasher.ComputeHash($inputStream)).Replace('-','')
                } finally {
                    $inputStream.Dispose()
                    $hasher.Dispose()
                }
                if ($wanted -eq (Get-FileHash -LiteralPath $output).Hash) { continue }
            }
            [IO.Compression.ZipFileExtensions]::ExtractToFile($item,$output,$true)
        }
    } finally { $archive.Dispose() }
}
function Test-EmberTools {
    param([string]$Folder,[hashtable]$Digests)
    foreach ($item in $Digests.GetEnumerator()) {
        $path = Join-Path $Folder $item.Key
        if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-FileHash -LiteralPath $path).Hash -ne $item.Value) { return $false }
    }
    return $true
}
# Pin the selected files too. Once extracted, the large multi-platform
# template archive is disposable and subsequent setup works offline.
$editorFiles = @{
    'Godot_v4.8-stable_win64.exe'='8C7728414C31641C0CE9411DC0E00F2F06915890D7FBF94E63B6592379EE491C'
    'Godot_v4.8-stable_win64_console.exe'='ED6B4FF9746751385A42427BC2000307002A220D3672A9AED9C0FEA44669527E'
}
if (-not (Test-EmberTools $editor $editorFiles)) {
    $godot = Join-Path $local 'godot.zip'
    Get-EmberArchive $godot 'Godot_v4.8-stable_win64.exe.zip' 'a7e86c1dcbf8a1846f5f26c3d35a2bdd222459b5fc74c52f13f4422941e38001'
    Expand-EmberFiles $godot $editor $editorFiles.Keys
    if (-not (Test-EmberTools $editor $editorFiles)) { throw 'Editor verification failed.' }
}
if ($WithTemplates) {
    $templateFiles = @{
        'version.txt'='E176CFDCA00931C30C1F60A3958FD0003733C662B59E8D60E551C20C71373D4F'
        'windows_debug_x86_64.exe'='041D12F97EB9EC348C6D83C0797F8555B0443F3967E277D2997A2476DC1F185E'
        'windows_release_x86_64.exe'='582330ED96D4981BC408E6DB5CF2C46033C5E46C43254F229A6AB1EE1711F9EB'
    }
    if (-not (Test-EmberTools $templates $templateFiles)) {
        $tpz = Join-Path $local 'templates.tpz'
        Get-EmberArchive $tpz 'Godot_v4.8-stable_export_templates.tpz' 'b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78'
        $members = $templateFiles.Keys | ForEach-Object { 'templates/'+$_ }
        Expand-EmberFiles $tpz $templates $members
        if (-not (Test-EmberTools $templates $templateFiles)) { throw 'Template verification failed.' }
    }
}
& (Join-Path $editor 'Godot_v4.8-stable_win64_console.exe') --version
if ($LASTEXITCODE -ne 0) { throw 'Unable to start local editor' }
