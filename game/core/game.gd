extends Node

const Controls := preload("res://core/controls.gd")
const Arena := preload("res://world/block.gd")
const Lab := preload("res://world/lab.gd")
const Battle := preload("res://core/battle.gd")
const ViewModel := preload("res://combat/viewmodel.gd")
const Menu := preload("res://ui/menu.gd")
const HUD := preload("res://ui/combat_hud.gd")
const Inventory := preload("res://ui/inventory.gd")
const Profile := preload("res://progression/profile.gd")
const Loadout := preload("res://progression/loadout.gd")
const Shelter := preload("res://ui/shelter.gd")
const Soundscape := preload("res://audio/soundscape.gd")
const CombatFX := preload("res://art/combat_fx.gd")
const Guardian := preload("res://art/guardian.gd")
const PREFS := "user://preferences.cfg"
const SAVE := "user://outpost.json"
const QA_DEVICE := 67
const DEFAULTS := {"sensitivity":1.0, "volume":.75, "motion":.70, "fullscreen":false, "performance":false}
const LIMITS := {"sensitivity":Vector2(.15,2.75), "volume":Vector2(0,1), "motion":Vector2(0,1)}

var level: Arena
var battle: Battle
var view: ViewModel
var menu: Menu
var hud: HUD
var inventory: Inventory
var profile: Profile
var shelter: Shelter
var vista: Camera3D
var sound: Soundscape
var guardian: Guardian
var state := "title"
var settings: Dictionary = DEFAULTS.duplicate()
var testing := false
var verifying := false
var menu_time := 0.0
var old_size := Vector2i(1440,810)
var old_position := Vector2i.ZERO

func _ready() -> void:
	verifying = OS.get_cmdline_user_args().has("--verify") and not testing
	testing = testing or verifying
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	# A background playthrough must never receive the desktop user's inputs.
	Controls.install(QA_DEVICE if testing else 0)
	profile = Profile.new("" if testing else SAVE)
	Engine.max_fps = 120
	if testing and DisplayServer.get_name()!="headless":
		get_window().unfocusable = true
		get_window().position = Vector2i(-get_window().size.x-160,0)
	if not testing and DisplayServer.get_name()!="headless":
		_load_preferences()
		var screen := DisplayServer.screen_get_usable_rect()
		get_window().min_size = Vector2i(960,540)
		if get_window().size.x>screen.size.x or get_window().size.y>screen.size.y:
			get_window().size = Vector2i(Vector2(screen.size)*.88)
			get_window().position = screen.get_center()-get_window().size/2
		if OS.get_cmdline_user_args().has("--safe-window") or OS.get_cmdline_args().has("--windowed"):
			settings.fullscreen = false
		elif OS.get_cmdline_args().has("--fullscreen"):
			settings.fullscreen = true
		_set_fullscreen(settings.fullscreen)
	level = Arena.new()
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	vista = Camera3D.new()
	vista.name = "TitleCamera"
	vista.fov = 52
	vista.position = Vector3(.42,1.421,11.02)
	add_child(vista)
	guardian = Guardian.new()
	add_child(guardian)
	view = ViewModel.new()
	add_child(view)
	sound = Soundscape.new()
	add_child(sound)
	var overlay := CanvasLayer.new()
	overlay.name = "Interface"
	overlay.layer = 5
	add_child(overlay)
	hud = HUD.new()
	hud.name = "HUD"
	hud.process_mode = Node.PROCESS_MODE_PAUSABLE
	overlay.add_child(hud)
	inventory = Inventory.new()
	overlay.add_child(inventory)
	inventory.close.connect(_close_pack)
	inventory.cue.connect(func(key: String): sound.play(key,true))
	menu = Menu.new()
	menu.name = "Menu"
	overlay.add_child(menu)
	menu.settings = settings
	menu.choose.connect(_command)
	menu.adjust.connect(_setting)
	menu.hover_sound.connect(func(): sound.play("hover",true))
	shelter = Shelter.new()
	overlay.add_child(shelter)
	shelter.choose.connect(_command)
	shelter.cue.connect(func(key: String): sound.play(key,true))
	_apply_values()
	title()
	if verifying:
		var path := "res://qa/evacuation.gd" if OS.get_cmdline_user_args().has("--survival") else "res://qa/campaign.gd"
		if OS.get_cmdline_user_args().has("--lab"):
			path = "res://qa/laboratory.gd"
		var check = load(path).new()
		add_child(check)
		check.call_deferred("run")

