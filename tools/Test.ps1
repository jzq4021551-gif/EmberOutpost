#Requires -Version 7.0
[CmdletBinding()]
param([switch]$Graphics,[switch]$Quick)
. (Join-Path $PSScriptRoot 'Common.ps1')
Import-EmberProject
$fast = @('--headless','--fixed-fps','60')
Invoke-EmberGodot 'battle_check' ($fast + @('--quit-after','66000','res://tests/battle_check.tscn')) 'BATTLE_CHECK complete failures=0'
Invoke-EmberGodot 'flow_check' ($fast + @('--quit-after','9500','res://tests/flow_check.tscn')) 'FLOW_CHECK complete failures=0'
Invoke-EmberGodot 'audio_check' @('--headless','--quit-after','1600','res://tests/audio_check.tscn') 'AUDIO_CHECK complete failures=0'
Invoke-EmberGodot 'horde_check' ($fast + @('--quit-after','6500','res://tests/horde_check.tscn')) 'HORDE_CHECK complete failures=0'
Invoke-EmberGodot 'field_check' ($fast + @('--quit-after','1000','--script','res://tests/field_check.gd')) 'FIELD_CHECK failures=0'
Invoke-EmberGodot 'survival_check' ($fast + @('--quit-after','3500','res://tests/survival_check.tscn')) 'SURVIVAL_CHECK complete failures=0'
Invoke-EmberGodot 'profile_check' ($fast + @('--quit-after','1200','res://tests/profile_check.tscn')) 'PROFILE_CHECK complete failures=0'
Invoke-EmberGodot 'loadout_check' ($fast + @('--quit-after','5500','res://tests/loadout_check.tscn')) 'LOADOUT_CHECK complete failures=0'
Invoke-EmberGodot 'shelter_check' ($fast + @('--quit-after','5000','res://tests/shelter_check.tscn')) 'SHELTER_CHECK complete failures=0'
Invoke-EmberGodot 'evacuation' ($fast + @('--quit-after','9000','--','--verify','--survival')) 'VERIFY_COMPLETE failures=0'
Invoke-EmberGodot 'lab_check' ($fast + @('--quit-after','1800','res://tests/lab_check.tscn')) 'LAB_CHECK complete failures=0'
Invoke-EmberGodot 'mutant_check' ($fast + @('--quit-after','18000','res://tests/mutant_check.tscn')) 'MUTANT_CHECK complete failures=0'
Invoke-EmberGodot 'mod_check' ($fast + @('--quit-after','4500','res://tests/mod_check.tscn')) 'MOD_CHECK complete failures=0'
Invoke-EmberGodot 'lab_run' ($fast + @('--quit-after','11000','--','--verify','--lab')) 'VERIFY_COMPLETE failures=0'
Invoke-EmberGodot 'mission_check' ($fast + @('--quit-after','2200','res://tests/mission_check.tscn')) 'MISSION_CHECK complete failures=0'
if (-not $Quick) {
    Invoke-EmberGodot 'navigation_check' ($fast + @('--quit-after','68000','res://tests/navigation_check.tscn')) 'NAVIGATION_CHECK total=270 .*failures=0'
    Invoke-EmberGodot 'campaign' ($fast + @('--quit-after','19500','--','--verify','--repeat')) 'VERIFY_COMPLETE failures=0'
    foreach ($hz in 30,144) {
        $clock = @('--headless','--fixed-fps',"$hz",'--quit-after','23000')
        Invoke-EmberGodot "flow-$hz" ($clock + @('res://tests/flow_check.tscn')) 'FLOW_CHECK complete failures=0'
        Invoke-EmberGodot "cadence-$hz" ($clock + @('--','--verify')) 'VERIFY_COMPLETE failures=0'
        Invoke-EmberGodot "survival-$hz" ($clock + @('--','--verify','--survival')) 'VERIFY_COMPLETE failures=0'
        Invoke-EmberGodot "lab-$hz" ($clock + @('--','--verify','--lab')) 'VERIFY_COMPLETE failures=0'
    }
}
if ($Graphics) {
    $display = @('--windowed','--position','-2400,30','--disable-vsync','--audio-driver','Dummy','--fixed-fps','60','--quit-after','7500')
    Invoke-EmberGodot 'arms' ($display + @('--resolution','1280x720','res://tests/scout.tscn','--','--arms')) 'pistol_ads png=0'
    Invoke-EmberGodot 'graphics' ($display + @('--resolution','1600x900','res://tests/flow_check.tscn')) 'FLOW_CHECK complete failures=0'
    Invoke-EmberGodot 'graphics-survival' ($display + @('--resolution','1600x900','--','--verify','--survival','--screenshots')) 'VERIFY_COMPLETE failures=0'
    Invoke-EmberGodot 'graphics-night' ($display + @('--resolution','1600x900','res://tests/survival_check.tscn')) 'SURVIVAL_CHECK complete failures=0'
    Invoke-EmberGodot 'graphics-shelter' ($display + @('--resolution','960x540','res://tests/shelter_check.tscn')) 'SHELTER_CHECK complete failures=0'
    Invoke-EmberGodot 'graphics-lab' ($display + @('--resolution','1600x900','--','--verify','--lab','--screenshots')) 'VERIFY_COMPLETE failures=0'
}
Write-Host "Checks passed. Logs in $logs"
