extends "res://qa/evacuation.gd"

## Exercise the shipped laboratory using only player controls, including
## killing the boss, looting, extracting, and returning to the original map.
func campaign() -> void:
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	await tick(41)
	check(app.state=="playing" and app.level.laboratory,"laboratory from title")
	if failures>0:
		return
	var b: Battle = app.battle
	var mission := b.run
	var start := Time.get_ticks_msec()
	measuring = true
	await snap("lab_opening")
	for i in ROUTE:
		if not await _approach(b,i):
			check(false,"laboratory approach %d"%i)
			return
		await press(KEY_E)
		await tick(20)
		check(mission.searched.has(i),"laboratory case %d"%i)
		if i==1:
			check(is_instance_valid(mission.boss) and not mission.unlocked,"second case releases titan")
			await press(KEY_TAB)
			await tick(12)
			await snap("lab_map")
			await press(KEY_TAB)
			await _fight(b)
			check(mission.cleared and b.player.health>0,"titan killed by gunfire")
			if not mission.cleared:
				return
	if not mission.unlocked or not await _approach(b,-1):
		check(false,"laboratory evacuation approach")
		return
	await press(KEY_E)
	check(mission.called,"boss and search objectives allow evacuation")
	for i in 760:
		await get_tree().physics_frame
		release_all()
		if app.state!="playing":
			break
		if not _engage(b,23):
			view_toward(b.player,Vector3(1,1.55,5))
		if b.player.health<=54 and mission.pack.cooldown<=0:
			Input.action_press("heal")
		else:
			Input.action_release("heal")
		if mission.remaining<4.5:
			snap("lab_gate")
	release_all()
	Input.action_release("heal")
	measuring = false
	var real := (Time.get_ticks_msec()-start)/1000.0
	if OS.get_cmdline_user_args().has("--timing") and not frame_costs.is_empty() and real>0:
		frame_costs.sort()
		log_line("Lab loop frames=%d elapsed=%.2fs mean=%.1f fps p50=%.2f ms p95=%.2f ms"%[
			frame_costs.size(),real,frame_costs.size()/real,frame_costs[frame_costs.size()/2],frame_costs[floori(frame_costs.size()*.95)]])
	log_line("Lab time=%.2f kills=%d heads=%d hp=%d shots=%d waves=%d xp=%d"%[b.seconds,b.kills,b.headshots,b.player.health,b.player.shots,mission.horde.waves,app.profile.xp])
	check(app.state=="won" and app.profile.wins==1 and app.profile.xp>=150,"lab bonus deposited on extraction")
	await tick(30)
	await snap("lab_result")
	if app.state=="won":
		await press(KEY_DOWN)
		await press(KEY_ENTER)
		check(app.level.laboratory and app.battle.run and not app.battle.run.cleared,"lab retry resets boss")
		await press(KEY_ESCAPE)
		await press(KEY_UP)
		await press(KEY_ENTER)
		check(app.state=="title" and not app.level.laboratory,"street restored on title")

func _fight(b: Battle) -> void:
	for i in 970:
		await get_tree().physics_frame
		release_all()
		if app.state!="playing" or b.run.cleared:
			break
		var target := select_enemy(b)
		if target:
			if i<45:
				view_toward(b.player,b.run.boss.head.global_position)
			else:
				_engage(b,30)
			if i>34:
				snap("titan")
		else:
			if view_toward(b.player,b.run.boss.head.global_position)<.18:
				Input.action_press("walk_forward")
	release_all()
