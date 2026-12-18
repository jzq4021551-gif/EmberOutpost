extends Node3D

## The first case teaches the interaction. The rest draw one site per sector
## so every round has a short route up the middle and optional side streets.
const Geo := preload("res://art/geometry.gd")
const Scenery := preload("res://world/scenery.gd")
const EXIT := Vector3(3.65,0,-17.9)
const RADIUS := 3.4
# X, Z and yaw in degrees. +Z is the latch side, -Z the hinge side.
const SECTORS := [
	[Vector3(-1.94,9.18,12)],
	[Vector3(2.69,4.55,-9), Vector3(5.06,4.59,-12)],
	[Vector3(-9.9,13.64,174), Vector3(-4.01,17.43,87)],
	[Vector3(-8.41,3.1,94), Vector3(-10.28,-1.10,176), Vector3(-12.79,5.11,-87)],
	[Vector3(9.35,3.1,-94), Vector3(11.56,8.58,-7), Vector3(11.23,-2.12,-8)],
	[Vector3(-2.61,-3.92,85), Vector3(-4.68,-6.93,174), Vector3(-5.24,-.73,5)],
	[Vector3(5.36,-7.03,-9), Vector3(7.15,-10.49,87), Vector3(11.61,-14.72,-4)],
	[Vector3(-11.85,-9.89,6), Vector3(-9.55,-11.88,83), Vector3(-2.49,-13.16,3)]
]
const STEEL := Color("718184")
const IRON := Color("39484f")
const RUBBER := Color("121d25")
const GOLD := Color("ea8e21")
const AMBER := Color("ffb21c")
const MINT := Color("31ffca")
const HINGE := Vector3(0,.34,-.268)
var spots: Array[Vector3] = []
var _lids: Array[MeshInstance3D] = []
var _strips: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _sweep: MeshInstance3D
var _beacon: OmniLight3D
var _clock := 0.0

func setup(seed_value: int = 0, sites: Array = []) -> void:
	name = "Field"
	var rng := RandomNumberGenerator.new()
	if seed_value!=0:
		rng.seed = seed_value
	var body := _case_mesh()
	var lid := _lid_mesh()
	var strips := _strip_mesh()
	for sector: Array in (sites if not sites.is_empty() else SECTORS):
		var site: Vector3 = sector[rng.randi_range(0,sector.size()-1)]
		var base := Vector3(site.x,0,site.y)
		spots.append(base+Vector3.UP*.25)
		# Short, walkable props leave the nav grid and every cover collider intact.
		var box := MeshInstance3D.new()
		box.name = "Cache%d" % spots.size()
		box.mesh = body
		box.position = base
		box.rotation.y = deg_to_rad(site.z)
		add_child(box)
		var top := MeshInstance3D.new()
		top.mesh = lid
		top.position = HINGE
		box.add_child(top)
		_lids.append(top)
		var light := MeshInstance3D.new()
		light.mesh = strips
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		box.add_child(light)
		_strips.append(light)
	_gate()
	_landing()
	set_status(false,false)

func open_box(index: int) -> void:
	if index<0 or index>=spots.size() or not _strips[index].visible:
		return
	_strips[index].hide()
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(_lids[index],"rotation:x",deg_to_rad(-97),.32)

func set_status(ready: bool, active: bool) -> void:
	_ring.visible = ready or active
	_sweep.visible = active
	_beacon.light_energy = 3.9 if _ring.visible else 1.2
	set_process(active)

func _process(dt: float) -> void:
	_clock += dt
	_sweep.rotation.y = _clock*1.8
	_beacon.light_energy = 5.3+1.6*sin(_clock*5)

func _case_mesh() -> ArrayMesh:
	var g := Geo.new()
	g.box(Vector3(0,.051,0),Vector3(.96,.1,.556),RUBBER)
	g.box(Vector3(0,.107,0),Vector3(.86,.045,.467),IRON)
	for i in 5:
		g.box(Vector3((i-2)*.164,.136,0),Vector3(.151,.037,.409),RUBBER)
	for s in [-1,1]:
		g.box(Vector3(0,.207,s*.252),Vector3(.925,.259,.056),IRON)
		g.box(Vector3(0,.226,s*.282),Vector3(.774,.198,.022),GOLD)
		g.box(Vector3(0,.215,s*.297),Vector3(.376,.175,.017),RUBBER)
		g.box(Vector3(s*.441,.207,0),Vector3(.066,.26,.507),IRON)
		g.box(Vector3(s*.475,.23,0),Vector3(.023,.15,.403),RUBBER)
		g.box(Vector3(s*.491,.225,0),Vector3(.021,.042,.273),STEEL)
		g.rod(Vector3(s*.16,.341,-.285),Vector3(s*.32,.341,-.285),.03,STEEL)
		for j in [-1,1]:
			g.box(Vector3(s*.444,.176,j*.238),Vector3(.095,.337,.126),RUBBER)
			g.box(Vector3(s*.287,.224,j*.303),Vector3(.083,.175,.035),RUBBER)
			g.box(Vector3(s*.287,.233,j*.322),Vector3(.056,.058,.012),STEEL)
			g.box(Vector3(s*.444,.09,j*.291),Vector3(.035,.035,.026),STEEL)
	return g.bake()

