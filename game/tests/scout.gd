extends Node

const Arena := preload("res://world/block.gd")
const Battle := preload("res://core/battle.gd")
const ViewModel := preload("res://combat/viewmodel.gd")
const Controls := preload("res://core/controls.gd")
var level: Arena
var battle: Battle
var save_at := ProjectSettings.globalize_path("res://../.local/shots/")

func _ready() -> void:
	Controls.install()
	level = Arena.new()
	add_child(level)
	battle = Battle.new()
	add_child(battle)
	battle.setup(level,82)
	battle.manual = true
	call_deferred("run")

func snap(label: String, location: Vector3, yaw: float, pitch := 0.0) -> void:
	var camera := battle.player.camera
	battle.player.position = location
	battle.player.rotation.y = deg_to_rad(yaw)
	battle.player.pitch = deg_to_rad(pitch)
	battle.player.pose()
	for i in 5:
		await RenderingServer.frame_post_draw
	var file := save_at+label+".png"
	var error := get_viewport().get_texture().get_image().save_png(file)
	print(label," png=",error, " faces=",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func run() -> void:
	if OS.get_cmdline_user_args().has("--arms"):
		var view := ViewModel.new()
		add_child(view)
		view.bind(battle.player)
		for i in 36:
			await RenderingServer.frame_post_draw
		await snap("rifle",Arena.SPAWN,0)
		Input.action_press("aim")
		for i in 15:
			await RenderingServer.frame_post_draw
		await snap("rifle_ads",Arena.SPAWN,0)
		Input.action_release("aim")
		Input.action_press("fire")
		for i in 3:
			await RenderingServer.frame_post_draw
		Input.action_release("fire")
		Input.action_press("reload")
		for i in 41:
			await RenderingServer.frame_post_draw
		Input.action_release("reload")
		await snap("reload",Arena.SPAWN,0)
		Input.action_press("pistol")
		for i in 28:
			await RenderingServer.frame_post_draw
		Input.action_release("pistol")
		await snap("pistol",Arena.SPAWN,0)
		Input.action_press("aim")
		for i in 15:
			await RenderingServer.frame_post_draw
		await snap("pistol_ads",Arena.SPAWN,0)
		get_tree().quit()
		return
	await snap("street",Arena.SPAWN,0)
	await snap("south",Vector3(0,.03,1),180)
	await snap("west",Vector3(1,.03,8),42)
	await snap("east",Vector3(0,.03,8),-56)
	for i in 4:
		var foe := battle.spawn(Vector3((i-1.5)*1.24,.04,9.7-absf(i-1.4)*.8),1.5,i)
		foe.state = foe.State.CHASE
	await snap("actors",Arena.SPAWN,0,-7)
	get_tree().quit()
