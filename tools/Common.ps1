#Requires -Version 7.0
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$project = Join-Path $root 'game'
$logs = Join-Path $root '.local/logs'
$godotExe = Join-Path $root '.local/tools/Godot_v4.8-stable_win64_console.exe'
$releaseFiles = @('EmberOutpost.exe','EmberOutpost.pck','PLAY.txt','Compatibility.cmd',
    'licenses/ASSETS.md','licenses/Godot-LICENSE.txt','licenses/Godot-COPYRIGHT.txt',
    'licenses/NotoSansSC-OFL.txt','licenses/BarlowCondensed-OFL.txt')

function New-EmberArchive {
    param([string]$Directory,[string]$Archive)
    # Do not include previous releases or unrelated files extracted beside the game.
    $stream = [IO.File]::Create($Archive)
    try {
        $zip = [IO.Compression.ZipArchive]::new($stream,[IO.Compression.ZipArchiveMode]::Create,$true)
        try {
            foreach ($item in $releaseFiles) {
                $file = Join-Path $Directory $item
                [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file,"EmberOutpost-Win64/$item") | Out-Null
            }
        } finally { $zip.Dispose() }
    } finally { $stream.Dispose() }
    $hash = Get-FileHash -LiteralPath $Archive -Algorithm SHA256
    Set-Content -LiteralPath "$Archive.sha256" -Encoding ascii -Value "$($hash.Hash.ToLowerInvariant())  EmberOutpost-Win64.zip"
    Write-Host "Built $Archive"
    Write-Host "SHA-256 $($hash.Hash)"
}
if (-not (Test-Path -LiteralPath $godotExe)) { throw 'Run pwsh -File tools/Setup.ps1 -WithTemplates first.' }
New-Item -ItemType Directory -Path $logs,(Join-Path $root '.local/shots') -Force | Out-Null

function Invoke-EmberGodot {
    param([string]$Name,[string[]]$Parameters,[string]$Expected='')
    $log = Join-Path $logs "$Name.log"
    $nativeLog = Join-Path $logs "$Name-engine.log"
    Write-Host "Running $Name"
    & $godotExe --path $project --log-file $nativeLog @Parameters *> $log
    $code = $LASTEXITCODE
    $output = Get-Content -LiteralPath $log -Raw
    $issues = Get-Content -LiteralPath $log | Select-String 'SCRIPT ERROR|SHADER ERROR|ERROR:|WARNING:|^FAIL '
    if ($code -ne 0 -or $issues -or ($Expected -and $output -notmatch $Expected)) {
        Get-Content -LiteralPath $log -Tail 45 | Write-Host
        throw "$Name failed with code $code. See $log"
    }
    if ($Expected) {
        Get-Content -LiteralPath $log | Select-String $Expected | ForEach-Object {Write-Host $_.Line}
    }
}
function Import-EmberProject {
    Invoke-EmberGodot -Name 'import' -Parameters @('--headless','--import')
}
function Test-EmberExport {
    param([string]$Directory,[string]$Profile,[switch]$Compatibility,[switch]$Repeat,[switch]$RealTime,[switch]$Screenshots,[switch]$Quiet,[switch]$Survival,[switch]$Lab)
    $logFile = Join-Path $logs "$Profile.log"
    $exe = Join-Path $Directory 'EmberOutpost.exe'
    $arguments = '--log-file "'+$logFile+'" --windowed --audio-driver Dummy --position -3000,80 --disable-vsync'
    if ($Quiet) { $arguments += ' --headless' }
    if ($Compatibility) {
        $arguments += ' --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x800'
    } else {
        $arguments += ' --resolution 1600x900'
    }
    if (-not $RealTime) { $arguments += ' --fixed-fps 60' }
    $arguments += ' --quit-after 24500 -- --verify'
    if ($Survival) { $arguments += ' --survival' }
    if ($Lab) { $arguments += ' --lab' }
    if ($Repeat) { $arguments += ' --repeat' }
    if ($RealTime) { $arguments += ' --timing' }
    if ($Screenshots) { $arguments += ' --screenshots' }
    Write-Host "Running Windows build in $Profile"
    $proc = Start-Process -FilePath $exe -WorkingDirectory $Directory -ArgumentList $arguments -WindowStyle Hidden -PassThru
    if (-not $proc.WaitForExit(240000)) {
        throw "Verification is still running (pid $($proc.Id)). Check $logFile"
    }
    $proc.Refresh()
    $output = Get-Content -LiteralPath $logFile -Raw
    if ($proc.ExitCode -ne 0 -or $output -match 'ERROR:|SCRIPT ERROR|WARNING:|FAIL ' -or $output -notmatch 'VERIFY_COMPLETE failures=0') {
        Write-Host $output
        throw "Export test failed. See $logFile"
    }
    Write-Host $output
}
