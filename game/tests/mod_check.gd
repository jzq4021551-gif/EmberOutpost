extends "res://tests/battle_check.gd"

const ViewModel := preload("res://combat/viewmodel.gd")
const Loadout := preload("res://progression/loadout.gd")
const Horde := preload("res://survival/horde.gd")
const HUD := preload("res://ui/combat_hud.gd")
var view: ViewModel
var hud: HUD

func sortie(ids: Array, rank: int) -> void:
	if battle:
		view.bind(null)
		if hud:
			hud.mission.bind(null)
			hud.hide()
		battle.queue_free()
		await frames(1)
	battle = Battle.new()
	add_child(battle)
	battle.setup(level,227,true)
	Loadout.apply(battle,{"pistol":rank,"rifle":rank,"combat":rank,"tech":rank})
	battle.player.set_mods(ids)
	view.bind(battle.player)
	if hud:
		hud.attach(battle)
	await frames(5)

func model_matches(slot: int, id: String) -> bool:
	var model := view.models[slot]
	for key: String in model.devices:
		var device: MeshInstance3D = model.devices[key]
		if device.visible!=(key==id):
			return false
		if device.visible:
			var front: float = model.tip.z+device.get_aabb().position.z*device.scale.z
			if front>=model.tip.z or not is_equal_approx(front,model.flash.position.z):
				return false
	return id!="standard" or model.flash.position==model.tip

func fired(slot: int, id: String, rank: int) -> void:
	var choices := ["standard","standard"]
	choices[slot] = id
	choices[1-slot] = "brake" if id=="suppressor" else "suppressor"
	await sortie(choices,rank)
	var p := battle.player
	choices.clear()
	if slot==0:
		await press("pistol",27)
	var label := "%s / %s / rank %d"%[p.weapon.short_name,id,rank]
	check(p.equipped==slot and p.mods[slot]==id and model_matches(slot,id),"independent slot and aligned muzzle "+label)
	var target := battle.spawn(Vector3(0,.05,7.3))
	var listener := battle.spawn(Vector3(-14,.05,-3))
	await frames(8)
	check(listener.state==listener.State.ROAM and not listener.can_see(),"listener behind bus")
	var observed := {}
	p.shot.connect(func(_slot: int):
		observed.kick = p.kick.y
		observed.noise = battle.run.horde.noise
		observed.heard = listener.state==listener.State.CHASE)
	face(target.body.global_position)
	await press("fire",1)
	var quiet := id=="suppressor"
	var noise := .30 if quiet else 1.20
	var damage := roundi((39.0 if slot==0 else 28.0)*(1+.1*rank)*(.92 if quiet else 1.0))
	var kick := deg_to_rad(1.15 if slot==0 else .68)*(1.0-.1*rank)*(1.0 if quiet else .70)
	var volume := (.085 if slot==0 else .155)*(1.0-.2*rank)*noise
	var radius := (24 if slot==0 else 39)*noise
	check(target.health==100-damage and p.ammo[slot]==p.weapon.capacity-1,"torso damage %d and one round spent"%damage)
	check(is_equal_approx(observed.get("kick",0.0),kick) and is_equal_approx(observed.get("noise",0.0),volume),"recoil, noise and permanent bonuses "+label)
	check(is_equal_approx(p.alert_radius,radius) and observed.get("heard")==(not quiet),"hearing response "+label)
	check(is_equal_approx(p.reload_seconds,p.weapon.reload_seconds*(1.0-.1*rank)),"handling bonus unchanged")

func defence() -> void:
	view.bind(null)
	await reset(true)
	var p := battle.player
	view.bind(p)
	check(p.mods==["standard","standard"] and model_matches(0,"standard") and model_matches(1,"standard"),"defence clears both devices and flash offsets")
	check(p.ARMS[0].damage==39 and p.ARMS[1].damage==28 and p.ARMS[0].alert_radius==24 and p.ARMS[1].alert_radius==39,"shared specifications intact")
	p.set_mods(["unknown"])
	check(p.mods==["standard","standard"] and p.noise_factor==1.0 and p.recoil_scale==1.0,"unsupported or missing choice falls back to standard")
	var director := Horde.new(211)
	director.shot(1)
	check(is_equal_approx(director.noise,.155),"standard gunshot compatible with older callers")
	director.shriek()
	director.tick(.1,battle)
	director.shriek()
	director.tick(.1,battle)
	check(is_equal_approx(director.warning,3.8),"early shriek grants one full warning without stacking")
	for i in 41:
		director.tick(.1,battle)
		director.shriek()
	check(director.raging and director.waves==1 and director.warning==0,"repeated calls cannot restart surge")
	director.signal_alarm()
	director.tick(.1,battle)
	check(is_equal_approx(director.warning,.9),"extraction alarm remains available")

func snap(label: String) -> void:
	await RenderingServer.frame_post_draw
	var folder := ProjectSettings.globalize_path("res://../.local/shots")
	DirAccess.make_dir_recursive_absolute(folder)
	var image := get_viewport().get_texture().get_image()
	check(image.save_png(folder.path_join("mod_"+label+".png"))==OK,"captured "+label)

func graphics() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud = HUD.new()
	layer.add_child(hud)
	for id: String in ["suppressor","brake"]:
		await sortie([id,id],2)
		battle.player.motion_scale = 0
		await frames(35)
		for slot: int in [1,0]:
			if slot==0:
				await press("pistol",28)
			var label := id+"_"+battle.player.weapon.short_name
			await snap(label)
			Input.action_press("aim")
			await frames(15)
			await snap(label+"_aim")
			Input.action_release("aim")
			await frames(15)
			await press("fire",1)
			await snap(label+"_fire")
			await press("reload",26)
			await snap(label+"_reload")
			await frames(68)

func run() -> void:
	view = ViewModel.new()
	add_child(view)
	for rank: int in [0,2]:
		for slot in 2:
			for id: String in ["suppressor","brake"]:
				await fired(slot,id,rank)
	await defence()
	if DisplayServer.get_name()!="headless":
		await graphics()
	print("MOD_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
