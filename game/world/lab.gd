extends "res://world/block.gd"

## The lab uses the same footprint grid and field scale as Southbridge.
## All walking obstructions are listed here so navigation and the map agree.
const Geo := preload("res://art/geometry.gd")
const Kit := preload("res://world/scenery.gd")
const LAB_COVER := [
	[-3.75,8.18,3.63,1.18,1.08,"console"],
	[4.45,4.03,4.60,1.26,1.08,"console"],
	[-5.90,3.60,4.80,5.60,7.85,"reactor"],
	[6.36,-2.45,5.58,6.70,4.45,"ward"],
	[-10.05,-10.49,5.23,5.58,4.45,"ward"],
	[11.04,10.86,3.40,3.40,7.85,"reactor"],
	[-3.57,-5.82,2.61,2.60,2.12,"locker"],
	[-2.72,-12.14,3.64,1.21,1.08,"console"],
	[9.0,-12.30,3.41,3.41,7.85,"reactor"],
	[4.90,16.32,5.20,2.50,2.32,"locker"],
	[-8.30,14.78,4.03,2.62,2.75,"locker"],
	[-12.49,-1.03,2.41,4.20,2.91,"locker"],
	[-12.68,6.48,4.12,1.14,1.08,"console"],
	[12.55,-4.33,3.40,1.20,1.08,"console"],
	[12.21,2.78,2.84,2.84,2.29,"locker"],
	[-8.00,-17.37,3.70,1.65,1.08,"console"]
]
# Each vector holds X, Z and the latch direction in degrees.
const LAB_SECTORS := [
	[Vector3(-1.31,9.56,10)],
	[Vector3(1.53,5.42,-10),Vector3(1.19,4.19,-88)],
	[Vector3(-5.49,14.88,84),Vector3(-7.83,12.65,178),Vector3(2.58,14.33,168)],
	[Vector3(-10.49,-.56,88),Vector3(-12.34,5.07,177),Vector3(-9.26,4.17,-94)],
	[Vector3(10.21,2.12,-87),Vector3(8.39,9.50,-89),Vector3(12.18,-2.93,7)],
	[Vector3(-1.48,-4.05,14),Vector3(-1.37,-5.33,90)],
	[Vector3(9.51,-9.72,12),Vector3(6.50,-9.69,-7),Vector3(11.54,-12.41,94)],
	[Vector3(-6.54,-9.93,87),Vector3(-10.95,-14.15,184),Vector3(-3.91,-10.73,-6)]
]
const DARK := Color("111e2a")
const INK := Color("223241")
const PLATE := Color("425764")
const BLUE := Color("345e70")
const STEEL := Color("7d969e")
const CHALK := Color("c3d4d4")
const ORANGE := Color("d85c2b")
const GOLD := Color("e39840")
const ICE := Color("96deff")
const MINT := Color("3fffd4")
const RED := Color("ff391b")
const HALL_HEIGHT := 7.85
var _kit: Kit
var _panes: Geo
var _mains: Geo
var _backup: Geo
var _strip: StandardMaterial3D
var _alert: StandardMaterial3D
var _power: Array[OmniLight3D] = []
var _faults: Array[OmniLight3D] = []
var _clock := 0.0

func _ready() -> void:
	name = "Containment"
	nav = Grid.new(self)
	nav.block(Vector3(0,HALL_HEIGHT+.15,0),Vector3(36,.30,44),false)
	_environment()
	_kit = Kit.new(self,nav)
	_panes = Geo.new()
	_mains = Geo.new()
	_backup = Geo.new()
	_floor()
	_ceiling()
	_perimeter()
	for i in LAB_COVER.size():
		var row: Array = LAB_COVER[i]
		var point := Vector3(row[0],0,row[1])
		var size := Vector3(row[2],row[4],row[3])
		nav.block(point+Vector3.UP*size.y*.5,size)
		_kit.place(point)
		match row[5]:
			"reactor": _reactor(point,size,i)
			"ward": _ward(point,size,i)
			"console": _console(size)
			"locker": _locker(size)
		_kit.flush("Module%d"%i)
	# Tinted safety glass is a separate pass. The structural perimeter,
	# corner posts and mullions trace the actual solid volume.
	var glass := Geo.material(false).duplicate() as StandardMaterial3D
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = .46
	glass.metallic_specular = .053
	_panes.build(self,"SafetyGlass",false,glass).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strip = Geo.material(true).duplicate()
	_alert = Geo.material(true).duplicate()
	_mains.build(self,"Mains",true,_strip)
	_backup.build(self,"Emergency",true,_alert)
	_kit = null
	_panes = null
	_mains = null
	_backup = null
	nav.prepare()
	dusk = -1.0
	set_night(0.0)

