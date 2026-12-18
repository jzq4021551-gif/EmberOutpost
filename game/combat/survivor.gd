extends "res://combat/motor.gd"

const WeaponSpec := preload("res://combat/weapon_spec.gd")
const ARMS := [preload("res://combat/k14.tres"),preload("res://combat/r30.tres")]
const MODS := {
	"standard":{"title":"原装","noise":1.0,"damage":1.0,"recoil":1.0},
	"suppressor":{"title":"消声器","noise":.30,"damage":.92,"recoil":1.0},
	"brake":{"title":"制退器","noise":1.20,"damage":1.0,"recoil":.70}
}
const SWAP_TIME := 0.38
const BASH_TIME := 0.61
const REACH := 2.05

signal shot(slot: int)
signal impact(point: Vector3, normal: Vector3, flesh: bool, head: bool, fatal: bool, melee: bool)
signal action_sound(cue: String)
signal wounded(attacker: Vector3)
signal died

var max_health := 100
var health := 100
var equipped := 1
var ammo: Array[int] = []
var stock: Array[int] = []
var weapon_tier: Array[int] = [0,0]
var mods: Array[String] = ["standard","standard"]
var handling_scale := 1.0
var heat := 0.0
var reload_left := 0.0
var swap_left := 0.0
var bash_left := 0.0
var immune := 0.0
var next_fire := 0.0
var hurt := 0.0
var shots := 0
var hits := 0
var last_shot := 2.0
var last_hit := 5.0
var hit_head := false
var hit_kill := false
var damage_from := Vector3.ZERO
var trigger_buffer := 0.0
var wheel := false
var suppress_trigger := false
var nearby: Array = []
var rng := RandomNumberGenerator.new()

var weapon: WeaponSpec:
	get:
		return ARMS[equipped]

var muzzle: Dictionary:
	get:
		return MODS[mods[equipped]]

var noise_factor: float:
	get:
		return muzzle.noise

var alert_radius: float:
	get:
		return weapon.alert_radius*noise_factor

var recoil_scale: float:
	get:
		return handling_scale*muzzle.recoil

var reload_seconds: float:
	get:
		return weapon.reload_seconds*handling_scale

var reload_progress: float:
	get:
		return 1.0-reload_left/reload_seconds

func _ready() -> void:
	super()
	for spec: WeaponSpec in ARMS:
		ammo.append(spec.capacity)
		stock.append(spec.stock)

func set_mods(ids: Array) -> void:
	# Keep the weapon specs shared and immutable. Each sortie owns its choices.
	for i in mods.size():
		mods[i] = ids[i] if i<ids.size() and ids[i] is String and MODS.has(ids[i]) else "standard"

func dispersion() -> float:
	var spread := weapon.base_spread+heat+pace*0.87
	if not is_on_floor():
		spread += 2.2
	return deg_to_rad(spread*lerpf(1.0,0.20,aim)*(0.73 if crouching else 1.0))

func reload_weapon() -> void:
	if reload_left>0 or swap_left>0 or bash_left>0:
		return
	if ammo[equipped]<weapon.capacity and stock[equipped]>0:
		reload_left = reload_seconds
		trigger_buffer = 0
		action_sound.emit("mag_out")

func swap_to(index: int) -> void:
	if equipped==index or swap_left>0 or bash_left>0:
		return
	# Only an uninterrupted reload can transfer ammunition.
	reload_left = 0
	swap_left = SWAP_TIME
	heat = 0
	trigger_buffer = 0
	action_sound.emit("equip")

