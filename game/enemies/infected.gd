extends CharacterBody3D

const Rig := preload("res://enemies/rig.gd")
const MutantArt := preload("res://enemies/mutant_art.gd")
const Grid := preload("res://world/street_grid.gd")
const Survivor := preload("res://combat/survivor.gd")
const WINDUP := 0.51
const RECOVER := 0.96
enum State { ROAM, CHASE, WIND, STRIKE, STUN, DEAD, CALL }
const CALL_TIME := 1.45
const SLAM_RADIUS := 2.72
const SLAM_ANGLE := PI*.25
const STRAINS := {
	"runner":{"hp":76,"wind":.35,"power":11,"pace":1.8,"limit":Vector2(3.2,4.35)},
	"armored":{"hp":185,"wind":.71,"power":22,"pace":.72,"limit":Vector2(1.15,1.75)},
	"screamer":{"hp":86,"wind":.51,"power":12,"pace":.90,"limit":Vector2(1.4,2.2)},
	"lurker":{"hp":88,"wind":.34,"power":18,"pace":1.18,"limit":Vector2(2.1,2.55)},
	"titan":{"hp":620,"wind":1.32,"power":38,"pace":.89,"limit":Vector2(1.55,2.05)}
}
signal killed(foe: CharacterBody3D, headshot: bool)
signal sound(cue: String, point: Vector3)
signal shriek

var state := State.ROAM
var strain := "normal"
var max_health := 100
var health := 100
var windup := WINDUP
var recovery := RECOVER
var power := 16
var eye_level := 1.42
var called := false
var ambush_left := 0.0
var art: MutantArt
var hull: CollisionShape3D
var dead := false
var target: Survivor
var nav: Grid
var rig: Rig
var head: Area3D
var body: Area3D
var legs: Area3D
var upper_arms: Array[Area3D] = []
var forearms: Array[Area3D] = []
var age := 0.0
var timer := 0.0
var hit := 0.0
var impulse := Vector3.ZERO
var speed := 1.8
var replan := 0.0
var route := PackedVector2Array()
var cursor := 0
var locomotion := Vector3.ZERO
var roam_to := Vector3.ZERO
var next_voice := 1.0
var stamina := 0.0
var walk := 0.0
var stride := 0.0
var aware_after := 3.0
var repath_delay := 0.25
var direct := false
var travel := 0.0
var last_sample := Vector3.ZERO

func configure(player: Survivor, space: Grid, style: int, pace: float) -> void:
	name = "Infected"
	target = player
	nav = space
	speed = pace
	collision_layer = 4
	collision_mask = 1|2
	floor_snap_length = .22
	hull = CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.height = 1.76
	capsule.radius = .326
	hull.shape = capsule
	hull.position.y = .88
	add_child(hull)
	rig = Rig.new()
	rig.name = "Rig"
	add_child(rig)
	rig.create(style)
	head = _zone(&"head",Vector3(.344,.371,.349),Vector3(0,1.63,.26))
	body = _zone(&"chest",Vector3(.668,.722,.421),Vector3(0,1.122,.066))
	legs = _zone(&"legs",Vector3(.48,.77,.397),Vector3(0,.384,0))
	for i in 2:
		upper_arms.append(_zone(&"arm",Vector3(.173,.35,.169),Vector3.ZERO))
		forearms.append(_zone(&"arm",Vector3(.127,.425,.126),Vector3.ZERO))
	_align_hitboxes()
	rotation.y = atan2(target.position.x-position.x,target.position.z-position.z)
	roam_to = position.move_toward(Vector3.ZERO,3.75)
	aware_after = 2.3+float(style%9)*.23
	next_voice = .24+float(style%7)*.32
	repath_delay = .224+.012*(style%7)
	last_sample = position

## Called once immediately after spawning. The normal rig and attack timings
## remain the default for street expeditions and the three-wave scenario.
func mutate(kind: String) -> void:
	if strain!="normal" or dead or not STRAINS.has(kind):
		return
	strain = kind
	var stats: Dictionary = STRAINS[kind]
	max_health = stats.hp
	health = max_health
	windup = stats.wind
	power = stats.power
	speed = clampf(speed*stats.pace,stats.limit.x,stats.limit.y)
	match strain:
		"runner":
			recovery = .78
		"armored":
			_resize(body,Vector3(.68,.74,.50))
			_resize(head,Vector3(.394,.404,.404))
			for zone in upper_arms:
				_resize(zone,Vector3(.25,.39,.25))
		"screamer":
			_resize(body,Vector3(.69,.75,.54))
		"lurker":
			aware_after = 8.5
			next_voice = 9.0
			eye_level = 1.06
		"titan":
			recovery = 1.55
			eye_level = 2.16
			rig.scale = Vector3.ONE*1.55
			# Keep the physical core inside the pathfinder's .46 m clearance.
			var shape := hull.shape as CapsuleShape3D
			shape.radius = .44
			shape.height = 2.70
			hull.position.y = 1.35
			legs.scale = rig.scale
			legs.position.y *= rig.scale.y
			_resize(body,Vector3(.74,.8,.55))
			_resize(head,Vector3(.37,.40,.38))
			for zone in upper_arms:
				_resize(zone,Vector3(.32,.43,.32))
			for zone in forearms:
				_resize(zone,Vector3(.26,.48,.27))
	art = MutantArt.new(rig,strain)
	if strain=="titan":
		art.slam_cone(self,SLAM_RADIUS,SLAM_ANGLE)
	art.pose(0,0,0,0,0,strain=="lurker")
	_align_hitboxes()

