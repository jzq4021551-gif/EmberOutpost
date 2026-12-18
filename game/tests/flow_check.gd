extends Node

const Game := preload("res://core/game.gd")
var app: Game
var failures := 0
var images := false
var folder := ProjectSettings.globalize_path("res://../.local/shots/")

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	images = DisplayServer.get_name()!="headless"
	app = Game.new()
	app.testing = true
	add_child(app)
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	print("PASS " if condition else "FAIL ",message)
	if not condition:
		failures += 1

func wait_ticks(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func key(code: Key, duration := 2) -> void:
	var e := InputEventKey.new()
	e.device = Game.QA_DEVICE
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	await wait_ticks(duration)
	var up := e.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event(up)
	await wait_ticks(2)

func mouse(at: Vector2, button: MouseButton, duration := 2) -> void:
	var e := InputEventMouseButton.new()
	e.device = Game.QA_DEVICE
	e.position = at
	e.global_position = at
	e.button_index = button
	e.pressed = true
	Input.parse_input_event(e)
	await wait_ticks(duration)
	var up := e.duplicate() as InputEventMouseButton
	up.pressed = false
	Input.parse_input_event(up)
	await wait_ticks(2)

func mouse_turn(delta: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.device = Game.QA_DEVICE
	e.relative = delta
	e.screen_relative = delta
	Input.parse_input_event(e)

func shot(label: String) -> void:
	if not images:
		return
	await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	var ok := frame.save_png(folder+label+".png")
	print("SHOT ",label," size=",frame.get_size()," status=",ok)

func run() -> void:
	await wait_ticks(40)
	await shot("title")
	if OS.get_cmdline_user_args().has("--only-title"):
		app.shutdown()
		return
	check(app.state=="title" and not app.battle,"title without live battle")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await key(KEY_RIGHT)
	check(app.menu.options and app.settings.sensitivity>1.0,"navigation and sensitivity")
	await key(KEY_UP)
	await key(KEY_UP)
	await key(KEY_RIGHT)
	check(app.settings.performance and not app.level.sun.shadow_enabled and app.view.stage.msaa_3d==Viewport.MSAA_DISABLED,"performance preset reduces rendering cost")
	await shot("settings")
	await key(KEY_LEFT)
	check(not app.settings.performance and app.level.sun.shadow_enabled and app.view.stage.msaa_3d==Viewport.MSAA_4X,"restore the detailed preset")
	await key(KEY_ESCAPE)
	await key(KEY_UP)
	await key(KEY_UP)
	await key(KEY_ENTER)
	await wait_ticks(71)
	check(app.state=="playing" and app.battle.enemies.size()>0,"keyboard launches combat")
	await shot("start")
	# Raw relative input should keep the same turn at other frame rates or
	# window sizes, including when the OS batches multiple motion events.
	var actor := app.battle.player
	var initial := Vector2(actor.rotation.y,actor.pitch)
	mouse_turn(Vector2(27,13))
	mouse_turn(Vector2(33,7))
	await wait_ticks(4)
	var angle := Vector2(actor.rotation.y,actor.pitch)-initial
	check((angle+Vector2(60,20)*.0022*actor.sensitivity).length()<.0001,"accumulated mouse motion preserves yaw and pitch")
	mouse_turn(Vector2(-60,-20))
	await wait_ticks(4)
	await key(KEY_W,42)
	check(app.battle.player.position.z<11.1,"mapped W movement %s"%app.battle.player.position)
	await mouse(Vector2(300,350),MOUSE_BUTTON_LEFT,8)
	check(app.battle.player.shots>=2,"mapped automatic mouse fire")
	await key(KEY_R)
	await key(KEY_ESCAPE)
	check(app.state=="paused" and get_tree().paused,"pause")
	var then := app.battle.seconds
	var load_time := app.battle.player.reload_left
	var pos: Vector3 = app.battle.enemies[0].position
	await wait_ticks(45)
	check(app.battle.seconds==then and app.battle.player.reload_left==load_time and app.battle.enemies[0].position==pos,"pause freezes time, reload and AI")
	await shot("paused")
	await key(KEY_ESCAPE)
	await wait_ticks(109)
	check(app.battle.player.ammo[1]==30 and app.battle.player.reload_left==0,"resume completes reload")
	await mouse(Vector2(320,290),MOUSE_BUTTON_WHEEL_UP)
	await wait_ticks(31)
	check(app.battle.player.equipped==0,"wheel swap")
	await shot("battle")
	for i in 2500:
		if app.state=="lost":
			break
		await get_tree().physics_frame
	check(app.state=="lost" and app.battle.player.health==0,"loss summary")
	await wait_ticks(25)
	await shot("lost")
	await key(KEY_ENTER)
	await wait_ticks(3)
	check(app.state=="playing" and app.battle.player.health==100 and app.battle.kills==0 and app.battle.player.shots==0 and app.battle.enemies.is_empty(),"clean restart")
	await key(KEY_ESCAPE)
	await key(KEY_UP)
	await key(KEY_ENTER)
	check(app.state=="title" and not app.battle and not get_tree().paused,"return to menu")
	await wait_ticks(2)
	var p := app.menu._button(0).get_center()
	var ratio := Vector2(get_window().size)/app.menu.size
	await mouse(p*ratio,MOUSE_BUTTON_LEFT,8)
	print("Mouse test ",p," ",ratio," window ",get_window().size," state ",app.state," cursor ",app.menu.mouse_position," shots ",app.battle.player.shots if app.battle else -1)
	check(app.state=="playing" and app.battle.player.shots==0,"click to play never shoots")
	# Exercise the normal focus hook once without changing the desktop focus.
	app.testing = false
	app.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	app.testing = true
	await wait_ticks(3)
	check(app.state=="paused" and Input.mouse_mode==Input.MOUSE_MODE_VISIBLE,"focus loss pauses and releases the pointer")
	await key(KEY_ESCAPE)
	check(app.state=="playing" and not get_tree().paused,"resume after focus loss")
	print("FLOW_CHECK complete failures=",failures)
	app.shutdown(int(failures>0))
