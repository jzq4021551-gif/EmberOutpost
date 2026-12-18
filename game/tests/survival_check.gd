extends "res://tests/flow_check.gd"

## This scene inherits the input driver and testing-only Game startup.
## Position, health and loot fixtures put rare states under direct test.
## qa/evacuation.gd covers an unassisted trip across the same map.
const Expedition := preload("res://survival/expedition.gd")
const Field := preload("res://survival/field.gd")
const Pack := preload("res://survival/pack.gd")

func run() -> void:
	if images:
		DirAccess.make_dir_recursive_absolute(folder)
	await wait_ticks(5)
	await key(KEY_ENTER)
	check(app.testing and app.state=="playing" and app.battle.run!=null,"Enter starts survival in isolated test mode")
	_loot_tables()
	await _search()
	await _medicine()
	await _extraction()
	await _defeat()
	print("SURVIVAL_CHECK complete failures=",failures)
	app.shutdown(int(failures>0))

func _loot_tables() -> void:
	var count := Field.SECTORS.size()
	var baseline := Pack.generate(count,307)
	var valid := true
	var varied := false
	for seed_value in range(1,65):
		var caches := Pack.generate(count,seed_value)
		var samples := 0
		for cache in caches:
			samples += int(cache.get("sample",0))
			for id: String in cache:
				valid = valid and Pack.LABELS.has(id) and cache[id]>0
		valid = valid and caches.size()==count and samples>0 and caches[0]==baseline[0]
		varied = varied or caches!=baseline
	check(valid and varied and baseline==Pack.generate(count,307),"64 rolls vary, include research material and keep the tutorial stable")

func _search() -> void:
	var r := app.battle.run
	var p := app.battle.player
	var bag := r.pack
	check(p.stock==[14,30] and bag.weight()==1 and bag.capacity==12,"limited reserves and initial aid kit")
	await key(KEY_E)
	check(r.searched.is_empty() and r.target==0,"distant search does not transfer anything")
	p.position = Field.EXIT
	await key(KEY_E)
	check(r.inside and not r.called and not r.horde.raging,"locked gate rejects early extraction")
	p.position = Vector3(-1.94,.04,7.02)
	await key(KEY_E)
	check(p.position.distance_to(r.field.spots[0])<r.REACH and r.nearby<0 and r.searched.is_empty(),"divider blocks a close search")
	p.position = r.field.spots[0]+Vector3(0,-.22,1.1)
	await key(KEY_E)
	check(r.caches[0].is_empty() and bag.items.med==2 and bag.items.metal==2 and p.stock[1]==45,"tutorial items transferred")
	await key(KEY_E)
	check(r.searched.size()==1 and bag.weight()==4 and p.stock[1]==45,"empty cache cannot pay twice")

	# The sample weighs two. One free unit and two nearly full pouches
	# must leave exactly the excess goods in this case.
	p.position = r.field.spots[1]+Vector3(0,-.22,1.1)
	r.caches[1] = {"food":1,"metal":6,"sample":1,"pistol":45,"rifle":80}
	await key(KEY_E)
	check(bag.weight()==11 and p.stock==[56,120] and r.caches[1]=={"sample":1,"pistol":3,"rifle":5},"weight and both ammunition caps preserve leftovers")
	await key(KEY_E)
	check(r.searched.size()==2 and not r.unlocked and bag.weight()==11 and p.stock==[56,120],"repeated search cannot advance the objective")
	await key(KEY_TAB)
	var clock := app.battle.seconds
	await key(KEY_X)
	check(app.inventory.confirm and bag.items.med==2,"discard needs confirmation")
	await key(KEY_DOWN)
	check(not app.inventory.confirm and bag.items.med==2,"switching rows cancels discard")
	await key(KEY_DOWN)
	await key(KEY_X)
	await key(KEY_X)
	check(bag.items.metal==7 and bag.weight()==10 and not app.inventory.confirm,"confirmed discard removes a single unit")
	await key(KEY_E)
	await mouse(Vector2(300,230),MOUSE_BUTTON_LEFT)
	check(app.state=="pack" and get_tree().paused and clock==app.battle.seconds and p.shots==0 and bag.weight()==10,"open pack stops time and blocks firing and search")
	await key(KEY_ESCAPE)
	check(app.state=="playing" and not get_tree().paused and not app.inventory.visible,"Esc returns from pack")
	await key(KEY_E)
	check(bag.items.sample==1 and bag.weight()==bag.capacity and r.caches[1]=={"pistol":3,"rifle":5},"discarding makes space for a previously skipped sample")
	p.stock.assign([53,115])
	await key(KEY_E)
	check(r.caches[1].is_empty() and p.stock==[56,120] and bag.weight()==12 and r.searched.size()==2,"remaining ammunition fits even when cargo is full")

