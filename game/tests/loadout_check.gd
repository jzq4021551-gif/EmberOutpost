extends "res://tests/battle_check.gd"

const Loadout := preload("res://progression/loadout.gd")
const FULL := {"bench":2,"clinic":2,"store":2,"lab":2,"pistol":2,"rifle":2,"combat":2,"survival":2,"tech":2}

func expedition(levels: Dictionary) -> void:
	if battle:
		battle.queue_free()
		await frames(1)
	battle = Battle.new()
	add_child(battle)
	battle.setup(level,227,true)
	Loadout.apply(battle,levels)
	await frames(5)

func supplies(rank: int) -> void:
	var p := battle.player
	var bag := battle.run.pack
	check(bag.items.med==1+rank and bag.weight()==1+rank and bag.capacity==12+2*rank,"clinic grants and storage capacity")
	check(bag.recovered(false).med==0 and bag.recovered(true).med==1+rank,"issued kits only return after extraction")
	p.take_damage(70,Vector3.ZERO)
	var before := p.health
	check(battle.run.use("med") and p.health-before==45+5*rank and bag.items.med==rank,"medical recovery uses survival training")
	check(bag.recovered(false).med==0,"used kits cannot create negative salvage")
	var cache := {"med":4,"food":3,"chip":3}
	bag.transfer(cache,p)
	var loss := bag.recovered(false)
	check(loss.med==1 and loss.food==1 and loss.chip==1 and bag.items.med==rank+4,"subtract original allocation before halving each resource")
	var win := bag.recovered(true)
	check(win==bag.items and win.med==rank+4,"full carried inventory kept on victory")
	win.med = 0
	check(bag.items.med==rank+4 and bag.recovered(false)==loss,"settlement does not mutate the pack")
	bag.cooldown = 0
	p.health = 20
	check(bag.consume("food",p)==20 and p.health==40,"food recovery unaffected by medical training")

func weapon_check(slot: int, rank: int) -> void:
	var p := battle.player
	if slot==0:
		await press("pistol",26)
	var foe := battle.spawn(Vector3(0,.05,7.3))
	await frames(7)
	var observed := {}
	p.shot.connect(func(_slot: int):
		observed.kick = p.kick.y
		observed.noise = battle.run.horde.noise
	)
	p.action_sound.connect(func(cue: String):
		if cue=="mag_in":
			observed.seated = p.reload_left
	)
	var stock := p.stock[slot]
	face(foe.body.global_position)
	await press("fire",1)
	var damage: int = [[39,43,47],[28,31,34]][slot][rank]
	var handling := 1.0-.1*rank
	var kick := deg_to_rad(1.15 if slot==0 else .68)*handling
	var noise := (.085 if slot==0 else .155)*(1.0-.2*rank)
	check(p.equipped==slot and foe.health==100-damage,"slot %d rank %d live torso damage %d"%[slot,rank,damage])
	check(is_equal_approx(observed.get("kick",0.0),kick) and is_equal_approx(observed.get("noise",0.0),noise),"recoil and horde noise on the shot signal")
	var seconds := (1.18 if slot==0 else 1.68)*handling
	var ticks := ceili(seconds*60)
	Input.action_press("reload")
	# Binding updates can arrive on the following physics tick. Time from
	# the simulation's first reload frame, independent of render cadence.
	for frame in 3:
		await frames(1)
		if p.reload_left>0:
			break
	Input.action_release("reload")
	check(is_equal_approx(p.reload_seconds,seconds) and p.reload_progress<.03,"scaled reload starts with an empty progress bar")
	await frames(floori(ticks*.5)-1)
	check(absf(p.reload_progress-.5)<.02 and p.stock[slot]==stock,"midpoint progress, no ammunition transferred yet")
	await frames(ticks-floori(ticks*.5)-1)
	check(p.reload_left>0 and p.ammo[slot]==p.weapon.capacity-1,"magazine stays short until the last tick")
	await frames(1)
	check(p.reload_left==0 and p.reload_progress==1 and p.ammo[slot]==p.weapon.capacity and p.stock[slot]==stock-1,"reload finishes on the expected tick")
	check(absf(observed.get("seated",0.0)-.38*handling)<.017,"magazine cue follows adjusted animation speed")

func run() -> void:
	for rank in 3:
		for slot in 2:
			var levels := FULL.duplicate()
			for id: String in levels:
				levels[id] = rank
			# Different tiers expose any accidental sharing between weapon slots.
			levels["rifle" if slot==0 else "pistol"] = 0
			await expedition(levels)
			var player := battle.player
			check(player.health==100+10*rank and player.max_health==player.health and player.stock==[14,30+10*rank],"rank %d initial health and reserves"%rank)
			await weapon_check(slot,rank)
			if slot==0:
				supplies(rank)
	await expedition(FULL)
	var foe := battle.spawn(Vector3(0,.05,7.3))
	await frames(7)
	face(foe.head.global_position)
	await press("fire",1)
	check(foe.health==13,"upgraded headshot rounds once after regional scaling")
	await reset(true)
	Loadout.apply(battle,FULL)
	var p := battle.player
	check(p.max_health==100 and p.stock==[56,120] and p.weapon_tier==[0,0] and p.handling_scale==1.0,"defence ignores expedition upgrades")
	check(p.ARMS[0].damage==39 and p.ARMS[1].damage==28 and is_equal_approx(p.reload_seconds,1.68) and is_equal_approx(p.weapon.recoil_degrees,.68),"weapon resources unchanged")
	await expedition({})
	check(battle.player.max_health==100 and battle.run.pack.items.med==1 and battle.run.pack.capacity==12 and battle.player.stock==[14,30],"fresh expedition ignores previous upgrades")
	print("LOADOUT_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
