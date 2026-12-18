extends Node
## Opt-in test of the actual shipped scene. It routes commands through normal
## input, observes the result, then shuts down. It cannot modify combat rules.
const Battle := preload("res://core/battle.gd")
const Survivor := preload("res://combat/survivor.gd")
const ACTIONS := ["fire","aim","reload","sprint","walk_forward","walk_back","walk_left","walk_right","bash","pistol","rifle","advance"]
var app
var failures := 0
var output := ""
var capture := false
var showcase := false
var snapped: Dictionary = {}
var readout: Array[String] = []
var frame_costs: Array[float] = []
var last_frame := 0
var measuring := false
var test_enemy := 0
var dwell := 0
var peak_enemies := 0
var used_bash := false
var backpedal := 0
var start_ms := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	app = get_parent()
	output = OS.get_user_data_dir().path_join("verification")
	DirAccess.make_dir_recursive_absolute(output)
	capture = DisplayServer.get_name()!="headless" and OS.get_cmdline_user_args().has("--screenshots")
	showcase = OS.get_cmdline_user_args().has("--showcase")

func log_line(s: String) -> void:
	print(s)
	readout.append(s)

func check(ok: bool, note: String) -> void:
	log_line(("PASS " if ok else "FAIL ")+note)
	if not ok:
		failures += 1

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if measuring and last_frame>0:
		frame_costs.append((now-last_frame)/1000.0)
	last_frame = now

func tick(count: int) -> void:
	for i in count:
		await get_tree().physics_frame

func press(code: Key) -> void:
	var event := InputEventKey.new()
	event.device = app.QA_DEVICE
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	Input.parse_input_event(event)
	await tick(2)
	var release := event.duplicate() as InputEventKey
	release.pressed = false
	Input.parse_input_event(release)
	await tick(2)

func snap(id: String) -> void:
	if not capture or snapped.has(id):
		return
	snapped[id] = true
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var result := image.save_png(output.path_join(id+".png"))
	check(result==OK,"frame "+id+" "+str(image.get_size()))

func release_all() -> void:
	for a in ACTIONS:
		Input.action_release(a)

func view_toward(p: Survivor, point: Vector3) -> float:
	# Two physics ticks can share a render frame. Consume the previous virtual
	# turn before measuring a new error, or the test applies it twice at 30 Hz.
	Input.flush_buffered_events()
	var d := point-p.camera.global_position
	var yaw := atan2(-d.x,-d.z)
	var target_pitch := atan2(d.y,Vector2(d.x,d.z).length())
	var gain := .0022*p.sensitivity*lerpf(1,.62,p.aim)
	var vec := Vector2(angle_difference(yaw,p.rotation.y)+p.kick.x,p.pitch-target_pitch+p.kick.y)
	var motion := InputEventMouseMotion.new()
	motion.device = app.QA_DEVICE
	# Ease into the target while recording a playthrough.
	var turn := (vec*.19).limit_length(.05) if showcase else vec.limit_length(.104)
	motion.relative = turn/gain
	motion.screen_relative = motion.relative
	Input.parse_input_event(motion)
	return vec.length()

func select_enemy(battle: Battle) -> Battle.Foe:
	var selected: Battle.Foe
	var best := INF
	var p := battle.player
	for foe in battle.enemies:
		if foe.dead or not foe.can_see():
			continue
		var dist := p.position.distance_to(foe.position)
		var priority := dist-(1.67 if foe.get_instance_id()==test_enemy else 0.0)
		if priority<best:
			selected = foe
			best = priority
	return selected

