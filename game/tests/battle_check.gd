extends Node
const Arena := preload("res://world/block.gd")
const Battle := preload("res://core/battle.gd")
const Controls := preload("res://core/controls.gd")
var level: Arena
var battle: Battle
var failures := 0

func _ready() -> void:
	Controls.install()
	level = Arena.new()
	add_child(level)
	call_deferred("run")

func check(value: bool, label: String) -> void:
	print("PASS " if value else "FAIL ",label)
	if not value:
		failures += 1

func reset(manual: bool, scenario := 227) -> void:
	for action in ["walk_forward","walk_back","walk_left","walk_right","aim","fire","jump","reload","bash","crouch","sprint","pistol","rifle"]:
		Input.action_release(action)
	if battle:
		battle.queue_free()
		await get_tree().physics_frame
	battle = Battle.new()
	add_child(battle)
	battle.setup(level,scenario)
	battle.manual = manual
	await frames(5)

func frames(count: int) -> void:
	for _i in count:
		await get_tree().physics_frame

func press(action: String, count := 2) -> void:
	Input.action_press(action)
	await frames(count)
	Input.action_release(action)
	await frames(1)

func face(point: Vector3) -> void:
	var p := battle.player
	var d := point-p.camera.global_position
	var yaw := atan2(-d.x,-d.z)
	var pitch := atan2(d.y,Vector2(d.x,d.z).length())
	var gain := 0.0022*p.sensitivity*lerpf(1,.62,p.aim)
	p.look(Vector2(angle_difference(yaw,p.rotation.y)+p.kick.x,p.pitch-pitch+p.kick.y)/gain)

func shoot_test() -> void:
	await reset(true)
	var p := battle.player
	var foe := battle.spawn(Vector3(0,.05,7.3))
	await frames(8)
	face(foe.body.global_position)
	await press("fire")
	check(foe.health==72 and p.ammo==[14,29],"rifle chest and ammo")
	await press("reload",16)
	await press("pistol",32)
	check(p.ammo==[14,29] and p.stock==[56,120] and p.equipped==0,"interrupt reload conserves ammo")
	face(foe.head.global_position)
	await press("fire")
	check(foe.dead and battle.headshots==1 and battle.kills==1,"pistol headshot counts once")
	await press("reload",78)
	check(p.ammo==[14,29] and p.stock==[55,120],"reload exactly one")
	await press("rifle",30)
	await press("fire",178)
	check(p.ammo[1]==0 and p.shots==31 and p.reload_left>0,"held trigger drains magazine and starts reload")
	await frames(108)
	check(p.stock[1]==90 and p.ammo[1]==30,"reserve transfer")
	await reset(true)
	p = battle.player
	p.position = Vector3(-10.5,.05,8.8)
	foe = battle.spawn(Vector3(-10.5,.05,-1.8))
	await frames(10)
	check(foe.state==foe.State.ROAM and not foe.can_see(),"patrol with vision blocked")
	face(foe.head.global_position)
	await press("fire")
	check(foe.health==100 and p.hits==0,"bus stops bullets")
	check(foe.state==foe.State.CHASE,"hearing behind cover")
	await reset(true)
	p = battle.player
	p.position = Vector3(-3.5,.05,8.82)
	foe = battle.spawn(Vector3(-3.5,.03,7.2))
	await frames(5)
	face(foe.body.global_position)
	await press("bash",15)
	check(foe.health==100,"barrier stops player bash")
	await frames(65)
	check(p.health==100,"barrier stops infected swipe")
	await reset(true)
	p = battle.player
	foe = battle.spawn(Vector3(0,.03,12.0))
	await frames(8)
	await press("bash",14)
	check(foe.health==42 and p.shots==0,"melee without ammo")
	await frames(34)
	face(foe.body.global_position)
	check(p.position.distance_to(foe.position)<2.05,"single knockback impulse")
	await press("bash",15)
	check(foe.dead and battle.kills==1,"melee finish")
	await reset(true)
	p = battle.player
	foe = battle.spawn(Vector3(0,.03,8))
	await frames(5)
	face(foe.legs.global_position)
	await press("fire")
	check(foe.health==81,"leg damage scaled")
	await reset(true)
	p = battle.player
	foe = battle.spawn(Vector3(0,.03,9))
	await frames(7)
	face(foe.forearms[0].global_position)
	await press("fire")
	check(foe.health==76,"articulated arm damage scaled")

