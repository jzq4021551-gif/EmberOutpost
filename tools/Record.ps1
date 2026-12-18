#Requires -Version 7.0
[CmdletBinding()]
param([string]$FFmpeg,[switch]$Survival)
. (Join-Path $PSScriptRoot 'Common.ps1')
$raw = Join-Path $root '.local/playthrough.avi'
$media = Join-Path $root 'docs/media'
New-Item -ItemType Directory -Path $media -Force | Out-Null
$mp4 = Join-Path $media 'EmberOutpost.mp4'
if ($Survival) { $mp4 = Join-Path $media 'Survival.mp4' }
Import-EmberProject
$arguments = @('--windowed','--position','-2400,0','--resolution','1440x810','--disable-vsync',
    '--write-movie',$raw,'--fixed-fps','60','--quit-after','6900','--','--verify','--showcase')
if ($Survival) { $arguments += '--survival' }
Invoke-EmberGodot 'playthrough-movie' $arguments 'VERIFY_COMPLETE failures=0'
if (-not (Test-Path -LiteralPath $raw)) { throw 'Movie writer did not produce an AVI.' }
Write-Host "Recorded $raw"
if ($FFmpeg) {
    $filter = 'scale=in_range=full:out_range=tv:in_color_matrix=bt601:out_color_matrix=bt709,format=yuv420p'
    $convert = @('-hide_banner','-loglevel','warning','-y','-i',$raw,'-vf',$filter,
        '-c:v','libx264','-crf','18','-preset','medium','-threads','8','-colorspace','bt709',
        '-color_primaries','bt709','-color_trc','bt709','-c:a','aac','-b:a','192k','-movflags','+faststart',$mp4)
    & $FFmpeg @convert *> (Join-Path $logs 'movie-convert.log')
    if ($LASTEXITCODE -ne 0) { throw 'Encoding failed. Check .local/logs/movie-convert.log' }
    & $FFmpeg -hide_banner -loglevel error -xerror -i $mp4 -f null -
    if ($LASTEXITCODE -ne 0) { throw 'The MP4 could not be decoded.' }
    Write-Host "Decoded $mp4 successfully"
}