func _process(dt: float) -> void:
	if state=="playing":
		if battle.run:
			var director := battle.run.horde
			sound.intensity = 1.0 if director.raging or director.warning>0 else clampf(director.pressure+battle.enemies.size()*.08,0,1)
		else:
			sound.intensity = 0 if battle.waves.rest>0 else clampf(battle.enemies.size()*.124+battle.waves.index*.16+(100-battle.player.health)*.003,0,1)
	if state=="title":
		menu_time += dt
		var motion: float = settings.motion
		vista.position.x = .42+.047*sin(menu_time*.297)*motion
		vista.rotation = Vector3(.082+.0022*sin(menu_time*.39)*motion,.088+.008*sin(menu_time*.314)*motion,0)

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and state=="playing" and not testing:
		pause()
	elif what==NOTIFICATION_WM_CLOSE_REQUEST:
		shutdown()

func _input(event: InputEvent) -> void:
	if testing and event.device!=QA_DEVICE:
		return
	if not menu or state=="closing":
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F11:
		_setting("fullscreen",1)
		return
	if state=="pack":
		inventory.perform(event)
		return
	if state=="shelter":
		shelter.perform(event)
		return
	if state!="playing":
		menu.perform(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_P]:
			pause()
		elif event.keycode==KEY_TAB and battle.run and not battle.ended:
			pause()
			state = "pack"
			menu.visible = false
			inventory.open(battle.run)
			sound.play("equip",true)
	elif event is InputEventMouseMotion:
		battle.player.look(event.screen_relative)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
		battle.player.wheel = true

func _close_pack() -> void:
	inventory.hide_pack()
	state = "paused"
	resume()

func _command(key: String) -> void:
	sound.play("click",true)
	match key:
		"start","survival","lab","again":
			var survival := key in ["survival","lab"] or (key=="again" and is_instance_valid(battle) and battle.run!=null)
			var laboratory := key=="lab" or (key=="again" and level.laboratory)
			var use_example := testing and (OS.get_cmdline_user_args().has("--showcase") or survival)
			start(307 if use_example else 0,survival,laboratory)
		"resume":
			resume()
		"shelter":
			_enter_shelter()
		"menu":
			title()
		"exit":
			shutdown()

func shutdown(code := 0) -> void:
	if state=="closing":
		return
	state = "closing"
	_capture(false)
	get_tree().paused = true
	if sound:
		sound.stop_all()
	# The audio driver releases its references on the next mixing callback.
	var until := Time.get_ticks_msec()+200
	while Time.get_ticks_msec()<until:
		if DisplayServer.get_name()=="headless":
			OS.delay_msec(8)
		await get_tree().process_frame
	get_tree().quit(code)

func _capture(enabled: bool) -> void:
	if not testing:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if enabled else Input.MOUSE_MODE_VISIBLE

func _cleanup() -> void:
	get_tree().paused = false
	sound.clear_combat()
	hud.visible = false
	hud.mission.bind(null)
	inventory.hide_pack()
	shelter.dismiss()
	level.set_night(0)
	view.bind(null)
	if is_instance_valid(battle):
		remove_child(battle)
		battle.queue_free()
		battle = null

func title() -> void:
	_cleanup()
	_set_area(false)
	state = "title"
	sound.change(state)
	_capture(false)
	vista.current = true
	guardian.visible = true
	menu.show_state(state,{"points":profile.points,"notice":profile.notice})

func _enter_shelter() -> void:
	_cleanup()
	state = "shelter"
	menu.visible = false
	guardian.visible = false
	vista.current = true
	sound.change("title")
	_capture(false)
	shelter.open(profile)

func _set_area(laboratory: bool) -> void:
	if laboratory==level.laboratory:
		return
	# Only one set of collision bodies and one environment may be active.
	remove_child(level)
	level.queue_free()
	level = Lab.new() if laboratory else Arena.new()
	if laboratory:
		level.laboratory = true
		level.layout = Lab.LAB_COVER
		level.cache_sites = Lab.LAB_SECTORS
	level.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(level)
	_apply_graphics()