func _lid_mesh() -> ArrayMesh:
	var g := Geo.new()
	g.place(-HINGE)
	g.box(Vector3(0,.39,0),Vector3(.965,.10,.568),RUBBER)
	g.box(Vector3(0,.441,0),Vector3(.945,.078,.557),GOLD)
	g.box(Vector3(0,.48,0),Vector3(.366,.018,.432),RUBBER)
	g.box(Vector3(0,.341,0),Vector3(.801,.032,.391),IRON)
	for i in 6:
		g.box(Vector3((i-2.5)*.126,.322,0),Vector3(.098,.021,.346),RUBBER)
	for s in [-1,1]:
		g.box(Vector3(s*.287,.453,0),Vector3(.118,.102,.597),RUBBER)
		g.box(Vector3(s*.423,.444,0),Vector3(.137,.112,.44),IRON)
		for j in [-1,1]:
			g.box(Vector3(s*.444,.428,j*.242),Vector3(.095,.141,.105),RUBBER)
			g.box(Vector3(s*.286,.51,j*.205),Vector3(.077,.012,.093),STEEL)
	return g.bake()

func _strip_mesh() -> ArrayMesh:
	var g := Geo.new()
	# A continuous seam and paired chevrons read from the side or from above.
	g.box(Vector3(0,.361,0),Vector3(.974,.034,.581),AMBER)
	for s in [-1,1]:
		g.box(Vector3(s*.287,.506,0),Vector3(.077,.014,.295),AMBER)
		for j in [-1,1]:
			g.beam(Vector3(.115*s,.249,.308*j),Vector3(-.006*s,.175,.308*j),.038,.015,AMBER)
			g.beam(Vector3(.123*s,.493,.08*j+.038),Vector3(-.008*s,.493,.08*j-.048),.009,.052,AMBER)
	return g.bake(true)

func _gate() -> void:
	# A separate rescue hatch on the right of the closed quarantine gate.
	var scene := Scenery.new(self,null)
	scene.place(Vector3(3.51,0,-21.53))
	var g := scene.g
	var e := scene.e
	g.box(Vector3(0,1.87,0),Vector3(2.36,3.74,.19),IRON)
	g.box(Vector3(0,1.39,.108),Vector3(1.86,2.76,.075),RUBBER)
	g.box(Vector3(0,3.22,.109),Vector3(2.31,.926,.105),Color("123b40"))
	scene.sign_text("撤 离",Vector3(0,3.214,.177),.735,MINT,true)
	e.box(Vector3(0,3.692,.178),Vector3(2.3,.067,.048),MINT)
	for s in [-1,1]:
		g.box(Vector3(s*.436,1.365,.15),Vector3(.818,2.692,.069),Color("27535b"))
		g.box(Vector3(s*1.055,1.349,.168),Vector3(.271,2.696,.199),RUBBER)
		e.box(Vector3(s*1.055,1.473,.277),Vector3(.116,2.284,.035),MINT)
		for j in 4:
			g.box(Vector3(s*1.055,.39+j*.711,.284),Vector3(.273,.071,.079),STEEL)
		for j in 2:
			var p := Vector3(0,1.3+j*.435,.2)
			e.beam(p+Vector3(s*.488,-.215,0),p,.115,.034,MINT)
		scene.hazard(Vector3(s*.436,.185,.213),.796,.23,MINT)
	_beacon = scene.pool(Vector3(0,2.21,1.13),MINT,1.2,5.86)
	scene.flush("Hatch")

func _landing() -> void:
	# Keep the outer edge of the LEDs on the actual gameplay boundary.
	var edge := Geo.new()
	var live := Geo.new()
	var sweep := Geo.new()
	for i in 48:
		var turn := TAU*i/48
		var a := Vector3(sin(turn),0,cos(turn))
		var b := Vector3(sin(turn+.115),0,cos(turn+.115))
		edge.quad(a*RADIUS,b*RADIUS,b*(RADIUS-.107),a*(RADIUS-.107),Color("30887e"))
		var h := Vector3.UP*.004
		live.quad(a*RADIUS+h,b*RADIUS+h,b*(RADIUS-.107)+h,a*(RADIUS-.107)+h,MINT)
		if i%12<4:
			sweep.quad(a*3.2,b*3.2,b*3.06,a*3.06,Color("afffe0"))
		if i%6==0:
			edge.place(Vector3.ZERO,turn)
			edge.tri(Vector3(.171,0,3.21),Vector3(0,0,2.91),Vector3(-.171,0,3.21),MINT)
			edge.place(Vector3.ZERO)
	for i in 3:
		var p := Vector3(0,0,i*.86-.73)
		for s in [-1,1]:
			live.beam(p+Vector3(.848*s,0,.351),p,.012,.173,MINT)
	edge.build(self,"Perimeter",true).position = EXIT+Vector3.UP*.036
	_ring = live.build(self,"Landing",true)
	_ring.position = EXIT+Vector3.UP*.036
	_sweep = sweep.build(self,"Signal",true)
	_sweep.position = EXIT+Vector3.UP*.047
