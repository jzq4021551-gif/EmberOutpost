extends Node3D

const Grid := preload("res://world/street_grid.gd")
const District := preload("res://world/district.gd")
const Cover := preload("res://world/cover.gd")
const Street := preload("res://world/street.gd")
const Weather := preload("res://art/weather.gd")
const SkyFX := preload("res://art/evening.gdshader")
const GroundFX := preload("res://art/asphalt.gdshader")
const SPAWN := Vector3(0,0.035,13.3)
const ENTRIES := [
	Vector3(0,0.06,-19.6),Vector3(-9,0.06,-19.6),Vector3(11.6,0.06,-19.8),
	Vector3(-16.6,0.06,-6.0),Vector3(16.6,0.06,-5.0),
	Vector3(-16.4,0.06,12.4),Vector3(16.2,0.06,13.8),
	Vector3(-5.5,0.06,20.3),Vector3(7.2,0.06,20.4)
]
## center X, center Z, width, depth, height, visual asset
const COVER := [
	[-4.4,-3.8,2.12,4.56,1.43,"car"],
	[5.2,-10.7,2.40,5.85,2.55,"van"],
	[-11.9,-11.8,3.15,2.15,1.96,"crates"],
	[11.8,-4.0,3.05,2.2,1.68,"crates"],
	[3.9,3.45,4.0,0.87,1.08,"barrier"],
	[-3.5,8.0,3.70,0.86,1.08,"barrier"],
	[-10.5,3.5,2.72,7.8,3.1,"bus"],
	[11.55,4.4,2.9,6.9,2.88,"cargo"],
	[-11.25,15.5,4.7,2.15,1.47,"wreck"],
	[8.2,14.1,3.65,0.88,1.08,"barrier"],
	[-1.3,-14.3,4.35,0.87,1.08,"barrier"],
	[11.8,-16.0,3.25,0.88,1.08,"barrier"],
	[-5.6,17.6,2.0,1.6,1.65,"box"]
]
var nav: Grid
var laboratory := false
var layout: Array = COVER
var cache_sites: Array = []
var sun: DirectionalLight3D
var environment: Environment
var daylight := 1.0
var dusk := 0.0

func set_night(factor: float) -> void:
	# Quantize sky changes to avoid rebuilding the radiance map every frame.
	var next := snappedf(factor,.025)
	if is_equal_approx(dusk,next):
		return
	dusk = next
	sun.light_color = Color("ffc290").lerp(Color("80b5ff"),dusk)
	sun.light_energy = daylight*lerpf(1.0,.42,dusk)
	environment.ambient_light_energy = lerpf(.67,.44,dusk)
	environment.fog_light_color = Color("4a6c7b").lerp(Color("203651"),dusk)
	environment.fog_density = lerpf(.013,.021,dusk)
	environment.sky.sky_material.set_shader_parameter("night",dusk)

func _ready() -> void:
	name = "Southbridge"
	nav = Grid.new(self)
	_setup_environment()
	District.new(self,nav).build()
	Cover.new(self,nav).build(COVER)
	Street.new(self,nav).build(COVER)
	add_child(Weather.new())
	nav.prepare()

func _setup_environment() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(41,48)
	var asphalt := ShaderMaterial.new()
	asphalt.shader = GroundFX
	plane.material = asphalt
	ground.mesh = plane
	add_child(ground)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-33,-160,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 64
	sun.light_color = Color("ffc290")
	sun.light_energy = .97 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.41
	daylight = sun.light_energy
	add_child(sun)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	environment = env
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var sky_shader := ShaderMaterial.new()
	sky_shader.shader = SkyFX
	env.sky.sky_material = sky_shader
	env.sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93b6d1")
	env.ambient_light_energy = .67
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.03
	env.tonemap_white = 5.8
	env.fog_enabled = true
	env.fog_density = .013
	env.fog_light_color = Color("4a6c7b")
	env.fog_light_energy = .73
	env.fog_sun_scatter = .035
	env.fog_sky_affect = .14
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 1.27
		env.ssao_intensity = 2.25
		env.glow_enabled = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity = .53
		env.glow_bloom = .032
	world.environment = env
	add_child(world)
