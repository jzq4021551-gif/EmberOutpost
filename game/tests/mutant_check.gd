extends "res://tests/battle_check.gd"

const Lab := preload("res://world/lab.gd")
const KINDS := ["runner","armored","screamer","lurker","titan"]
var calls := 0

func _ready() -> void:
	Controls.install()
	level = Lab.new()
	add_child(level)
	if DisplayServer.get_name()!="headless":
		get_window().unfocusable = true
		get_window().position = Vector2i(-get_window().size.x-160,0)
	call_deferred("run")

func mutant(kind: String, at: Vector3) -> Battle.Foe:
	var foe := battle.spawn(at,1.8,KINDS.find(kind)+2)
	foe.mutate(kind)
	return foe

func anatomy() -> void:
	for kind: String in KINDS:
		await reset(true)
		var enemy := mutant(kind,Vector3(0,.04,6.2))
		var hp := enemy.max_health
		enemy.mutate("runner")
		await frames(7)
		check(enemy.health==hp and enemy.strain==kind and enemy.head.global_position.is_equal_approx(enemy.rig.skull.global_position),kind+" animated skull alignment and one-time mutation")
		face(enemy.body.global_position)
		battle.player.fire_round()
		var expected := hp-(15 if kind=="armored" else 28)
		check(enemy.health==expected,kind+" live torso damage")
		await frames(17)
		face(enemy.head.global_position)
		battle.player.fire_round()
		check(enemy.health==maxi(0,expected-73) and battle.player.hit_head,"%s live head damage (hp=%d, head=%s)"%[kind,enemy.health,battle.player.hit_head])
		if enemy.health>0:
			enemy.receive_hit(5000,true,Vector3.FORWARD,false)
		check(enemy.dead and battle.kills==1 and enemy.head.collision_layer==0 and enemy.collision_layer==0,kind+" death clears collision")
		await frames(258)
		check(battle.enemies.is_empty(),kind+" corpse cleanup")

func behavior() -> void:
	await reset(true)
	var runner := mutant("runner",Vector3(0,.04,6.2))
	await frames(145)
	check(runner.speed>3.1 and battle.player.health==89,"runner closes the gap and strikes early")
	await reset(true)
	var lurker := mutant("lurker",Vector3(0,.04,5.2))
	await frames(68)
	check(lurker.state==lurker.State.ROAM and lurker.head.position.y<1.28 and absf(lurker.position.z-5.2)<.05,"lurker waits in a low ambush pose")
	lurker.hear(battle.player.position,14)
	await frames(51)
	check(lurker.ambush_left>0 and lurker.velocity.length()>4.4 and lurker.head.position.y>1.3,"sound provokes a short rush")
	await reset(true)
	var caller := mutant("screamer",Vector3(0,.04,5.2))
	caller.shriek.connect(func(): calls+=1)
	lurker = mutant("lurker",Vector3(-2,.04,2.8))
	await frames(30)
	check(caller.state==caller.State.CALL and calls==0,"warning precedes a shriek")
	await frames(67)
	check(calls==1 and lurker.state==lurker.State.CHASE,"one shriek alerts nearby infected")
	await frames(101)
	check(calls==1,"no repeated call")
	await reset(true)
	caller = mutant("screamer",Vector3(0,.04,5.2))
	caller.shriek.connect(func(): calls+=1)
	await frames(17)
	caller.receive_hit(28,false,Vector3.FORWARD,false)
	await frames(181)
	check(calls==1 and caller.state==caller.State.CHASE,"shooting cancels the call")

func heavy_attack() -> void:
	await reset(true)
	var boss := mutant("titan",Vector3(0,.04,11.3))
	await frames(48)
	check(boss.state==boss.State.WIND and boss.art.cone.visible and battle.player.health==100,"boss telegraphs the strike")
	boss.receive_hit(73,true,Vector3.FORWARD,false)
	await frames(37)
	check(battle.player.health==62 and boss.state==boss.State.STRIKE and not boss.art.cone.visible,"the heavy strike resists stagger")
	await reset(true)
	boss = mutant("titan",Vector3(0,.04,12.05))
	await frames(12)
	await press("walk_right",23)
	await frames(52)
	check(battle.player.position.distance_to(boss.position)<boss.SLAM_RADIUS and battle.player.health==100,"side-step escapes the locked cone inside attack radius")
	await reset(true)
	battle.player.position = Vector3(-3.75,.04,9.22)
	boss = mutant("titan",Vector3(-3.75,.04,7.09))
	check(not boss._can_strike(2.13,boss.SLAM_RADIUS),"waist-high console blocks heavy melee")
	await frames(80)
	check(battle.player.health==100 and boss.state==boss.State.CHASE,"boss routes around a divider")

func pursuit() -> void:
	for kind: String in KINDS:
		await reset(true)
		var enemy := mutant(kind,Vector3(-6,.04,-1.1))
		enemy.hear(battle.player.position,40)
		for i in 1200:
			await frames(1)
			if battle.player.health<100:
				break
		check(battle.player.health==100-enemy.power,"%s navigates around reactor and console"%kind)

func portrait(path: String) -> void:
	await RenderingServer.frame_post_draw
	var folder := OS.get_user_data_dir().path_join("verification")
	DirAccess.make_dir_recursive_absolute(folder)
	check(get_viewport().get_texture().get_image().save_png(folder.path_join(path+".png"))==OK,"frame "+path)

func portraits() -> void:
	await reset(true)
	battle.set_physics_process(false)
	var camera := battle.player.camera
	battle.player.position = Vector3(0,.04,16.2)
	camera.fov = 39
	for i in 5:
		var enemy := mutant(KINDS[i],Vector3(-2.92+i*1.41,.01,10.05))
		enemy.rotation.y *= .58
		enemy.rig.animate(.04,.14,0,0,0,0)
		enemy.art.pose(.12,0,0,.26,0,i==3)
	await frames(26)
	await portrait("mutants")
	await reset(true)
	var boss := mutant("titan",Vector3(0,.04,11.33))
	await frames(41)
	battle.set_physics_process(false)
	battle.player.position = Vector3(2.12,.65,17.2)
	battle.player.camera.fov = 48
	face(boss.position+Vector3.UP*1.62)
	await frames(8)
	await portrait("slam")

func run() -> void:
	if OS.get_cmdline_user_args().has("--mutant-portraits"):
		await portraits()
	else:
		await anatomy()
		await behavior()
		await heavy_attack()
		await pursuit()
	print("MUTANT_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