func start(seed_value := 0, survival := false, laboratory := false) -> void:
	_cleanup()
	_set_area(laboratory)
	state = "playing"
	guardian.visible = false
	sound.laboratory = laboratory
	sound.change(state)
	battle = Battle.new()
	add_child(battle)
	battle.setup(level,seed_value,survival)
	if survival:
		Loadout.apply(battle,profile.levels)
		battle.player.set_mods(profile.mods)
	var effects := CombatFX.new()
	battle.add_child(effects)
	effects.setup(battle)
	battle.result.connect(_finish)
	battle.cue.connect(sound.play)
	battle.spatial.connect(sound.emit_at)
	sound.play("equip" if survival else "alarm")
	battle.player.suppress_trigger = Input.is_action_pressed("fire")
	view.bind(battle.player)
	hud.attach(battle)
	menu.show_state(state)
	_apply_values()
	_capture(true)

func _stats() -> Dictionary:
	var info := {"wave":battle.waves.index+1, "kills":battle.kills, "heads":battle.headshots,
		"accuracy":battle.accuracy(), "time":battle.seconds}
	if battle.run:
		info.run = battle.run.summary()
	return info

func pause() -> void:
	if state!="playing" or battle.ended:
		return
	state = "paused"
	sound.change(state)
	get_tree().paused = true
	hud.visible = false
	menu.show_state(state,_stats())
	_capture(false)

func resume() -> void:
	if state!="paused":
		return
	state = "playing"
	sound.change(state)
	battle.player.suppress_trigger = Input.is_action_pressed("fire")
	get_tree().paused = false
	hud.visible = true
	menu.show_state(state)
	_capture(true)

func _finish(success: bool) -> void:
	if state!="playing":
		return
	state = "won" if success else "lost"
	sound.change(state)
	get_tree().paused = true
	hud.visible = false
	var outcome := _stats()
	# Deposit once, on the transition to a terminal result. Reopening the
	# shelter, retrying or returning to the title cannot repeat this payout.
	if battle.run:
		outcome.xp = profile.settle(outcome.run,success,battle.kills)
		outcome.points = profile.points
		outcome.notice = profile.notice
	menu.show_state(state,outcome)
	_capture(false)

func _apply_values() -> void:
	guardian.motion_scale = settings.motion
	_apply_graphics()
	if is_instance_valid(battle):
		battle.player.sensitivity = settings.sensitivity
		battle.player.motion_scale = settings.motion
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.0001,settings.volume)))
	AudioServer.set_bus_mute(0,settings.volume<=0)

func _apply_graphics() -> void:
	# Only scale the 3D world, never the text or the input coordinates.
	var low: bool = settings.performance
	var forward := RenderingServer.get_current_rendering_method()=="forward_plus"
	if forward:
		get_viewport().scaling_3d_scale = .80 if low else 1.0
		level.environment.ssao_enabled = not low
		level.environment.glow_enabled = not low
	level.sun.shadow_enabled = not low
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	view.stage.msaa_3d = Viewport.MSAA_DISABLED if low else Viewport.MSAA_4X

func _setting(key: String, direction: int) -> void:
	if key=="fullscreen":
		_set_fullscreen(not settings.fullscreen)
	elif key=="performance":
		settings.performance = not settings.performance
	else:
		var limit: Vector2 = LIMITS[key]
		settings[key] = snappedf(clampf(settings[key]+.05*direction,limit.x,limit.y),.05)
	_apply_values()
	sound.play("click",true)
	if not testing:
		var f := ConfigFile.new()
		for name_key: String in settings:
			f.set_value("preferences",name_key,settings[name_key])
		f.save(PREFS)
	menu.queue_redraw()

func _set_fullscreen(on: bool) -> void:
	settings.fullscreen = on
	if testing:
		return
	var window := get_window()
	if on and window.mode!=Window.MODE_FULLSCREEN:
		old_size = window.size
		old_position = window.position
		window.mode = Window.MODE_FULLSCREEN
	elif not on and window.mode==Window.MODE_FULLSCREEN:
		window.mode = Window.MODE_WINDOWED
		window.size = old_size
		window.position = old_position

func _load_preferences() -> void:
	var f := ConfigFile.new()
	if f.load(PREFS)!=OK:
		return
	for key: String in LIMITS:
		var value: Variant = f.get_value("preferences",key,DEFAULTS[key])
		if value is float or value is int:
			var limit: Vector2 = LIMITS[key]
			settings[key] = clampf(value,limit.x,limit.y)
	settings.fullscreen = f.get_value("preferences","fullscreen",false)==true
	settings.performance = f.get_value("preferences","performance",false)==true
