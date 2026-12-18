extends Node
## Each group starts simultaneously and competes for space at obstacles.
## A route passes only if the actor completes a wind-up at striking distance.
const Arena := preload("res://world/block.gd")
const Battle := preload("res://core/battle.gd")
const Controls := preload("res://core/controls.gd")
const POSITIONS := [
	Vector2(.15,13.3),Vector2(-17.6,-21.58),Vector2(17.58,-21.6),Vector2(17.55,21.53),Vector2(-17.54,21.58),
	Vector2(0,-21.099),Vector2(0,21.099),Vector2(-7.4,-9.3),Vector2(-10.49,8.09),Vector2(-8.695,3.593),
	Vector2(-11,3.8),Vector2(-3.4,7.18),Vector2(-3.6,8.82),Vector2(-5.87,8.02),Vector2(5.02,4.28),
	Vector2(4.25,2.631),Vector2(3.56,-10.28),Vector2(5.2,-14.03),Vector2(-5.872,-3.1),Vector2(9.686,3.81),
	Vector2(13.39,4.5),Vector2(11.451,8.281),Vector2(-13.97,15.39),Vector2(-13.94,-11.7),Vector2(-12.1,-1.2),
	Vector2(12.5,-5.49),Vector2(10.451,-16.845),Vector2(5.87,14.15),Vector2(-5.7,18.811),Vector2(0,0)
]
var failures := 0
var total := 0
var slowest := 0
var arena: Arena

func _ready() -> void:
	Controls.install()
	arena = Arena.new()
	add_child(arena)
	call_deferred("run")

func run() -> void:
	for i in POSITIONS.size():
		var dst: Vector2 = POSITIONS[i]
		# One test intentionally looks for a free cell from inside the bus.
		var pos := Vector3(dst.x,.04,dst.y)
		if i==10:
			var cell := arena.nav.nearest(pos)
			pos = Vector3(cell.x*.5,.04,cell.y*.5)
		await run_group(pos)
	print("NAVIGATION_CHECK total=",total," max_seconds=",slowest/60.0," failures=",failures)
	get_tree().quit(int(failures>0))

func run_group(pos: Vector3) -> void:
	var battle := Battle.new()
	add_child(battle)
	battle.setup(arena,462)
	battle.manual = true
	battle.player.position = pos
	battle.player.immune = 1000
	var arrived := 0
	var actors: Array = []
	for i in Arena.ENTRIES.size():
		var foe := battle.spawn(Arena.ENTRIES[i],2.1,i)
		foe.hear(pos,200)
		actors.append(foe)
		total += 1
	var t := 0
	while t<2090 and arrived<actors.size():
		t += 1
		await get_tree().physics_frame
		for i in actors.size():
			var foe: Battle.Foe = actors[i]
			if not foe or not is_instance_valid(foe):
				continue
			if foe.state==foe.State.STRIKE:
				arrived += 1
				battle.enemies.erase(foe)
				actors[i] = null
				foe.queue_free()
	if arrived<actors.size():
		for i in actors.size():
			var zombie: Battle.Foe = actors[i]
			if zombie:
				failures += 1
				print("FAIL entry=",i," target=",battle.player.position," stopped=",zombie.position," travel=",zombie.travel," node=",zombie.cursor," direct=",zombie.direct," route=",zombie.route.slice(0,4))
	slowest = maxi(t,slowest)
	print("target=",pos," reached=",arrived," seconds=",snappedf(t/60.0,.01))
	battle.queue_free()
	await get_tree().physics_frame
