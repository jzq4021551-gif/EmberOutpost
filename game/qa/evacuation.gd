extends "res://qa/campaign.gd"
## --verify --survival follows the same input path as the shipping game.
## Only read the live expedition. Never move the actor or force phase changes.

const Field := preload("res://survival/field.gd")
const ROUTE := [0,1,5] # Tutorial case, east divider, west of the intersection.

func _steer(battle: Battle, goal: Vector3) -> Vector3:
	var here := battle.player.position
	var nav := battle.level.nav
	if nav.clear_line(here,goal):
		return goal
	# Turn toward the furthest visible waypoint, not through a corner.
	var path := nav.path(here,goal)
	for index in range(path.size()-1,0,-1):
		var step := Vector3(path[index].x,0,path[index].y)
		if index==1 or nav.clear_line(here,step):
			return step
	return goal

func _engage(battle: Battle, max_distance: float) -> bool:
	peak_enemies = maxi(peak_enemies,battle.enemies.size())
	var p := battle.player
	var foe := select_enemy(battle)
	if not foe or foe.position.distance_to(p.position)>max_distance:
		return false
	test_enemy = foe.get_instance_id()
	var distance := foe.position.distance_to(p.position)
	if distance>8.0:
		Input.action_press("aim")
	var error := view_toward(p,foe.head.global_position)
	if battle.run.called and error<.035 and distance<8.0 and p.aim<.15:
		snap("defense")
	if error<clampf(.14/distance,.009,.042):
		Input.action_press("fire")
	return true

func _approach(battle: Battle, index: int) -> bool:
	var mission := battle.run
	var p := battle.player
	var gate := index<0
	var goal := Field.EXIT if gate else mission.field.spots[index]
	for i in 900:
		await get_tree().physics_frame
		release_all()
		if app.state!="playing":
			break
		if (mission.inside if gate else mission.nearby==index):
			# Coast to a stop before framing the case or the rescue hatch.
			await tick(10)
			var focus := Field.EXIT+Vector3(0,1,-3.3) if gate else goal+Vector3.UP*.38
			for turn in 95:
				if view_toward(p,focus)<.008:
					break
				await tick(1)
			await tick(9)
			return app.state=="playing" and (mission.inside if gate else mission.nearby==index)
		if _engage(battle,4.8):
			continue
		var waypoint := _steer(battle,goal)
		waypoint.y = 1.43
		if view_toward(p,waypoint)<.31:
			Input.action_press("walk_forward")
	log_line("Route stopped at %s goal=%s state=%s"%[p.position,goal,app.state])
	return false

func _scavenge(battle: Battle) -> void:
	var mission := battle.run
	await snap("salvage")
	for index: int in ROUTE:
		if not await _approach(battle,index):
			check(false,"approach case %d"%index)
			return
		if index==ROUTE[0]:
			await snap("cache")
		await press(KEY_E)
		await tick(26 if not showcase else 65)
		check(mission.searched.has(index),"search case %d at %.2fs"%[index,battle.seconds])
		if index==ROUTE[0]:
			check(mission.pack.items.metal>0 and battle.player.stock[1]>30,"cargo and ammunition transferred")
			await snap("looted")
	check(mission.unlocked,"rescue beacon unlocked")
	await press(KEY_TAB)
	var frozen := battle.seconds
	await tick(120 if showcase else 26)
	check(app.state=="pack" and app.inventory.visible and battle.seconds==frozen and mission.pack.weight()>1,"backpack pauses a loaded run")
	await snap("pack")
	await press(KEY_TAB)
	check(app.state=="playing" and not app.inventory.visible and battle.seconds>frozen,"close backpack and resume")
	if not await _approach(battle,-1):
		check(false,"approach rescue pad")
		return
	await snap("beacon")
	await press(KEY_E)
	check(mission.called and mission.inside,"radio call accepted inside perimeter")
	await tick(31)
	await snap("evac")
	for i in 850:
		await get_tree().physics_frame
		release_all()
		if app.state!="playing":
			break
		if not _engage(battle,22.0):
			view_toward(battle.player,Vector3(.6,1.38,-6))
		if mission.remaining<2.9:
			snap("countdown")

func campaign() -> void:
	await press(KEY_ENTER)
	await tick(37)
	check(app.state=="playing" and app.battle.run!=null,"Enter starts an expedition")
	if failures>0:
		return
	var battle: Battle = app.battle
	var mission := battle.run
	var p := battle.player
	var t0 := Time.get_ticks_msec()
	measuring = true
	await _scavenge(battle)
	measuring = false
	release_all()
	var real := (Time.get_ticks_msec()-t0)/1000.0
	log_line("Expedition seconds=%.2f searched=%d load=%d waves=%d kills=%d heads=%d health=%d rounds=%d accuracy=%d%% peak actors=%d"%[
		battle.seconds,mission.searched.size(),mission.pack.weight(),mission.horde.waves,
		battle.kills,battle.headshots,p.health,p.shots,battle.accuracy(),peak_enemies])
	if OS.get_cmdline_user_args().has("--timing") and not frame_costs.is_empty() and real>0:
		frame_costs.sort()
		log_line("Observed render loop frames=%d elapsed=%.2fs mean=%.1f fps p50=%.2f ms p95=%.2f ms"%[
			frame_costs.size(),real,frame_costs.size()/real,frame_costs[frame_costs.size()/2],frame_costs[floori(frame_costs.size()*.95)]])
	check(battle.kills>0 and mission.horde.waves>0,"fought infected and survived a surge")
	check(app.state=="won" and mission.success and mission.remaining<=0 and p.health>0,"extraction completed")
	if app.state!="won":
		return
	var report: Dictionary = app.menu.summary.get("run",{})
	check(report.get("cargo")==mission.pack.items and report.get("searched")==ROUTE.size(),"all carried supplies recovered on the results screen")
	await tick(165 if showcase else 32)
	await snap("extracted")
	await press(KEY_ENTER)
	await tick(55 if showcase else 9)
	check(app.state=="shelter" and app.battle==null and app.profile.wins==1 and app.profile.runs==1,"first win credited once in the shelter")
	if app.state!="shelter":
		return
	await snap("shelter")
	check(app.profile.stash==report.cargo and app.profile.points>=1,"stash and skill point match extraction")
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await tick(55 if showcase else 7)
	await press(KEY_ENTER)
	await tick(75 if showcase else 9)
	await snap("store")
	check(app.profile.levels.store==1 and app.profile.stash.metal==report.cargo.metal-2,"upgrade storage using recovered metal")
	await press(KEY_3)
	await press(KEY_DOWN)
	await tick(48 if showcase else 7)
	await press(KEY_ENTER)
	await tick(71 if showcase else 9)
	await snap("skills")
	check(app.profile.levels.survival==1 and app.profile.points==0,"learn survival training with the first point")
	await press(KEY_SPACE)
	await tick(55 if showcase else 8)
	var next: Battle = app.battle
	check(app.state=="playing" and next and next.run!=null and next.run.searched.is_empty() and not next.run.called and next.kills==0 and next.player.health==110 and next.run.pack.capacity==14,"second expedition with 110 HP and 14 load")
	await snap("upgraded")
	await press(KEY_ESCAPE)
	await press(KEY_UP)
	await press(KEY_ENTER)
	check(app.state=="title" and app.battle==null and app.profile.runs==1,"abandoning a new run does not grant rewards")