func _environment() -> void:
	# Roof panels don't cast shadows. The directional fill is occluded by
	# equipment, while individual ceiling and emergency lights add local color.
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-65,-18,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 51
	sun.shadow_bias = .034
	daylight = .91 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.34
	add_child(sun)
	var world := WorldEnvironment.new()
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = INK
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("96b9d5")
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 5.4
	environment.fog_enabled = true
	environment.fog_light_energy = .61
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		environment.ssao_enabled = true
		environment.ssao_radius = .76
		environment.ssao_intensity = 2.4
		environment.glow_enabled = true
		environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		environment.glow_intensity = .67
		environment.glow_bloom = .031
	world.environment = environment
	add_child(world)

func set_night(factor: float) -> void:
	var next := snappedf(clampf(factor,0,1),.02)
	if is_equal_approx(dusk,next):
		return
	dusk = next
	sun.light_color = Color("bbd6e2").lerp(Color("93aacf"),dusk)
	sun.light_energy = daylight*lerpf(1,.46,dusk)
	environment.ambient_light_energy = lerpf(.66,.51,dusk)
	environment.fog_light_color = Color("43667c").lerp(Color("43384c"),dusk)
	environment.fog_density = lerpf(.012,.018,dusk)
	for light in _power:
		light.light_energy = lerpf(3.8,.17,dusk)
	_strip.emission_energy_multiplier = lerpf(1.9,.16,dusk)
	_strip.albedo_color = Color.WHITE.lerp(Color("27394c"),dusk)
	_alert.emission_energy_multiplier = lerpf(.42,2.57,dusk)
	_alert.albedo_color = Color("98543c").lerp(Color.WHITE,dusk)
	_update_beacons()

func _process(dt: float) -> void:
	_clock += dt
	_update_beacons()

func _update_beacons() -> void:
	# A slow warning pulse, never a full-screen flash.
	for i in _faults.size():
		_faults[i].light_energy = (1.37+4.68*dusk)*(.86+.14*sin(_clock*2.63+i))

func _box(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color,axes := Basis.IDENTITY) -> void:
	_kit.g.box(Vector3(x,y,z),Vector3(w,h,d),tint,axes)

func _led(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color) -> void:
	_kit.e.box(Vector3(x,y,z),Vector3(w,h,d),tint)

