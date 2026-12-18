extends Node3D

const Geo := preload("res://art/geometry.gd")
const Battle := preload("res://core/battle.gd")
const MAX_MARKS := 65
var light: OmniLight3D
var battle: Battle
var spark: ArrayMesh
var blood: ArrayMesh
var scars: Array[MeshInstance3D] = []
var mark: ArrayMesh
var stain: ArrayMesh
var rng := RandomNumberGenerator.new()
var flare_left := 0.0

func setup(game: Battle) -> void:
	name = "Impacts"
	battle = game
	game.player.shot.connect(_flash)
	game.contact.connect(_impact)
	light = OmniLight3D.new()
	light.light_color = Color("ff963c")
	light.omni_range = 4.3
	light.omni_attenuation = 1.29
	light.visible = false
	add_child(light)
	var g := Geo.new()
	g.box(Vector3.ZERO,Vector3(.013,.046,.016),Color("ffb943"))
	spark = g.bake(true)
	g = Geo.new()
	g.ellipsoid(Vector3.ZERO,Vector3(.033,.057,.029),Color("a62922"),5,2)
	blood = g.bake()
	g = Geo.new()
	g.rod(Vector3.ZERO,Vector3.UP*.004,.067,Color("564e44"),8)
	g.rod(Vector3.UP*.003,Vector3.UP*.007,.041,Color("13171d"),7)
	mark = g.bake()
	g = Geo.new()
	for i in 9:
		var p := Vector3(rng.randfn(0,.161),i*.0004,rng.randfn(0,.18))
		g.rod(p,p+Vector3.UP*.003,rng.randf_range(.046,.22),Color("5f2022"),7)
	stain = g.bake()

func _flash(_slot: int) -> void:
	flare_left = .068
	light.position = battle.player.camera.to_global(Vector3(.18,-.14,-.85))
	light.visible = true
	light.light_energy = 2.34

func _process(dt: float) -> void:
	if flare_left>0:
		flare_left -= dt
		light.light_energy = maxf(0,flare_left)*32.0
		light.visible = flare_left>0

func _impact(point: Vector3, normal: Vector3, flesh: bool, head: bool, fatal: bool, _bash: bool) -> void:
	var fx := CPUParticles3D.new()
	fx.position = point
	fx.mesh = blood if flesh else spark
	fx.amount = (17 if fatal or head else 10) if flesh else 9
	fx.lifetime = .36 if flesh else .237
	fx.one_shot = true
	fx.explosiveness = 1.0
	fx.direction = (normal+Vector3.UP*.33).normalized()
	fx.initial_velocity_min = 1.24
	fx.initial_velocity_max = 3.96 if flesh else 6.11
	fx.spread = 72
	fx.angular_velocity_max = 687
	fx.scale_amount_min = .36
	fx.scale_amount_max = 1.12
	fx.gravity = Vector3.DOWN*12.28
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.finished.connect(fx.queue_free)
	add_child(fx)
	if flesh and not fatal:
		return
	var decal: MeshInstance3D
	if scars.size()>=MAX_MARKS:
		decal = scars.pop_front()
	else:
		decal = MeshInstance3D.new()
		decal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(decal)
	decal.mesh = stain if flesh else mark
	if flesh:
		decal.position = Vector3(point.x,.017,point.z)
		decal.rotation = Vector3(0,rng.randf_range(0,TAU),0)
	else:
		decal.position = point+normal*.002
		decal.basis = Geo.along(normal)
	scars.append(decal)