func simulate(dt: float) -> void:
	if health<=0:
		return
	last_shot += dt
	last_hit += dt
	hurt = maxf(0,hurt-dt*1.8)
	immune -= dt
	next_fire = maxf(-dt,next_fire-dt)
	heat = maxf(0,heat-dt*3.8)
	trigger_buffer -= dt
	if wheel or Input.is_action_just_pressed("swap"):
		swap_to(1-equipped)
	elif Input.is_action_just_pressed("pistol"):
		swap_to(0)
	elif Input.is_action_just_pressed("rifle"):
		swap_to(1)
	wheel = false
	if Input.is_action_just_pressed("reload"):
		reload_weapon()
	if Input.is_action_just_pressed("bash") and swap_left<=0 and bash_left<=0 and next_fire<=0:
		bash_left = BASH_TIME
		reload_left = 0
		trigger_buffer = 0
		action_sound.emit("swing")
	if reload_left>0:
		reload_left = maxf(0,reload_left-dt)
		var seat_time := .38*handling_scale
		if reload_left<=seat_time and reload_left+dt>seat_time:
			action_sound.emit("mag_in")
		if reload_left==0:
			var count := mini(stock[equipped],weapon.capacity-ammo[equipped])
			ammo[equipped] += count
			stock[equipped] -= count
	if swap_left>0:
		swap_left = maxf(0,swap_left-dt)
		if swap_left<=SWAP_TIME/2 and swap_left+dt>SWAP_TIME/2:
			equipped = 1-equipped
	if bash_left>0:
		bash_left = maxf(0,bash_left-dt)
		if bash_left<=BASH_TIME-0.18 and bash_left+dt>BASH_TIME-0.18:
			bash()
	var ready := maxf(reload_left,maxf(swap_left,bash_left))<=0
	drive(dt,ready,weapon.sight_fov)
	if suppress_trigger:
		suppress_trigger = Input.is_action_pressed("fire")
		trigger_buffer = 0
		return
	if not ready:
		return
	if Input.is_action_just_pressed("fire"):
		trigger_buffer = 0.105
	if next_fire<=0 and (trigger_buffer>0 or (weapon.automatic and Input.is_action_pressed("fire"))):
		trigger_buffer = 0
		if ammo[equipped]>0:
			fire_round()
		elif stock[equipped]>0:
			reload_weapon()
		else:
			action_sound.emit("empty")
			next_fire = 0.34

func fire_round() -> void:
	var theta := rng.randf_range(0,TAU)
	var cone := dispersion()*sqrt(rng.randf())
	var direction := camera.global_basis * Vector3(cos(theta)*cone,sin(theta)*cone,-1).normalized()
	var origin := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(origin,origin+direction*110,1|8)
	query.collide_with_areas = true
	var ray := get_world_3d().direct_space_state.intersect_ray(query)
	ammo[equipped] -= 1
	shots += 1
	last_shot = 0.0
	next_fire += weapon.seconds_per_shot
	heat = minf(heat+weapon.bloom,2.5)
	var impulse := deg_to_rad(weapon.recoil_degrees)*recoil_scale*lerpf(1,0.58,aim)
	kick += Vector2(rng.randf_range(-0.48,0.48),1.0)*impulse
	shot.emit(equipped)
	if ray.is_empty():
		return
	var hurtbox := ray.collider as Area3D
	if hurtbox and hurtbox.has_meta("region"):
		var region: StringName = hurtbox.get_meta("region")
		var scale_hit := 1.0
		match region:
			&"head": scale_hit = weapon.head_multiplier
			&"arm": scale_hit = .84
			&"legs": scale_hit = .69
		# Round only once after upgrades, muzzle device and hit region.
		var hit_damage := roundi(weapon.damage*(1.0+.1*weapon_tier[equipped])*muzzle.damage*scale_hit)
		deliver(hurtbox.get_parent(),hit_damage,region==&"head",ray.position,direction,false)
	else:
		impact.emit(ray.position,ray.normal,false,false,false,false)

func bash() -> void:
	var nearest: Node3D
	var best := REACH
	var origin := camera.global_position
	for foe: Node3D in nearby:
		if not is_instance_valid(foe) or foe.dead:
			continue
		var point := foe.global_position+Vector3.UP*1.24
		var delta := point-origin
		if delta.length()>best or -camera.global_basis.z.dot(delta.normalized())<0.55:
			continue
		var q := PhysicsRayQueryParameters3D.create(origin,point,1)
		if not get_world_3d().direct_space_state.intersect_ray(q).is_empty():
			continue
		var low := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*.88,foe.global_position+Vector3.UP*.83,1)
		if not get_world_3d().direct_space_state.intersect_ray(low).is_empty():
			continue
		nearest = foe
		best = delta.length()
	if nearest:
		var contact := nearest.global_position+Vector3.UP*1.24
		deliver(nearest,58,false,contact,(contact-origin).normalized(),true)

func deliver(foe: Node3D, damage: int, head: bool, point: Vector3, direction: Vector3, melee: bool) -> void:
	if foe.dead:
		return
	hit_kill = foe.receive_hit(damage,head,direction,melee)
	hit_head = head
	last_hit = 0.0
	if not melee:
		hits += 1
	impact.emit(point,-direction,true,head,hit_kill,melee)

func take_damage(amount: int, from: Vector3) -> void:
	if immune>0 or health<=0:
		return
	health = maxi(0,health-amount)
	hurt = 1
	immune = 0.44
	damage_from = from
	hurt_roll = rng.randf_range(-0.065,0.065)
	kick.y = 0.035
	wounded.emit(from)
	if health==0:
		died.emit()
