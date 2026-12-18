extends Node3D

const Geo := preload("res://art/geometry.gd")
const Smoke := preload("res://art/flare_smoke.gdshader")
const Street := preload("res://world/street.gd")

func _ready() -> void:
	name = "EmberDrift"
	var g := Geo.new()
	g.box(Vector3.ZERO,Vector3(.011,.027,.009),Color("ffa85b"))
	var fire := g.bake(true)
	var ash := Geo.new()
	ash.box(Vector3.ZERO,Vector3(.018,.012,.021),Color("cfc3ac"))
	var dust := ash.bake()
	var sparks := _make(Vector3(0,5.5,0),fire,465,9.2)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(17,4.55,21)
	sparks.direction = Vector3(.61,-.2,.15)
	sparks.gravity = Vector3(.077,-.076,.013)
	sparks.initial_velocity_min = .19
	sparks.initial_velocity_max = .66
	var motes := _make(Vector3(0,5.4,0),dust,710,9.1)
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(17,4,21)
	motes.direction = Vector3(1,-.12,.201)
	motes.gravity = Vector3(.057,-.097,-.008)
	for pos in Street.FLARES:
		var p: Vector3 = pos+Vector3(.291,.065,.124)
		var fx := _make(p,fire,19,1.015)
		fx.gravity = Vector3(.37,-1,.03)
		fx.direction = Vector3(.119,1.04,.01)
		fx.spread = 18
		fx.initial_velocity_min = .97
		fx.initial_velocity_max = 2.176
		var smoke := MeshInstance3D.new()
		var plane := QuadMesh.new()
		plane.size = Vector2(2.13,2.35)
		var mat := ShaderMaterial.new()
		mat.shader = Smoke
		mat.set_shader_parameter("offset",p.z)
		plane.material = mat
		smoke.mesh = plane
		smoke.position = p+Vector3.UP*1.135
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(smoke)

func _make(p: Vector3, source: Mesh, count: int, duration: float) -> CPUParticles3D:
	var node := CPUParticles3D.new()
	node.amount = count
	node.mesh = source
	node.position = p
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.lifetime = duration
	node.preprocess = duration*.57
	node.initial_velocity_min = .22
	node.initial_velocity_max = .75
	node.spread = 30.0
	node.scale_amount_min = .29
	node.scale_amount_max = 1.47
	node.angle_max = 180
	node.angular_velocity_min = -95
	node.angular_velocity_max = 145
	var curve := Curve.new()
	curve.add_point(Vector2.ZERO)
	curve.add_point(Vector2(.176,1))
	curve.add_point(Vector2(.616,.956))
	curve.add_point(Vector2(1,0))
	node.scale_amount_curve = curve
	add_child(node)
	return node
