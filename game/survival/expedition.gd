extends RefCounted

const Pack := preload("res://survival/pack.gd")
const Field := preload("res://survival/field.gd")
const Horde := preload("res://survival/horde.gd")
const Assignment := preload("res://survival/assignment.gd")
const MUTATIONS := ["runner","armored","lurker","screamer"]
const BOSS_POINTS := [Vector3(0,.06,-8.9),Vector3(-2.35,.06,-17.6),Vector3(0,.06,18)]
const REQUIRED := 3
const EVAC_TIME := 10.0
const REACH := 2.35
var pack := Pack.new()
var field: Field
var horde: Horde
var caches: Array[Dictionary]
var searched: Dictionary = {}
var nearby := -1
var target := -1
var inside := false
var called := false
var remaining := EVAC_TIME
var message := ""
var message_time := 0.0
var success := false
var battle
var assignment: Assignment
var bashes := 0
var lab := false
var boss
var cleared := false
var variants := RandomNumberGenerator.new()
var arrivals := 0
var unlocked: bool:
	get:
		return searched.size()>=REQUIRED and (not lab or cleared)

func _init(session, seed_value: int) -> void:
	battle = session
	lab = battle.level.laboratory
	assignment = Assignment.new(seed_value)
	if seed_value:
		variants.seed = seed_value+3201
	field = Field.new()
	battle.add_child(field)
	field.setup(seed_value,battle.level.cache_sites)
	horde = Horde.new(seed_value)
	caches = Pack.generate(field.spots.size(),seed_value)
	if lab:
		caches[0] = {"chip":2,"rifle":24,"med":1}
		caches[5] = {"sample":1,"rifle":24,"parts":1}
	battle.player.stock.assign([14,30])
	field.set_status(false,false)
	_locate()

func specialize(foe, kind: String) -> void:
	if kind=="titan":
		foe.mutate(kind)
		return
	arrivals += 1
	if arrivals%2==1 or variants.randf()<.2:
		var mutation: String = MUTATIONS[variants.randi_range(0,MUTATIONS.size()-1)]
		foe.mutate(mutation)
		if mutation=="screamer":
			foe.shriek.connect(horde.shriek)

func _release_boss() -> void:
	# Pick a clear approach lane, avoiding close spawns even if the player
	# looted the cases in reverse order.
	var point: Vector3 = BOSS_POINTS[0]
	var best := -INF
	for spot: Vector3 in BOSS_POINTS:
		var distance: float = spot.distance_to(battle.player.position)
		var score := -absf(16-distance)
		if distance<10.5:
			score -= 100
		for enemy in battle.enemies:
			if enemy.position.distance_to(spot)<1.7:
				score -= 30
		if score>best:
			point = spot
			best = score
	boss = battle.spawn(point,2.06,37,"titan")
	boss.hear(battle.player.position,80)
	battle.cue.emit("alarm")

func on_kill(foe) -> void:
	if lab and foe==boss:
		cleared = true
		boss = null
		report("巨型变异体已消灭","clear")
		field.set_status(unlocked,false)

func report(text: String, key := "") -> void:
	message = text
	message_time = 2.45
	if not key.is_empty():
		battle.cue.emit(key)

func use(id: String, from_pack := false) -> bool:
	var p = battle.player
	if pack.cooldown>0:
		report("恢复冷却中   %.1f 秒"%pack.cooldown)
	elif pack.items.get(id,0)<=0:
		report("%s已用完"%Pack.LABELS[id])
	elif p.health>=p.max_health:
		report("生命已满")
	else:
		var amount := pack.consume(id,p)
		if amount:
			report("%s    生命 +%d"%[Pack.LABELS[id],amount],"" if from_pack else "heal")
			return true
	return false

func _locate() -> void:
	var p = battle.player
	var pos: Vector3 = p.global_position
	var flat := Vector3(pos.x,0,pos.z)
	inside = flat.distance_to(Field.EXIT)<=Field.RADIUS
	var closest := INF
	var best := REACH
	target = -1
	nearby = -1
	for i in field.spots.size():
		if caches[i].is_empty():
			continue
		var point := field.spots[i]
		var dist := pos.distance_to(point)
		if not searched.has(i) and dist<closest:
			closest = dist
			target = i
		if dist>=best:
			continue
		# The waist ray also blocks looting through a low divider from above.
		var q := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*.79,point,1)
		if p.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			best = dist
			nearby = i
	if nearby>=0 and not searched.has(nearby):
		target = nearby

func _interact() -> void:
	if inside and not called:
		if not unlocked:
			report("先消灭巨型变异体" if searched.size()>=REQUIRED else "还需搜索 %d 个补给箱"%(REQUIRED-searched.size()))
			return
		called = true
		horde.signal_alarm()
		field.set_status(true,true)
		report("求援信号已发出    守住撤离区","radio")
	elif nearby>=0:
		var i := nearby
		var first := not searched.has(i)
		searched[i] = true
		var taken := pack.transfer(caches[i],battle.player)
		if caches[i].is_empty():
			field.open_box(i)
		var text := Pack.describe(taken)
		if not caches[i].is_empty():
			text += "    " if not text.is_empty() else ""
			text += "箱内剩余 " + Pack.describe(caches[i])
		report(text,"cache" if first or not taken.is_empty() else "empty")
		if first and lab and searched.size()==2:
			_release_boss()
		if first and searched.size()==REQUIRED and unlocked:
			field.set_status(true,false)
			battle.cue.emit("clear")
		_locate()
	elif not called:
		report("靠近黄色补给箱或北门信标后再按 E")

func tick(dt: float) -> void:
	message_time = maxf(0,message_time-dt)
	pack.cooldown = maxf(0,pack.cooldown-dt)
	_locate()
	if Input.is_action_just_pressed("heal"):
		use("med")
	elif Input.is_action_just_pressed("eat"):
		use("food")
	elif Input.is_action_just_pressed("interact"):
		_interact()
	horde.tick(dt,battle)
	battle.level.set_night(horde.night_factor)
	# Once the signal is sent the crowd remains alerted. Leaving the pad
	# freezes the timer until the player fights their way back.
	if called and inside:
		var second := ceili(remaining)
		remaining = maxf(0,remaining-dt)
		if ceili(remaining)<second and second<=4 and second>1:
			battle.cue.emit("beacon")
		if remaining<=0:
			success = true

func summary() -> Dictionary:
	var cargo := pack.recovered(success)
	var contract_bonus := Assignment.BONUS if success and assignment.met(self) else 0
	var zone_bonus := 50 if success and lab else 0
	return {"searched":searched.size(),"cargo":cargo,"original":pack.items.duplicate(),
		"value":Pack.value(cargo),"waves":horde.waves,"called":called,
		"bonus":contract_bonus+zone_bonus,"lab":lab,"optional":assignment.title(self),
		"contract_bonus":contract_bonus,"zone_bonus":zone_bonus}