func _medicine() -> void:
	var p := app.battle.player
	var bag := app.battle.run.pack
	await key(KEY_H)
	await key(KEY_G)
	check(bag.items.med==2 and bag.items.food==1 and bag.cooldown==0,"full health preserves supplies")
	p.take_damage(61,Vector3.ZERO)
	await key(KEY_G)
	check(p.health==59 and bag.items.food==0 and bag.cooldown>0,"G consumes food for 20 health")
	await key(KEY_H)
	check(p.health==59 and bag.items.med==2,"food and medicine share a cooldown")
	await key(KEY_TAB)
	var before := bag.cooldown
	await wait_ticks(15)
	await key(KEY_ENTER)
	check(p.health==59 and bag.cooldown==before and bag.items.med==2,"inventory freezes cooldown and blocks a second heal")
	await key(KEY_TAB)
	await wait_ticks(ceili(Pack.REUSE*60)+1)
	await key(KEY_G)
	check(bag.cooldown==0 and p.health==59 and not bag.discard("food"),"empty consumables cannot drop below zero")
	await key(KEY_TAB)
	await key(KEY_H)
	check(p.health==p.max_health and bag.items.med==1 and bag.cooldown==Pack.REUSE,"inventory heal clamps to maximum and spends one kit")
	if images:
		var at := app.inventory._action(2).get_center()
		await mouse(at*Vector2(get_window().size)/app.inventory.size,MOUSE_BUTTON_LEFT,7)
	else:
		await key(KEY_TAB)
	check(app.state=="playing" and p.shots==0,"closing inventory cannot shoot")

func _extraction() -> void:
	var r := app.battle.run
	var p := app.battle.player
	p.position = r.field.spots[2]-Vector3.UP*.22
	await key(KEY_E)
	check(r.searched.size()==Expedition.REQUIRED and r.unlocked and not r.called,"third distinct search unlocks the beacon")
	p.position = Field.EXIT
	p.immune = 40
	await key(KEY_E)
	check(r.called and r.inside and r.remaining<r.EVAC_TIME and r.horde.warning>0,"E starts a timed extraction with warning")
	await key(KEY_ESCAPE)
	var seconds := r.remaining
	var warning := r.horde.warning
	await wait_ticks(32)
	check(app.state=="paused" and r.remaining==seconds and r.horde.warning==warning,"pause freezes both evacuation and horde")
	await key(KEY_ESCAPE)
	p.position = Field.EXIT+Vector3.LEFT*(Field.RADIUS+.29)
	await wait_ticks(3)
	seconds = r.remaining
	await wait_ticks(82)
	check(not r.inside and r.remaining==seconds and r.horde.raging,"leaving the pad stops progress but not the attack")
	p.position = Field.EXIT
	await key(KEY_E)
	check(r.inside and r.remaining<seconds and r.horde.waves==1,"returning resumes progress without stacking another call")
	await wait_ticks(ceili(seconds*60)+4)
	check(app.state=="won" and app.battle.ended and r.success and r.remaining==0,"full ten seconds in the circle completes extraction")
	var summary := r.summary()
	check(summary.cargo==r.pack.items and summary.value==Pack.value(r.pack.items) and summary==app.menu.summary.run,"victory lists all recovered cargo and its value")
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	check(app.battle.run and app.battle.run.searched.is_empty() and app.battle.run.pack.weight()==1 and app.battle.run.pack.cooldown==0,"retry resets the expedition and keeps survival selected")

func _defeat() -> void:
	var session := app.battle
	var r := session.run
	var p := session.player
	p.position = r.field.spots[0]+Vector3(0,-.22,1.1)
	await key(KEY_E)
	p.position = Game.Arena.SPAWN
	r.pack.items.chip = 3
	r.pack.items.sample = 1
	# Skip the long daylight wait. A real AI attack still resolves the loss.
	r.horde._elapsed = r.horde.NIGHT_AT
	r.horde._next_wave = 0
	session.seconds = r.horde.NIGHT_AT
	session.spawn(Vector3(-.83,.05,5.85),1.95,20)
	session.spawn(Vector3(1.68,.05,4.03),1.78,28)
	await wait_ticks(78)
	check(r.horde.night and app.level.dusk==1 and app.level.sun.light_energy<app.level.daylight,"night changes street lighting")
	await shot("night")
	p.health = 13
	for i in 420:
		if app.state=="lost":
			break
		await get_tree().physics_frame
	await wait_ticks(28)
	check(app.state=="lost" and not r.success and p.health==0 and session.ended,"AI can end a survival run")
	await shot("survival_loss")
	var salvage := r.summary()
	check(salvage.cargo=={"med":0,"food":0,"metal":1,"chip":1,"parts":0,"sample":0} and salvage.value==42,"defeat removes issued supplies, halves each category and rounds down")
	check(salvage==r.summary() and salvage.original==r.pack.items and salvage==app.menu.summary.run,"re-reading the report cannot lose items twice")
	check(r.pack.consume("med",p)==0 and p.health==0 and r.pack.items.med==2,"dead players cannot consume supplies")
	await key(KEY_ESCAPE)
	check(app.state=="title" and not app.battle and app.level.dusk==0 and app.hud.mission.run==null and app.inventory.run==null,"returning to title clears survival state and night lighting")
	await key(KEY_DOWN)
	await key(KEY_DOWN)
	await key(KEY_ENTER)
	await key(KEY_TAB)
	check(app.state=="playing" and not app.battle.run and app.battle.player.stock==[56,120],"defence retains its normal loadout without survival controls")
