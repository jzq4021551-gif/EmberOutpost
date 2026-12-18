extends Node3D

const Arena := preload("res://world/block.gd")
const Survivor := preload("res://combat/survivor.gd")
const Foe := preload("res://enemies/infected.gd")
const Waves := preload("res://core/waves.gd")
const Expedition := preload("res://survival/expedition.gd")
signal result(victory: bool)
signal cue(key: String)
signal spatial(key: String, point: Vector3)
signal wave_start(index: int)
signal contact(point: Vector3, normal: Vector3, flesh: bool, head: bool, fatal: bool, melee: bool)
var level: Arena
var player: Survivor
var enemies: Array[Foe] = []
var waves := Waves.new()
var run: Expedition
var kills := 0
var headshots := 0
var seconds := 0.0
var ended := false
var conclusion := 0.0
var manual := false

func setup(block: Arena, seed_value := 0, survival := false) -> void:
	name = "Battle"
	process_mode = Node.PROCESS_MODE_PAUSABLE
	level = block
	player = Survivor.new()
	player.position = Arena.SPAWN
	add_child(player)
	if seed_value!=0:
		waves.rng.seed = seed_value
		player.rng.seed = seed_value+1
	player.nearby = enemies
	player.died.connect(_lose)
	player.shot.connect(_fired)
	player.action_sound.connect(cue.emit)
	player.footstep.connect(func(fast: bool): cue.emit("run" if fast else "step"))
	player.wounded.connect(func(_point: Vector3): cue.emit("pain"))
	player.impact.connect(_impact)
	if survival:
		run = Expedition.new(self,seed_value)

func spawn(at: Vector3, speed := 1.8, variant := 0, kind := "") -> Foe:
	var foe := Foe.new()
	foe.position = at
	foe.configure(player,level.nav,variant,speed)
	foe.killed.connect(_killed)
	foe.sound.connect(spatial.emit)
	add_child(foe)
	enemies.append(foe)
	if run and run.lab:
		run.specialize(foe,kind)
	return foe

func _physics_process(dt: float) -> void:
	if ended:
		return
	if conclusion>0:
		conclusion -= dt
		player.last_shot += dt
		player.last_hit += dt
		player.kick *= exp(-8.0*dt)
		player.pose()
		_simulate_enemies(dt)
		if conclusion<=0:
			ended = true
			result.emit(true)
		return
	seconds += dt
	if run:
		run.tick(dt)
		if run.success:
			ended = true
			result.emit(true)
			return
	elif not manual:
		var wave := waves.index
		if waves.tick(dt):
			var spot := waves.location(player.position,enemies)
			var speed: float = waves.PACES[waves.index]*waves.rng.randf_range(.92,1.11)
			spawn(spot,speed,waves.rng.randi_range(0,63))
		if wave!=waves.index:
			wave_start.emit(waves.index)
			cue.emit("alarm")
	player.simulate(dt)
	_simulate_enemies(dt)

func _simulate_enemies(dt: float) -> void:
	for i in range(enemies.size()-1,-1,-1):
		var foe := enemies[i]
		foe.simulate(dt,enemies)
		if foe.is_queued_for_deletion():
			enemies.remove_at(i)
		if ended:
			break

func _fired(slot: int) -> void:
	for foe in enemies:
		foe.hear(player.position,player.alert_radius)
	var shot := "rifle" if slot==1 else "pistol"
	cue.emit(shot+"_quiet" if player.mods[slot]=="suppressor" else shot)
	if run:
		run.horde.shot(slot,player.noise_factor)

func _impact(point: Vector3, normal: Vector3, flesh: bool, head: bool, fatal: bool, melee: bool) -> void:
	if run and fatal and melee:
		run.bashes += 1
	contact.emit(point,normal,flesh,head,fatal,melee)
	if flesh:
		cue.emit("critical" if head else ("bash" if melee else "hit"))
	else:
		spatial.emit("stone",point)

func _killed(_foe: CharacterBody3D, headshot: bool) -> void:
	kills += 1
	headshots += int(headshot)
	if run:
		run.on_kill(_foe)
		return
	waves.cleared += 1
	if not manual and waves.remaining()==0:
		if waves.finished():
			conclusion = .79
		else:
			waves.rest = Waves.BREAK
			cue.emit("clear")

func _lose() -> void:
	if not ended:
		ended = true
		result.emit(false)

func accuracy() -> int:
	return roundi(100.0*player.hits/maxi(1,player.shots))