func _floor() -> void:
	var panels := Geo.new()
	panels.box(Vector3(0,-.093,0),Vector3(36,.112,44),DARK)
	for x in range(-9,9):
		for z in range(-11,11):
			var tint := Color("536877") if absi(x*2+1)<=3 else Color("425462")
			panels.box(Vector3(x*2+1,-.027,z*2+1),Vector3(1.981,.054,1.981),tint.darkened(_kit.rng.randf_range(0,.13)))
			for s in [-1,1]:
				panels.box(Vector3(x*2+1+s*.864,.003,z*2+1.853),Vector3(.076,.005,.076),INK)
	var floor_mat := Geo.material(false).duplicate() as StandardMaterial3D
	floor_mat.roughness = .335
	floor_mat.metallic = .36
	panels.build(self,"Panels",false,floor_mat).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side in [-1,1]:
		for x in [1.533,14.764]:
			_box(side*x,.007,0,.082,.008,43.52,CHALK if x<2 else GOLD)
			for i in 22:
				var center := Vector3(side*(x+.161),.011,-21+i*2)
				_kit.g.box(center,Vector3(.108,.01,.75),GOLD if x<2 else STEEL)
		for i in 7:
			var p := Vector3(0,.012,-12.95+i*5)
			_kit.g.beam(p,p+Vector3(.473*side,0,.413),.012,.163,CHALK)
		for j in 4:
			var z := -15.21+j*10
			_box(side*8.77,.009,z,12.953,.011,.42,INK)
			for i in 60:
				_box(side*(2.447+i*.214),.017,z,.081,.012,.371,PLATE)
		for j in 11:
			var z := j*4-20.14
			_box(side*16.533,.006,z,2.355,.01,.104,STEEL)
	# Loose notes and stamped caution paint break up long running lanes.
	for i in 81:
		var yaw := Basis(Vector3.UP,_kit.rng.randf_range(-PI,PI))
		var p := Vector3(_kit.rng.randf_range(-16,16),.023,_kit.rng.randf_range(-19.88,20))
		_kit.g.box(p,Vector3(.186,.003,.241),CHALK.darkened(_kit.rng.randf_range(.05,.33)),yaw)
		_kit.g.box(p+Vector3.UP*.002,Vector3(.139,.004,.056),BLUE,yaw)
	# Spills, discarded test cartridges and grime around damaged modules.
	for spot in [Vector2(-2.2,7.2),Vector2(6.88,1.58),Vector2(-4.72,-3.91),
			Vector2(11.02,7.87),Vector2(-9.28,-13.82),Vector2(14.53,-5.06),Vector2(1.2,-13.15)]:
		for j in 20:
			var p := Vector3(spot.x+_kit.rng.randfn(0,.463),.0153+.00017*j,spot.y+_kit.rng.randfn(0,.361))
			var size := _kit.rng.randf_range(.034,.361) if j<11 else .571/(j-8)
			_kit.g.rod(p,p+Vector3.UP*.001,size,Color("582333").darkened(_kit.rng.randf_range(0,.47)),7)
			if j%3==1:
				var start := p+Vector3(.684,.037,.511)
				var end := start+Basis(Vector3.UP,_kit.rng.randf_range(0,TAU)).z*.247
				_kit.g.rod(start,end,.038,STEEL,6)
				_kit.g.rod(start,start.lerp(end,.208),.047,RED,6)
	for i in 21:
		var p := Vector3(_kit.rng.randf_range(-17,17),.012,_kit.rng.randf_range(-20,20))
		var angle := _kit.rng.randf_range(-PI,PI)
		for j in 8:
			var k := _kit.rng.randf_range(-.373,.332)
			var delta := Vector3(k,0,j*.384).rotated(Vector3.UP,angle)
			_kit.g.box(p+delta,Vector3(.084,.009,.138),INK,Basis(Vector3.UP,angle+absf(k)))
	_kit.flush("Wayfinding",false)

func _ceiling() -> void:
	_box(0,HALL_HEIGHT+.125,0,37,.25,45,INK)
	for x in [-12.6,-3.12,3.12,12.6]:
		_box(x,7.42,0,.89,.724,44,DARK)
		_box(x,7.033,0,.92,.13,44,PLATE)
		for i in 21:
			_box(x,7.369,-20+2*i,.94,.86,.127,STEEL)
	for i in 6:
		var z := -18.50+i*7.4
		_box(0,6.73,z,36,.418,.437,PLATE)
		_box(0,6.477,z,36,.11,.59,STEEL)
		for side in [-1,1]:
			_kit.g.beam(Vector3(17.85*side,4.83,z),Vector3(15.21*side,6.66,z),.234,.238,STEEL)
			_box(17.91*side,5.643,z,.163,2.431,.576,PLATE)
		for x in [-10.21,0,10.21]:
			_box(x,6.241,z,3.431,.33,1.353,DARK)
			for d in [-1,0,1]:
				var p := Vector3(x,6.061,z+d*.391)
				_mains.box(p,Vector3(3.209,.086,.234),ICE)
			_backup.box(Vector3(x,6.168,z+.686),Vector3(1.313,.096,.046),RED)
			if x==0 or i%2==0:
				_power.append(_kit.pool(Vector3(x,5.618,z),ICE,3.8,9.75))
		if i%2==1:
			_kit.cable(Vector3(-7.31,6.66,z),Vector3(6.14,6.48,z+.22),1.193,.047)
			_kit.cable(Vector3(-7.45,6.79,z),Vector3(6.31,6.53,z+.43),1.467,.031)
	for s in [-1,1]:
		for i in 3:
			var x: float = s*(1.957+i*.337)
			_kit.g.rod(Vector3(x,6.231,-22),Vector3(x,6.231,22),.148,ORANGE if i==1 else PLATE)
			for j in 10:
				var z := -20.14+j*4.42
				_kit.g.rod(Vector3(x,6.231,z),Vector3(x,6.231,z+.153),.172,STEEL)
	# An overhead maintenance bridge spans the northern service passage.
	_box(0,4.69,-8.833,36,.298,1.517,DARK)
	_box(0,4.836,-8.833,36,.095,1.588,STEEL)
	for face in [-8.113,-9.553]:
		_box(0,4.663,face,36,.121,.181,GOLD)
		for j in range(-11,12):
			_box(j*1.592,5.362,face,.062,1.082,.086,STEEL)
		for h in [5.261,5.911]:
			_box(0,h,face,36,.069,.094,STEEL)
	for x in [-14.5,-7.24,0,7.24,14.5]:
		_box(x,4.507,-8.82,2.236,.157,.498,INK)
		_mains.box(Vector3(x,4.42,-8.82),Vector3(1.817,.061,.29),ICE)
		_backup.box(Vector3(x,4.502,-8.549),Vector3(.411,.057,.061),RED)
		for s in [-1,1]:
			_box(x+s*2.66,6.302,-8.873,.162,3.026,.171,BLUE)
	_kit.cable(Vector3(-4.358,4.631,-8.211),Vector3(-1.945,4.571,-8.103),.531,.028)
	_kit.flush("Utilities",false)