func campaign() -> void:
	await press(KEY_DOWN)
	await press(KEY_DOWN)
	await press(KEY_ENTER)
	await tick(22)
	check(app.state=="playing" and not app.battle.run,"select defense from title")
	if app.state!="playing":
		return
	var battle: Battle = app.battle
	var p := battle.player
	if showcase:
		battle.contact.connect(func(_a: Vector3,_b: Vector3,_flesh: bool,head: bool,fatal: bool,melee: bool):
			if fatal or melee:
				log_line("Time %.2f wave=%d slot=%s ammo=%d kills=%d head=%s melee=%s hp=%d"%[battle.seconds,battle.waves.index+1,p.weapon.short_name,p.ammo[p.equipped],battle.kills,head,melee,p.health])
		)
	var origin := p.position
	await tick(41)
	snap("opening")
	Input.action_press("walk_forward")
	await tick(80 if showcase else 39)
	Input.action_release("walk_forward")
	await tick(13)
	check(p.position.distance_to(origin)>1.9,"movement")
	if not showcase:
		await press(KEY_ESCAPE)
		var time := battle.seconds
		await tick(26)
		check(app.state=="paused" and battle.seconds==time,"pause freezes simulation")
		await press(KEY_ESCAPE)
		check(app.state=="playing","continue")
	var wave := 0
	measuring = true
	var t0 := Time.get_ticks_msec()
	var selected_slot := 1
	for i in 6450:
		await get_tree().physics_frame
		if app.state!="playing":
			break
		peak_enemies = maxi(peak_enemies,battle.enemies.size())
		if i%5==0:
			Input.action_release("fire")
			Input.action_release("reload")
			Input.action_release("advance")
			Input.action_release("bash")
		if backpedal>0:
			backpedal -= 1
			if backpedal==0:
				Input.action_release("walk_back")
		if i%5==0:
			Input.action_release("pistol")
			Input.action_release("rifle")
		if battle.waves.rest>0:
			if battle.waves.rest>5.2:
				snap("clear")
			if p.reload_left>p.weapon.reload_seconds*.32 and p.reload_left<p.weapon.reload_seconds*.61:
				snap("reloading")
			Input.action_release("aim")
			if showcase:
				var location := Vector3(-.2,1.57,-13) if wave==0 else Vector3(1.48,1.57,-6.2)
				view_toward(p,location)
				if battle.waves.rest<5.18 and battle.waves.rest>4.34:
					Input.action_press("walk_left" if wave==0 else "walk_right")
				else:
					Input.action_release("walk_left")
					Input.action_release("walk_right")
			if p.ammo[p.equipped]<p.weapon.capacity and i%5==2:
				Input.action_press("reload")
			if battle.waves.rest<3.35 and i%5==2:
				Input.action_press("advance")
			continue
		if wave!=battle.waves.index:
			wave = battle.waves.index
			selected_slot = 0 if wave==1 else 1
		if selected_slot!=p.equipped and p.swap_left==0 and i%5==2:
			Input.action_press("pistol" if selected_slot==0 else "rifle")
		var foe := select_enemy(battle)
		if not foe:
			Input.action_release("aim")
			continue
		var distance := foe.position.distance_to(p.position)
		if showcase and battle.kills==0 and not used_bash and battle.seconds<11:
			view_toward(p,foe.body.global_position if distance<4 else foe.head.global_position)
			if distance<1.72 and i%5==2:
				Input.action_press("bash")
				used_bash = true
				backpedal = 64
				Input.action_press("walk_back")
			continue
		if not showcase and battle.seconds<6.32 and distance>4.33:
			continue
		if foe.get_instance_id()!=test_enemy:
			test_enemy = foe.get_instance_id()
			dwell = 0
		var head_target := wave==1 or battle.kills%3!=0
		if not head_target:
			var cover := PhysicsRayQueryParameters3D.create(p.camera.global_position,foe.body.global_position,1)
			head_target = not p.get_world_3d().direct_space_state.intersect_ray(cover).is_empty()
		var point := foe.head.global_position if head_target else foe.body.global_position
		if distance>10.0 and not (showcase and wave==1 and distance<13):
			Input.action_press("aim")
		else:
			Input.action_release("aim")
		var error := view_toward(p,point)
		if error<.04:
			dwell += 1
		if error<.05 and distance<8 and p.aim<.11 and p.reload_left<=0 and battle.kills>0:
			snap("encounter")
		if p.aim>.99 and error<.04 and p.equipped==1:
			snap("aim")
		if p.equipped==0 and p.swap_left==0 and p.aim<.1:
			snap("handgun")
		if p.reload_left>p.weapon.reload_seconds*.32 and p.reload_left<p.weapon.reload_seconds*.61:
			snap("reloading")
		if p.last_shot<.034 and p.equipped==1 and battle.kills==0:
			snap("burst")
		if p.hit_head and p.hit_kill and p.last_hit<.19:
			snap("hit")
		if showcase and wave==1 and battle.waves.cleared<2 and distance>4.4 and dwell<237:
			continue
		if showcase and wave==2 and battle.waves.cleared==0 and p.health==100 and dwell<358:
			continue
		if p.ammo[p.equipped]==0 and i%5==2:
			Input.action_press("reload")
		elif error<.029 and dwell>(29 if showcase else 11) and p.next_fire<.012 and p.swap_left<=0 and i%5==2:
			Input.action_press("fire")
	measuring = false
	release_all()
	var real := (Time.get_ticks_msec()-t0)/1000.0
	log_line("Combat seconds=%.2f kills=%d heads=%d health=%d rounds=%d accuracy=%d%% peak actors=%d"%[battle.seconds,battle.kills,battle.headshots,p.health,p.shots,battle.accuracy(),peak_enemies])
	if OS.get_cmdline_user_args().has("--timing") and not frame_costs.is_empty() and real>0:
		frame_costs.sort()
		log_line("Observed render loop frames=%d elapsed=%.2fs mean=%.1f fps p50=%.2f ms p95=%.2f ms"%[frame_costs.size(),real,frame_costs.size()/real,frame_costs[frame_costs.size()/2],frame_costs[floori(frame_costs.size()*.95)]])
	check(app.state=="won" and battle.kills==18 and battle.waves.finished() and p.health>0,"victory and summary after 3 waves")
	await tick(165 if showcase else 28)
	await snap("outcome")
	if app.state=="won" and not showcase:
		await press(KEY_ENTER)
		await tick(6)
		check(app.state=="playing" and app.battle.kills==0 and app.battle.player.health==100,"restart from victory")
		await press(KEY_ESCAPE)
		await press(KEY_UP)
		await press(KEY_ENTER)
		check(app.state=="title" and app.battle==null,"return to title")

