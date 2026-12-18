extends RefCounted

## Expedition director. All clocks run on the battle physics tick so pausing
## cannot consume the warning window or queue reinforcements off-screen.
const Grid := preload("res://world/street_grid.gd")
const NIGHT_AT := 90.0
const MIN_DISTANCE := 10.5
const DAY_CAP := 7
const NIGHT_CAP := 9
const WARNING_TIME := 4.0
const CALL_WARNING := 1.0
const SURGE_TIME := 10.0
const SAMPLES_PER_SIDE := 6
const EDGE_X := Grid.HALF_X-1.5
const EDGE_Z := Grid.HALF_Z-2.0

var pressure := 0.0
var noise := 0.0
var shot_noise_scale := 1.0
var warning := 0.0
var raging := false
var waves := 0
var night := false
var night_factor := 0.0

var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _next_wave: float
var _surge_left := 0.0
var _reinforcements := 0
var _due := 3.0
var _last := Vector3.INF
var _called := false
var _pending := false
var _shriek := false

func _init(seed_value: int = 0) -> void:
	if seed_value!=0:
		_rng.seed = seed_value
	_next_wave = _rng.randf_range(34.0,46.0)

func shot(slot: int, noise_factor := 1.0) -> void:
	noise = minf(1.0,noise+(.155 if slot==1 else .085)*shot_noise_scale*noise_factor)

func shriek() -> void:
	# A screamer bypasses the opening grace period once, without reserving
	# the independent extraction alarm or stacking on another surge.
	if not raging and warning<=0 and not _pending:
		_next_wave = 0
		_shriek = true

func signal_alarm() -> void:
	# Leaving and re-entering the extraction zone must not stack waves.
	if not _called:
		_called = true
		_pending = true

func tick(dt: float, battle) -> void:
	_elapsed += dt
	night_factor = smoothstep(NIGHT_AT-30.0,NIGHT_AT,_elapsed)
	night = _elapsed>=NIGHT_AT
	noise = maxf(0,noise-.085*dt)
	var exposure := minf(_elapsed/150.0,1.0)
	pressure = .07+.31*exposure+.22*night_factor+.40*noise

	if _pending:
		_pending = false
		_shriek = false
		# An extraction call replaces any current surge instead of adding
		# an independent spawner with a second population cap.
		raging = false
		warning = CALL_WARNING
		battle.cue.emit("alarm")
		for foe in battle.enemies:
			foe.hear(battle.player.position,80.0)
	elif not raging and warning<=0:
		_next_wave -= dt*(1.0+1.8*noise+.4*exposure+.35*night_factor)
		if _next_wave<=0 and (_elapsed>=18.0 or _shriek):
			_shriek = false
			warning = WARNING_TIME
			battle.cue.emit("alarm")

	if warning>0:
		warning = maxf(0,warning-dt)
		if warning>0:
			return
		raging = true
		waves += 1
		_surge_left = SURGE_TIME
		_reinforcements = _rng.randi_range(4,5)+int(noise>.6)+2*int(night)
		_due = 0
	if raging:
		_surge_left -= dt
		if _surge_left<=0:
			raging = false
			_next_wave = _rng.randf_range(25.0,39.0)
			_due = 4.0
		else:
			pressure = minf(1.0,pressure+.48)
			if _reinforcements<=0:
				return

	_due -= dt*(1.0 if raging else 1.0+1.5*pressure)
	if _due>0:
		return
	var alive := 0
	for foe in battle.enemies:
		alive += int(not foe.dead)
	var cap := NIGHT_CAP if night or _called else DAY_CAP
	if alive>=cap or not _spawn(battle):
		_due = .5
	elif raging:
		_reinforcements -= 1
		_due = _rng.randf_range(.53,.79)
	else:
		_due = _rng.randf_range(7.5,10.0)

func _spawn(battle) -> bool:
	var spot := _location(battle)
	if not spot.is_finite():
		return false
	_last = spot
	var speed := (2.30 if raging else 1.66)+.40*night_factor+.19*noise
	var foe = battle.spawn(spot,speed*_rng.randf_range(.94,1.09),_rng.randi_range(0,63))
	if raging:
		foe.hear(battle.player.position,80.0)
	return true

func _location(battle) -> Vector3:
	var nav: Grid = battle.level.nav
	var eye: Camera3D = battle.player.camera
	var origin: Vector3 = battle.player.position
	origin.y = 0.0
	var best := Vector3.INF
	var best_score := -INF
	# Sample each side of the playable block in strips, then snap to a cell
	# with capsule clearance. Never compromise separation to meet a quota.
	for side: int in [-1,1]:
		for i in SAMPLES_PER_SIDE*2:
			var u := 2.0*(i%SAMPLES_PER_SIDE+_rng.randf())/SAMPLES_PER_SIDE-1.0
			var point := Vector3(EDGE_X*side,0,EDGE_Z*u) if i<SAMPLES_PER_SIDE else Vector3(EDGE_X*u,0,EDGE_Z*side)
			var cell := nav.nearest(point)
			var spot := Vector3(cell.x*Grid.CELL,0,cell.y*Grid.CELL)
			var distance := spot.distance_to(origin)
			# Keep the north extraction gate itself clear, even at long range.
			if distance<MIN_DISTANCE or (spot.z< -16 and absf(spot.x)<8):
				continue
			var occupied := false
			for foe in battle.enemies:
				if foe.position.distance_squared_to(spot)<4.0:
					occupied = true
					break
			if occupied:
				continue
			var score := _rng.randf_range(0,5)-absf(distance-(12.0 if raging else 20.0))
			if spot.distance_to(_last)<6:
				score -= 6.0
			var head := spot+Vector3.UP*1.65
			if eye.is_position_in_frustum(head):
				var ray := PhysicsRayQueryParameters3D.create(eye.global_position,head,1)
				if eye.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
					score -= 20.0
			if score>best_score:
				best_score = score
				best = spot
	return best+Vector3.UP*.06