func _perimeter() -> void:
	for side in [-1,1]:
		for i in 5:
			var z := (i-2)*8.8
			_kit.place(Vector3(18.23*side,0,z),-side*PI/2)
			var title: String = (["冷藏库","试验区","样本库","消毒室","配电间"] if side<0 else ["配电间","隔离区","控制室","观察室","冷藏库"])[i]
			_wall(8.8,title,i%2==0)
		_kit.flush("ServiceWing",false)
		var turn := 0.0 if side<0 else PI
		for s in [-1,1]:
			_kit.place(Vector3(s*11.887,0,22.23*side),turn)
			_wall(12.26,"冷却水循环" if s<0 else "设备间",s<0)
		_kit.place(Vector3(0,0,21.86*side),turn)
		_gate(side<0)
		_kit.flush("Bulkhead",false)
	_kit.place(Vector3.ZERO)

func _wall(w: float,title: String,vent: bool) -> void:
	_box(0,3.93,-.21,w+.003,7.9,.487,INK)
	for i in 6:
		var x := (i-2.5)*w/6
		_box(x,2.02,.025,w/6-.029,4.041,.089,PLATE)
		_box(x,5.962,.028,w/6-.025,3.67,.104,BLUE)
		_box(x,1.19,.101,w/6-.012,.213,.081,ORANGE)
		_box(x,1.009,.101,w/6-.012,.066,.083,CHALK)
	for y in [.209,4.194,7.568]:
		_box(0,y,.145,w,.339,.178,DARK)
	for s in [-1,1]:
		_box(s*(w*.5-.184),3.753,.159,.355,7.64,.224,STEEL)
		_box(s*(w*.5-.183),2.267,.254,.363,4.41,.127,INK)
		_led(s*(w*.5-.185),1.874,.322,.111,1.62,.022,ICE)
		_box(s*(w*.5-.183),.631,.322,.217,.201,.033,ORANGE)
	_box(0,2.084,.152,5.283,4.163,.121,DARK)
	_box(0,3.648,.224,5.11,.85,.068,BLUE)
	_kit.sign_text(title,Vector3(0,3.661,.284),.534,CHALK,true)
	if vent:
		_box(0,1.81,.223,4.646,2.519,.087,INK)
		for i in 13:
			_box(0,.718+i*.182,.264,4.433,.071,.126,STEEL,Basis(Vector3.RIGHT,.314))
		for x in [-1.473,0,1.473]:
			_box(x,1.788,.329,.079,2.467,.055,DARK)
	else:
		for s in [-1,1]:
			_box(s*1.161,1.487,.218,2.256,3.269,.061,STEEL)
			_box(s*1.139,1.763,.251,1.754,.791,.062,INK)
			_box(s*1.139,1.763,.285,1.615,.657,.037,BLUE)
			_kit.hazard(Vector3(s*1.138,.409,.277),2.05,.275,GOLD)
		_led(0,3.12,.313,1.698,.098,.076,RED)
		_faults.append(_kit.pool(Vector3(0,2.948,.948),RED,1.3,5.84))
		_kit.e.box(Vector3(2.829,1.363,.168),Vector3(.312,.572,.087),RED)
	for y in [4.83,5.341]:
		_kit.g.rod(Vector3(-w*.5,y,.117),Vector3(w*.5,y,.117),.182,STEEL if y<5 else ORANGE)
		for x in [-2.143,2.143]:
			_kit.g.rod(Vector3(x-.119,y,.117),Vector3(x+.119,y,.117),.215,PLATE)

