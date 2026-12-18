extends RefCounted

## Reusable world-space batching helpers. Local +Z is a facade's outward side.
const Geo := preload("res://art/geometry.gd")
const Grid := preload("res://world/street_grid.gd")
const FONT := preload("res://ui/fonts/OutpostSC.ttf")
const DIGITS := preload("res://ui/fonts/BarlowCondensed-Bold.ttf")
const DARK := Color("202931")
const IRON := Color("404d53")
const STEEL := Color("778382")
const RUBBER := Color("191f27")
const GLASS := Color("203d49")
const BONE := Color("d6d3bd")
const INK := Color("162431")
const MUTE := Color("75868d")
const OCHRE := Color("da8539")
const LEMON := Color("ffb746")
const SIGNAL := Color("ff3d1b")
const CYAN := Color("73dbe2")
var root: Node3D
var nav: Grid
var g := Geo.new()
var e := Geo.new()
var rng := RandomNumberGenerator.new()

func _init(parent: Node3D, grid: Grid) -> void:
	root = parent
	nav = grid
	rng.seed = 6114

func place(p: Vector3, yaw := 0.0) -> void:
	g.place(p,yaw)
	e.place(p,yaw)

func flush(label: String, shadows := true) -> void:
	var geometry := g.build(root,label)
	if geometry and not shadows:
		geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.build(root,label+"Lights",true)
	g = Geo.new()
	e = Geo.new()

func sign_text(words: String, pos: Vector3, height: float, tone: Color, bright := false, is_number := false, yaw := 0.0) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.name = "Sign"
	label.font_size = 96
	if is_number:
		label.font = DIGITS
	else:
		var variant := FontVariation.new()
		variant.base_font = FONT
		variant.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 820 }
		label.font = variant
	label.modulate = tone
	label.outline_size = 0
	label.double_sided = false
	label.shaded = not bright
	label.pixel_size = height/96.0
	label.transform = g.frame*Transform3D(Basis(Vector3.UP,yaw),pos)
	label.visibility_range_end = 52.0
	label.visibility_range_end_margin = 3.0
	root.add_child(label)
	return label

func pool(p: Vector3, tint: Color, intensity: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = g.frame*p
	light.light_color = tint
	light.light_energy = intensity
	light.omni_range = reach
	light.omni_attenuation = 1.42
	light.light_size = 0.24
	light.shadow_enabled = false
	root.add_child(light)
	return light

func cable(a: Vector3, b: Vector3, drop: float, radius := .024) -> void:
	var last := a
	for i in range(1,15):
		var t := float(i)/14.0
		var p := a.lerp(b,t)-Vector3.UP*drop*4*t*(1-t)
		g.beam(last,p,radius,radius,RUBBER)
		last = p

func hazard(center: Vector3, width: float, height: float, primary := OCHRE) -> void:
	g.box(center, Vector3(width,height,.048),DARK)
	var n := maxi(1,int(width/height/1.32))
	var stride := width/(n+.76)
	for i in n:
		var a := center + Vector3(-width*.5+.08+i*stride,-height*.49,.025)
		var slant := Vector3(stride*.58,height*.98,0)
		var d := Vector3.RIGHT*stride*.54
		g.quad(a,a+d,a+d+slant,a+slant,primary)

func cross_mark(p: Vector3, size: float, tint: Color) -> void:
	e.box(p,Vector3(size,size*.312,.08),tint)
	e.box(p,Vector3(size*.312,size,.09),tint)
