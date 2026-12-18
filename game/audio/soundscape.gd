extends Node3D

## Original PCM sources are built by tools/sound_design.py. Limit simultaneous
## voices and attenuation so a full group cannot drown out weapon cues.
const VOLUMES := {
	"slam":-9.5,
	"pistol_quiet":-14.8, "rifle_quiet":-16.7,
	"cache":-14.0, "heal":-14.0, "radio":-16.0, "beacon":-16.0, "discard":-18.0,
	"pistol":-8.6, "rifle":-11.1, "mag_in":-9.2, "mag_out":-11.7, "equip":-11.4,
	"empty":-9.0, "step":-16.2, "run":-13.1, "hit":-9.7, "critical":-8.4, "bash":-7.9,
	"stone":-10.2, "swing":-12.6, "hover":-24.0, "click":-17.4, "clear":-15.0, "alarm":-15.2,
	"won":-11.5, "lost":-12.4, "groan":-9.2, "snarl":-11.3, "pain":-9.9
}
const BED := ["wind","theme","danger","lab_air"]
var laboratory := false
var sounds: Dictionary = {}
var tracks: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var spatial_pool: Array[AudioStreamPlayer3D] = []
var ui_pool: Array[AudioStreamPlayer] = []
var mode := "title"
var rng := RandomNumberGenerator.new()
var intensity := 0.0
var stopping := false

func _ready() -> void:
	name = "Soundscape"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.5
	AudioServer.add_bus_effect(0,limiter,0)
	for key in VOLUMES.keys()+BED:
		var data := load("res://audio/sounds/"+key+".wav") as AudioStreamWAV
		sounds[key] = data
		if key in BED:
			data.loop_mode = AudioStreamWAV.LOOP_FORWARD
			data.loop_end = roundi(data.get_length()*data.mix_rate)
			var layer := AudioStreamPlayer.new()
			layer.stream = data
			layer.name = key
			layer.volume_db = -60
			add_child(layer)
			layer.play()
			tracks[key] = layer
	for i in 21:
		var sample := AudioStreamPlayer.new()
		if i<17:
			sample.process_mode = Node.PROCESS_MODE_PAUSABLE
			pool.append(sample)
		else:
			ui_pool.append(sample)
		add_child(sample)
	for i in 13:
		var sample := AudioStreamPlayer3D.new()
		sample.process_mode = Node.PROCESS_MODE_PAUSABLE
		sample.max_distance = 32
		sample.unit_size = 4.7
		sample.max_db = 0
		sample.panning_strength = 1.19
		spatial_pool.append(sample)
		add_child(sample)

func change(page: String) -> void:
	mode = page
	if page=="title":
		laboratory = false
	if page in ["title","won","lost"]:
		clear_combat()
	if page in ["won","lost"]:
		play(page,true)
	if page=="playing":
		for p in ui_pool:
			p.stop()

func clear_combat() -> void:
	for player in pool:
		player.stop()
	for player in spatial_pool:
		player.stop()

func stop_all() -> void:
	if stopping:
		return
	stopping = true
	for player in get_children():
		player.stream_paused = false
		player.stop()
		player.stream = null

func _exit_tree() -> void:
	stop_all()
	if AudioServer.get_bus_effect_count(0)>0 and AudioServer.get_bus_effect(0,0) is AudioEffectHardLimiter:
		AudioServer.remove_bus_effect(0,0)

func _process(dt: float) -> void:
	var wind := -24.0 if mode=="title" else (-31.0 if mode=="paused" else -21.4)
	var music := -13.2 if mode=="title" else (-22.2 if mode in ["paused","lost","won"] else -58.0)
	var pulse := lerpf(-28.2,-16.1,intensity) if mode=="playing" else -61.0
	_mix("wind",-70.0 if laboratory else wind,dt)
	_mix("lab_air",wind-1.6 if laboratory else -70.0,dt)
	_mix("theme",music,dt)
	_mix("danger",pulse,dt)

func _mix(key: String, level: float, dt: float) -> void:
	var layer: AudioStreamPlayer = tracks[key]
	layer.volume_db = lerpf(layer.volume_db,level,1-exp(-4.2*dt))

func play(key: String, ui := false) -> void:
	var list := ui_pool if ui else pool
	if stopping or not sounds.has(key):
		return
	var pick: AudioStreamPlayer = list.front()
	var end := INF
	for p in list:
		if not p.playing:
			pick = p
			break
		var left := p.stream.get_length()-p.get_playback_position()
		if left<end:
			end = left
			pick = p
	pick.stream = sounds[key]
	pick.volume_db = VOLUMES[key]
	pick.pitch_scale = 1.0 if ui else rng.randf_range(.967,1.046)
	if key in ["step","run"]:
		pick.pitch_scale = rng.randf_range(.866,1.184)
	pick.play()

func emit_at(key: String, point: Vector3) -> void:
	if stopping:
		return
	for p in spatial_pool:
		if not p.playing:
			var moving := key=="shuffle"
			p.stream = sounds["step" if moving else key]
			p.global_position = point
			p.volume_db = -21.0 if moving else VOLUMES[key]
			p.pitch_scale = rng.randf_range(.61,.784) if moving else rng.randf_range(.813,1.169)
			p.play()
			break