func _gate(north: bool) -> void:
	_box(0,3.96,-.244,11.59,7.94,.621,PLATE)
	_box(0,2.034,.121,10.87,4.091,.211,DARK)
	for i in 14:
		var x := (i-6.5)*.738
		_box(x,1.976,.223,.714,3.944,.111,INK)
	for x in [-5.32,-2.98,1.84,5.32]:
		_box(x,2.273,.279,.381,4.517,.151,STEEL)
	var tint := MINT if north else GOLD
	_box(0,4.651,.199,11.422,1.183,.391,DARK)
	_kit.sign_text("北门撤离区" if north else "地下实验室",Vector3(.172,4.636,.414),.753,tint,true)
	for i in [-1,1]:
		_led(i*3.712,4.63,.409,1.797,.082,.124,tint)
	_kit.hazard(Vector3(-.546,1.379,.314),4.309,.581,ORANGE)
	_kit.sign_text("气闸关闭",Vector3(-.561,2.799,.363),.413,RED,true)
	_led(-.558,3.679,.357,3.438,.095,.079,RED)
	_faults.append(_kit.pool(Vector3(-.416,3.321,1.223),RED,1.9,5.64))

func _reactor(point: Vector3, size: Vector3, index: int) -> void:
	var w := size.x
	var d := size.z
	var radius := minf(w,d)*.419
	var light := MINT if index!=8 else ICE
	_box(0,.47,0,w,.94,d,PLATE)
	_box(0,6.358,0,w,3.001,d,INK)
	_box(0,4.857,0,w,.497,d,PLATE)
	_box(0,1.012,0,w,.183,d,INK)
	_kit.g.rod(Vector3.UP,Vector3.UP*4.82,radius,Color("115966"),16)
	for i in 16:
		var turn := TAU*i/16
		var axis := Vector3(sin(turn),0,cos(turn))
		var p := axis*radius
		if i%2==0:
			_kit.g.rod(p+Vector3.UP*1.03,p+Vector3.UP*4.693,.082,BLUE)
		for j in 3:
			var a := p+Vector3.UP*_kit.rng.randf_range(1.38,4.18)
			_kit.e.rod(a,a+Vector3.UP*_kit.rng.randf_range(.048,.208),.031,light,5)
	for y in [1.149,4.391]:
		_kit.e.rod(Vector3.UP*y,Vector3.UP*(y+.183),radius*1.019,light,16)
		_kit.g.rod(Vector3.UP*(y-.051),Vector3.UP*y,radius*1.053,INK,16)
	for s in [-1,1]:
		for j in [-1,1]:
			var x: float = s*(w*.5-.219)
			var z: float = j*(d*.5-.22)
			_box(x,2.819,z,.436,5.643,.437,STEEL)
			_box(x,2.847,z,.46,2.813,.451,INK)
			_led(x,2.87,z,.475,2.443,.113,light)
			_led(x,2.87,z,.106,2.443,.468,light)
	for i in 4:
		var width := w if i%2==0 else d
		var face := (d if i%2==0 else w)*.5
		_kit.place(point,i*PI/2)
		_panes.place(point,i*PI/2)
		_window(width-.436,1.011,4.623,face)
		_box(0,.484,face-.026,width-.494,.6,.078,DARK)
		_kit.hazard(Vector3(0,.443,face+.022),width-.712,.273,GOLD)
		_box(0,5.828,face-.043,width-.236,1.10,.095,BLUE)
		_kit.sign_text("%02d"%(index+1),Vector3(-width*.257,5.819,face+.022),.951,CHALK,true,true)
		_kit.sign_text("培养舱",Vector3(width*.108,5.821,face+.025),.416,CHALK,true)
		_led(0,5.196,face,width-.63,.056,.043,light)
		if i%2==0:
			_kit.pool(Vector3(0,2.226,face+.433),light,2.06,4.57)

func _window(w: float, base: float, top: float, z: float) -> void:
	var a := Vector3(-w*.5,base,z)
	var b := Vector3(w*.5,base,z)
	var h := Vector3.UP*(top-base)
	_panes.quad(a,b,b+h,a+h,Color("7ecde237"))
	for i in 2:
		var p := Vector3(w*.243,base+.338*i+.308,z+.009)
		_kit.g.beam(p,p+Vector3(.294,.369,0),.052,.014,STEEL)

