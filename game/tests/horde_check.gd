extends Node

const Horde := preload("res://survival/horde.gd")
const Arena := preload("res://world/block.gd")
const Field := preload("res://survival/field.gd")
const Battle := preload("res://core/battle.gd")
const Controls := preload("res://core/controls.gd")
const EXIT := Field.EXIT+Vector3.UP*.05
var arena: Arena
var battle: Battle
var failures := 0
var alarms := 0

func _ready() -> void:
	Controls.install()
	arena = Arena.new()
	add_child(arena)
	battle = Battle.new()
	add_child(battle)
	battle.setup(arena,115)
	battle.manual = true
	battle.cue.connect(func(key: String):
		if key=="alarm":
			alarms += 1)
	call_deferred("run")

func check(value: bool, label: String) -> void:
	print("PASS " if value else "FAIL ",label)
	if not value:
		failures += 1

func clear_enemies() -> void:
	for foe in battle.enemies:
		foe.free()
	battle.enemies.clear()

func placement() -> void:
	var h := Horde.new(234)
	var safe := true
	var distinct := {}
	var total := 0
	for at in Arena.ENTRIES+[Arena.SPAWN,EXIT,Vector3.ZERO]:
		battle.player.position = at
		for i in 18:
			battle.player.rotation.y = i*TAU/18.0
			var picked := h._location(battle)
			if not picked.is_finite() or picked.distance_to(at)<Horde.MIN_DISTANCE:
				safe = false
			elif picked.distance_to(EXIT)<Field.RADIUS or arena.nav.path(picked,at).size()<2:
				safe = false
			distinct[picked] = true
			total += 1
	check(safe and distinct.size()>45,"%d safe, reachable locations / %d distinct"%[total,distinct.size()])
	battle.player.position = Arena.SPAWN
	battle.player.rotation.y = 0

func simulate(slot: int) -> Dictionary:
	# Exercise real spawning without waiting for the AI to walk across the map.
	var h := Horde.new(1337)
	var first_warning := 0.0
	var first_wave := 0.0
	var counts := [0,0]
	var bounded := true
	var dusk := false
	alarms = 0
	for i in 1800:
		if slot>=0 and i%3==0:
			h.shot(slot)
		h.tick(.1,battle)
		if h.warning>0 and first_warning==0:
			first_warning = (i+1)*.1
		if h.raging and first_wave==0:
			first_wave = (i+1)*.1
		if i==749:
			dusk = not h.night and is_equal_approx(h.night_factor,.5)
		bounded = bounded and h.noise>=0 and h.noise<=1 and h.pressure>=0 and h.pressure<=1
		counts[int(h.night)] += battle.enemies.size()
		clear_enemies()
	check(bounded and dusk and h.night and h.night_factor==1.0,"bounded pressure and continuous dusk, slot=%d"%slot)
	check(first_warning>0 and absf(first_wave-first_warning-Horde.WARNING_TIME)<.15 and alarms in [h.waves,h.waves+1],"single alarm before each surge, slot=%d"%slot)
	return {"warning":first_warning,"patrol":counts[0],"night":counts[1],"waves":h.waves}

func limits() -> void:
	var h := Horde.new(99)
	h.shot(0)
	var pistol := h.noise
	h.tick(1.1,battle)
	check(h.noise==0,"single pistol shot decays")
	h.shot(1)
	check(h.noise>pistol,"rifle carries farther")
	var safe := true
	for i in 1300:
		h.tick(.1,battle)
		if battle.enemies.size()>(Horde.NIGHT_CAP if h.night else Horde.DAY_CAP):
			safe = false
	for a in battle.enemies:
		for b in battle.enemies:
			if a!=b and a.position.distance_to(b.position)<2.0:
				safe = false
	check(safe and battle.enemies.size()==Horde.NIGHT_CAP,"live cap and separation at saturation")
	clear_enemies()

func extraction(seed_value: int, yaw: float) -> void:
	var h := Horde.new(seed_value)
	battle.player.position = EXIT
	battle.player.rotation.y = yaw
	battle.player.health = 100
	battle.player.immune = 0
	alarms = 0
	h.signal_alarm()
	var first_damage := -1.0
	for i in 600:
		h.tick(1.0/60,battle)
		if i==20:
			check(h.warning>0 and battle.enemies.is_empty(),"extraction has advance warning")
		if i==190:
			h.signal_alarm()
		await get_tree().physics_frame
		if battle.player.health<100:
			first_damage = (i+1)/60.0
			break
	check(h.raging and h.waves==1 and alarms==1,"one surge on repeated call")
	check(first_damage>4 and first_damage<10,"extraction seed %d, first hit %.2f s"%[seed_value,first_damage])
	clear_enemies()

func run() -> void:
	await get_tree().physics_frame
	placement()
	var quiet := simulate(-1)
	var loud := simulate(1)
	print("quiet=",quiet," loud=",loud)
	check(quiet.night>quiet.patrol and quiet.warning>30,"time and night increase activity")
	check(loud.warning>=17.9 and loud.warning<quiet.warning and loud.patrol>quiet.patrol,"gunfire draws earlier and larger crowds")
	limits()
	await extraction(71,PI)
	await extraction(41,0)
	await extraction(155,-PI/2)
	await extraction(909,PI/2)
	if OS.get_cmdline_user_args().has("--all-headings"):
		for d in 30:
			await extraction(901+d,d*TAU/30)
	print("HORDE_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
