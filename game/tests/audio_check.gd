extends Node

const Game := preload("res://core/game.gd")
var app: Game
var failures := 0
var capture := AudioEffectCapture.new()
var pcm_peak := 0.0

func verify(good: bool, message: String) -> void:
	if not good:
		failures += 1
	print("PASS " if good else "FAIL ",message)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	capture.buffer_length = 1.8
	AudioServer.add_bus_effect(0,capture)
	app = Game.new()
	app.testing = true
	add_child(app)
	call_deferred("run")

func record(ms: int) -> Vector2:
	capture.clear_buffer()
	var until := Time.get_ticks_msec()+ms
	while Time.get_ticks_msec()<until:
		await get_tree().process_frame
	var count := capture.get_frames_available()
	var energy := Vector2.ZERO
	var peak := 0.0
	for frame in capture.get_buffer(count):
		energy += frame*frame
		peak = maxf(peak,maxf(absf(frame.x),absf(frame.y)))
	energy /= maxi(count,1)
	pcm_peak = maxf(pcm_peak,peak)
	var rms := Vector2(sqrt(energy.x),sqrt(energy.y))
	print("frames=",count," peak=",peak," rms=",rms)
	return rms

func run() -> void:
	await record(340)
	var menu := await record(265)
	verify(menu.length()>.0003 and app.sound.sounds.size()==34,"theme output, 34 sources")
	for cue in ["cache","heal","radio","beacon","discard","pistol_quiet","rifle_quiet","lab_air","slam"]:
		verify(app.sound.sounds[cue].get_length()>.1,"survival cue "+cue)
	app.start(43,true,true)
	var indoor := await record(600)
	verify(indoor.length()>.0003 and app.sound.tracks.lab_air.volume_db>app.sound.tracks.wind.volume_db,"lab ambience replaces street wind")
	app.title()
	await record(460)
	verify(not app.sound.laboratory and app.sound.tracks.lab_air.volume_db<app.sound.tracks.wind.volume_db,"return to street ambience")
	app.start(54)
	app.battle.manual = true
	for track in app.sound.tracks.values():
		track.stop()
	app.sound.clear_combat()
	await record(135)
	app.sound.emit_at("groan",app.battle.player.camera.global_position+Vector3(-3,0,-1))
	var left := await record(270)
	verify(left.x>left.y*1.28,"left infected cue")
	app.sound.clear_combat()
	await record(110)
	app.sound.emit_at("groan",app.battle.player.camera.global_position+Vector3(3,0,-1))
	var right := await record(270)
	verify(right.y>right.x*1.28,"right infected cue")
	Input.action_press("fire")
	var gun := await record(480)
	Input.action_release("fire")
	verify(gun.length()>.013 and pcm_peak<1.0,"burst heard without clipping")
	app.pause()
	await record(210)
	var silent := await record(155)
	verify(silent.length()<.0001,"combat voices pause")
	app.title()
	await record(110)
	var clean := await record(136)
	verify(clean.length()<.0001,"voices cleared on return")
	print("AUDIO_CHECK complete failures=",failures)
	AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
	app.shutdown(int(failures>0))