func _ward(point: Vector3, size: Vector3, index: int) -> void:
	var w := size.x
	var d := size.z
	_box(0,.521,0,w,1.042,d,PLATE)
	_box(0,1.059,0,w,.142,d,INK)
	_box(0,3.943,0,w,1.014,d,INK)
	_box(0,4.399,0,w,.102,d,STEEL)
	# Inside the quarantine cell are two sealed sample vessels and a console.
	for s in [-1,1]:
		var x: float = .977*s
		var color := ICE if index==3 else MINT
		var p := Vector3(x,1.115,-.412)
		_kit.g.rod(p,p+Vector3.UP*2.366,.66,BLUE,12)
		for y in [.07,1.954]:
			_kit.g.rod(p+Vector3.UP*y,p+Vector3.UP*(y+.37),.738,STEEL,12)
			_kit.e.rod(p+Vector3.UP*(y+.117),p+Vector3.UP*(y+.26),.757,color,12)
		for j in 6:
			var at := p+Vector3(sin(PI*j/3),0,cos(PI*j/3))*.664
			_kit.e.rod(at+Vector3.UP*.465,at+Vector3.UP*1.871,.048,color,6)
		for k in [-1,1]:
			_box(s*(w*.5-.233),2.21,k*(d*.5-.233),.459,4.367,.459,STEEL)
	_box(.325,1.444,1.365,2.83,.761,.76,CHALK)
	_box(.624,2.148,1.347,1.454,.777,.154,INK)
	_box(.624,2.148,1.426,1.318,.625,.023,BLUE)
	for i in 13:
		var h := .225+.173*sin(i*1.31)
		_led(.085+i*.091,1.937+h*.5,1.448,.058,h,.024,MINT)
	for i in 4:
		var width := w if i%2==0 else d
		var face := (d if i%2==0 else w)*.5
		_kit.place(point,i*PI/2)
		_panes.place(point,i*PI/2)
		_window(width-.391,1.115,3.466,face)
		for s in [-1,1]:
			_box(width*.207*s,2.268,face-.057,.125,2.364,.129,INK)
			_led(width*.207*s,1.279,face+.023,.122,.191,.059,RED)
		_box(0,3.931,face,width-.359,.729,.059,Color("723535"))
		_kit.sign_text("隔离观察",Vector3(0,3.947,face+.046),.451,CHALK,true)
		_kit.hazard(Vector3(0,.788,face+.037),width-.427,.265,ORANGE)
		_led(0,3.451,face,.993,.062,.076,RED)
		_led(0,3.311,face-.314,3.792,.064,.097,ICE)
		if i%2==0:
			_faults.append(_kit.pool(Vector3(0,2.97,face+.454),RED,1.41,5.74))

func _console(size: Vector3) -> void:
	var w := size.x
	var d := size.z
	_box(0,.51,0,w,1.02,d,STEEL)
	_box(0,.133,0,w+.019,.251,d+.017,DARK)
	_box(0,1.025,0,w,.11,d,INK)
	for i in 3:
		var x := w*(i-1)*.322
		_box(x,1.081,-.127,w*.272,.009,d*.519,BLUE)
		for j in 7:
			_box(x+(j-3)*.104,1.097,d*.33,.089,.029,.13,STEEL if j<6 else RED)
		for j in 4:
			_led(x,1.09,-.308+j*.116,.381+.27*sin(i+j),.013,.034,ICE)
		for side in [-1,1]:
			_box(x,.586,side*d*.5,w*.284,.511,.044,PLATE)
			_led(x,.721,side*(d*.5+.029),.289,.039,.025,ICE if i!=2 else GOLD)
			for j in 3:
				_box(x,.41+j*.068,side*(d*.5+.031),w*.221,.039,.021,INK)
	for side in [-1,1]:
		_box(side*w*.5,.547,0,.019,.789,d*.743,ORANGE)

func _locker(size: Vector3) -> void:
	var w := size.x
	var d := size.z
	var h := size.y
	_box(0,h*.5,0,w,h,d,PLATE)
	_box(0,h*.092,0,w+.015,h*.184,d+.015,INK)
	_box(0,h*.932,0,w+.042,h*.136,d+.041,STEEL)
	for s in [-1,1]:
		for i in 3:
			var x := (i-1)*w*.322
			_box(x,h*.521,s*d*.5,w*.304,h*.662,.049,BLUE)
			_box(x,h*.701,s*(d*.5+.03),w*.269,h*.227,.033,INK)
			_led(x,h*.755,s*(d*.5+.054),w*.202,.033,.027,RED if i==1 else ICE)
			_box(x,h*.442,s*(d*.5+.046),.071,.271,.067,STEEL)
		for j in 8:
			_box(s*w*.501,h*(.297+j*.061),0,.045,.066,d*.743,DARK)
		_box(s*w*.501,h*.862,0,.047,.109,d*.81,ORANGE)