func repeat_start() -> void:
	var baseline := 0
	var highest := 0
	for i in 31:
		await press(KEY_DOWN)
		await press(KEY_DOWN)
		await press(KEY_ENTER)
		await tick(41)
		if app.state!="playing" or app.battle.enemies.is_empty() or app.battle.kills!=0:
			check(false,"reset cycle %d"%i)
			return
		await press(KEY_ESCAPE)
		await press(KEY_UP)
		await press(KEY_ENTER)
		await tick(8)
		if app.state!="title":
			check(false,"return cycle %d"%i)
			return
		var count := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if i==0:
			baseline = count
		highest = maxi(highest,count)
	log_line("Nodes after return initial=%d maximum=%d"%[baseline,highest])
	check(highest<=baseline+1,"31 restarts without retained scene nodes")

func run() -> void:
	start_ms = Time.get_ticks_msec()
	await tick(154 if showcase else 41)
	var engine := Engine.get_version_info()
	log_line("Engine=%s features=%s device=%s resolution=%s"%[engine.string,"editor" if OS.has_feature("editor") else "Windows export",RenderingServer.get_video_adapter_name(),get_window().size])
	check(app.state=="title" and app.menu.visible,"ready")
	await snap("menu")
	await campaign()
	if OS.get_cmdline_user_args().has("--repeat") and app.state=="title":
		await repeat_start()
	log_line("VERIFY_COMPLETE failures=%d elapsed=%.2fs"%[failures,(Time.get_ticks_msec()-start_ms)/1000.0])
	var out := FileAccess.open(output.path_join("result.txt"),FileAccess.WRITE)
	if out:
		out.store_string("\n".join(readout)+"\n")
		out.close()
	app.shutdown(int(failures>0))