func ammo_test() -> void:
	await reset(true)
	var p := battle.player
	await press("pistol",27)
	await press("fire",48)
	check(p.ammo[0]==13 and p.shots==1,"pistol is semi-automatic")
	await press("aim",13)
	check(p.aim>.81 and p.camera.fov<59,"aim narrows FOV")
	await frames(16)
	await press("fire",1)
	check(p.kick.y>.005 and p.heat>0,"recoil and bloom")
	await frames(51)
	check(p.kick.y<.0001 and p.heat<=0,"recoil and bloom recover")
	p.ammo[0] = 2
	p.stock[0] = 3
	await press("reload",79)
	check(p.stock[0]==0 and p.ammo[0]==5,"partial reserve, no invented rounds")
	p.ammo[0] = 0
	p.ammo[1] = 0
	p.stock[1] = 0
	var rounds := p.shots
	await press("fire",21)
	await press("reload",6)
	check(p.ammo==[0,0] and p.stock==[0,0] and p.shots==rounds and p.reload_left==0,"empty stock remains bounded")
	var foe := battle.spawn(Vector3(0,.03,12.0))
	await frames(9)
	await press("bash",16)
	check(foe.health==42 and p.shots==rounds,"gun butt works when dry")
	foe.receive_hit(58,false,Vector3.FORWARD,true)
	foe.receive_hit(100,true,Vector3.FORWARD,false)
	check(foe.dead and battle.kills==1 and battle.headshots==0,"dead target cannot award duplicate kill")

func placement_test() -> void:
	var safe := true
	var count := 0
	await reset(false)
	for wave in 3:
		battle.waves.index = wave
		for spawn in Arena.ENTRIES+[Arena.SPAWN]:
			for i in 32:
				battle.waves.sent = i%4+1
				var picked := battle.waves.location(spawn,[])
				if picked.distance_to(spawn)<9.0:
					safe = false
				count += 1
	check(safe,"all %d spawn choices outside safety radius"%count)

func motor_test() -> void:
	await reset(true)
	var p := battle.player
	await press("walk_forward",40)
	check(p.position.z<11.1,"walk forward")
	await press("jump",14)
	check(p.position.y>.54,"jump")
	await frames(44)
	await press("crouch",18)
	check(p.camera.position.y<1.22,"crouch eye")
	await press("walk_left",300)
	check(p.position.x>-18.02 and p.position.x<-17,"west collision boundary")
	p.look(Vector2(-360,120))
	check(p.rotation.y>.78 and p.pitch<-.26,"yaw and pitch")
	await reset(true)
	Input.action_press("sprint")
	await press("walk_forward",60)
	check(battle.player.position.z<8.06,"sprint")
	Input.action_release("sprint")

func route_test() -> void:
	await reset(true)
	for i in Arena.ENTRIES.size():
		var pt: Vector3 = Arena.ENTRIES[i]
		check(level.nav.path(pt,Arena.SPAWN).size()>2,"route %d"%i)
		var foe := battle.spawn(pt,2.2,i)
		var start := battle.player.health
		for tick in 1750:
			if battle.player.health<start:
				break
			await get_tree().physics_frame
		check(battle.player.health<start,"pursuit %d at %s"%[i,foe.position])
		await reset(true)

func victory_test(scenario: int) -> void:
	await reset(false,scenario)
	var p := battle.player
	var prefer := 0
	var reaction := 0
	var last_target := 0
	Input.action_press("aim")
	for tick in 8500:
		await get_tree().physics_frame
		if battle.ended:
			break
		if tick%5==0:
			Input.action_release("fire")
		Input.action_release("reload")
		Input.action_release("pistol")
		Input.action_release("rifle")
		if battle.waves.index!=prefer:
			prefer = battle.waves.index
			Input.action_press("pistol" if prefer==1 else "rifle")
		var closest := INF
		var target: Battle.Foe
		for foe in battle.enemies:
			if foe.dead or not foe.can_see():
				continue
			var dist := foe.position.distance_to(p.position)
			if dist<closest:
				closest = dist
				target = foe
		if not target:
			if p.ammo[p.equipped]<p.weapon.capacity/2:
				Input.action_press("reload")
			continue
		if last_target!=target.get_instance_id():
			last_target = target.get_instance_id()
			reaction = 13
		face(target.head.global_position)
		reaction -= 1
		if p.ammo[p.equipped]==0:
			Input.action_press("reload")
		elif tick%5==2 and reaction<=0 and p.next_fire<=.001 and p.swap_left<=0:
			Input.action_press("fire")
	Input.action_release("aim")
	Input.action_release("fire")
	print("run seed=",scenario," seconds=",battle.seconds," hp=",p.health," kills=",battle.kills," shots=",p.shots," accuracy=",battle.accuracy()," heads=",battle.headshots)
	check(battle.ended and battle.kills==18 and p.health>0 and battle.waves.finished(),"three waves using aim, fire, switch, reload")

func run() -> void:
	await motor_test()
	await shoot_test()
	await ammo_test()
	await placement_test()
	await reset(false)
	await frames(2300)
	print("idle seconds=", battle.seconds," remaining hp=",battle.player.health)
	check(battle.ended and battle.player.health==0 and battle.kills==0,"death ends play")
	await route_test()
	await victory_test(42)
	await victory_test(307)
	await victory_test(75)
	print("BATTLE_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