func _resize(zone: Area3D, size: Vector3) -> void:
	var col := zone.get_child(0) as CollisionShape3D
	(col.shape as BoxShape3D).size = size

func _zone(tag: StringName, size: Vector3, center: Vector3) -> Area3D:
	var area := Area3D.new()
	area.name = String(tag)
	area.collision_layer = 8
	area.collision_mask = 0
	area.monitoring = false
	area.set_meta("region",tag)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	area.add_child(col)
	add_child(area)
	area.position = center
	return area

func can_see() -> bool:
	var origin := global_position+Vector3.UP*eye_level
	var q := PhysicsRayQueryParameters3D.create(origin,target.camera.global_position,1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func hear(point: Vector3, radius: float) -> void:
	if state == State.ROAM and position.distance_squared_to(point)<radius*radius:
		state = State.CHASE
		replan = 0

func receive_hit(amount: int, cranial: bool, direction: Vector3, bash: bool) -> bool:
	if dead:
		return false
	if strain=="armored" and not cranial:
		amount = roundi(amount*.55)
	health = maxi(0,health-amount)
	hit = 1.0
	impulse = Vector3(direction.x,0,direction.z).normalized()*(6.3 if bash else 1.4)
	if strain=="titan" or strain=="armored":
		impulse *= .10 if strain=="titan" else .42
	if health==0:
		dead = true
		state = State.DEAD
		timer = 0
		collision_layer = 0
		collision_mask = 0
		for zone in [head,body,legs]+upper_arms+forearms:
			zone.collision_layer = 0
		if art:
			art.stop()
		killed.emit(self,cranial)
		return true
	if strain=="titan":
		# Do not let rapid fire freeze the boss halfway through a telegraph.
		hit = .23
		if state==State.ROAM:
			state = State.CHASE
	elif state==State.CALL or cranial or bash or (stamina<=0 and strain!="armored"):
		state = State.STUN
		timer = .41 if bash else .17
		stamina = .86
	elif state==State.ROAM:
		state = State.CHASE
	replan = 0
	return false

func _recalculate(goal: Vector3) -> void:
	direct = nav.clear_line(position,goal)
	if not direct:
		route = nav.path(position,goal)
		cursor = 0
		# Replanning from the nearest tile must never send a pursuer back
		# to the center it just crossed, including at diagonal midpoints.
		var here := Vector2(position.x,position.z)
		if route.size()>1 and here.distance_squared_to(route[0])<=Grid.CELL*Grid.CELL*.501:
			cursor = 1
		for n in range(mini(route.size()-1,6),cursor,-1):
			var node := Vector3(route[n].x,0,route[n].y)
			if nav.clear_line(position,node):
				cursor = n
				break
	replan = repath_delay
	if position.distance_squared_to(last_sample)<.0009:
		travel += replan
	else:
		travel = 0.0
	last_sample = position

func _direction(goal: Vector3) -> Vector3:
	if replan<=0:
		_recalculate(goal)
	if not direct:
		var here := Vector2(position.x,position.z)
		while cursor<route.size() and route[cursor].distance_squared_to(here)<.0625:
			cursor += 1
		if cursor<route.size():
			var point := route[cursor]
			return Vector3(point.x-position.x,0,point.y-position.z).normalized()
	return Vector3(goal.x-position.x,0,goal.z-position.z).normalized()

func _spacing(peers: Array) -> Vector3:
	var force := Vector3.ZERO
	for other in peers:
		if other==self or other.dead:
			continue
		var gap: Vector3 = position-other.position
		gap.y = 0
		var d := gap.length()
		if d<1.03:
			force += gap/maxf(.01,d)*(1.03-d)*2.04
	return force.limit_length(1.32)

func _can_strike(distance: float, reach: float) -> bool:
	if distance>reach or absf(target.position.y-position.y)>1.12:
		return false
	# Even a waist-high traffic divider blocks a hand strike.
	var q := PhysicsRayQueryParameters3D.create(position+Vector3.UP*.83,target.position+Vector3.UP*.88,1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func simulate(dt: float, peers: Array) -> void:
	if dead:
		timer += dt
		var fall := smoothstep(0,.49,timer)
		rig.animate(dt,0,0,0,1.0-fall,fall)
		if art:
			art.pose(0,0,0,0,fall,false)
		if timer>3.3:
			position.y -= dt*.82
		if timer>4.21:
			queue_free()
		return
	age += dt
	timer -= dt
	stamina -= dt
	replan -= dt
	next_voice -= dt
	hit = maxf(0,hit-dt*4.9)
	var offset := target.position-position
	offset.y = 0.0
	var distance := offset.length()
	var wish := Vector3.ZERO
	var wind := 0.0
	var strike := 0.0
	var charge := 0.0
	var titan := strain=="titan"
	var stalker := strain=="lurker"
	if next_voice<=0:
		next_voice = 3.6+fmod(age*2.57,3.7)
		if distance<25:
			sound.emit("groan",position+Vector3.UP*1.4)
	if state==State.ROAM and (age>aware_after or distance<5.8 or (distance<(6.5 if stalker else 26.0) and can_see())):
		state = State.CHASE
		replan = 0
	if stalker:
		if state!=State.ROAM and ambush_left==0.0:
			ambush_left = 1.65
			eye_level = 1.30
			sound.emit("snarl",position+Vector3.UP)
		if ambush_left>0:
			ambush_left -= dt
			if ambush_left<=0:
				ambush_left = -1.0
	match state:
		State.ROAM, State.CHASE:
			if strain=="screamer" and not called and distance<20.0 and can_see():
				called = true
				state = State.CALL
				timer = CALL_TIME
				sound.emit("snarl",position+Vector3.UP*1.5)
			elif _can_strike(distance,2.23 if titan else 1.45):
				state = State.WIND
				timer = windup
				sound.emit("snarl",position+Vector3.UP*(2.2 if titan else 1.3))
				if titan:
					rotation.y = atan2(offset.x,offset.z)
					locomotion = Vector3.ZERO
			elif not (stalker and state==State.ROAM):
				var goal := roam_to if state==State.ROAM else target.position
				var heading := _direction(goal)
				var separation := _spacing(peers)
				var factor := .41 if state==State.ROAM else 1.0
				var pace := 4.7 if ambush_left>0 else speed
				wish = (heading+separation).limit_length(1.0)*pace*factor
				if travel>1.2:
					replan = 0
					wish = heading*speed
		State.CALL:
			charge = clampf(1.0-timer/CALL_TIME,0,1)
			if timer<=0:
				if can_see():
					for other in peers:
						if other!=self and not other.dead:
							other.hear(position,24.0)
					sound.emit("groan",position+Vector3.UP*1.6)
					shriek.emit()
				state = State.CHASE
				replan = 0
		State.WIND:
			wind = clampf(1.0-timer/windup,0,1)
			if timer<=0:
				state = State.STRIKE
				timer = recovery
				if titan:
					sound.emit("slam",position+Vector3.UP*.35)
				var threshold := cos(SLAM_ANGLE) if titan else .23
				if _can_strike(distance,SLAM_RADIUS if titan else 1.82) and basis.z.dot(offset.normalized())>threshold:
					target.take_damage(power,position)
		State.STRIKE:
			strike = maxf(0.0,1-(recovery-timer)*2.5)
			if timer<=0:
				state = State.CHASE
				replan = 0
		State.STUN:
			if timer<=0:
				state = State.CHASE
				replan = 0
	var facing := wish if wish.length_squared()>.06 else offset
	if state!=State.STRIKE and not (titan and state==State.WIND) and facing.length_squared()>.0001:
		rotation.y = lerp_angle(rotation.y,atan2(facing.x,facing.z),1-exp(-10*dt))
	# Keep knockback out of the steering history. Reusing last frame's full
	# velocity here would add the same impulse once per tick.
	locomotion = locomotion.move_toward(wish,dt*14)
	velocity = locomotion+impulse+Vector3.DOWN*(.3 if is_on_floor() else -velocity.y+dt*21.0)
	impulse *= exp(-14*dt)
	move_and_slide()
	walk = lerpf(walk,minf(wish.length()/1.84,1.25),1-exp(-12*dt))
	stride += Vector2(velocity.x,velocity.z).length()*dt
	if stride>1.03:
		stride -= 1.03
		if distance<10.5:
			sound.emit("shuffle",position+Vector3.UP*.13)
	var cadence := 1.48 if strain=="runner" or ambush_left>0 else 1.0
	rig.animate(dt*cadence,walk,wind,strike,hit,0)
	if art:
		art.pose(walk,wind,strike,charge,0,stalker and state==State.ROAM)
	_align_hitboxes()

func _align_hitboxes() -> void:
	# Follow the animated joints, including stagger, swing and lunge.
	head.transform = rig.transform*rig.chest.transform*rig.skull.transform
	body.transform = rig.transform*rig.chest.transform*Transform3D(Basis.IDENTITY,Vector3(0,.229,0))
	for i in 2:
		var shoulder := rig.transform*rig.chest.transform*rig.arms[i].transform
		upper_arms[i].transform = shoulder.translated_local(Vector3.DOWN*.158)
		forearms[i].transform = (shoulder*rig.elbows[i].transform).translated_local(Vector3.DOWN*.206)
