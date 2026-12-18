extends SubViewportContainer

## A separate, static 3D room for the shelter. Materials and the rifle are
## shared with the street, but the camera, lights and physics world are not.
const Geo := preload("res://art/geometry.gd")
const Arms := preload("res://combat/weapon_art.gd")
const INK := Color("101822")
const BLACK := Color("192731")
const IRON := Color("354751")
const BLUE := Color("325975")
const STEEL := Color("748a96")
const EDGE := Color("a4bdc1")
const LINEN := Color("e0dfcd")
const GOLD := Color("f6a336")
const ORANGE := Color("dc5723")
const RED := Color("b33623")
const WARM := Color("ffc676")
const CYAN := Color("62ffe3")
const ICE := Color("7ccaff")
const TEAL := Color("1d817f")
const WOOD := Color("ae7344")
var _vp: SubViewport
var _props: Node3D
var _id := ""
var _tier := 0
var _g: Geo
var _e: Geo

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	stretch = true
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.gui_disable_input = true
	_vp.scaling_3d_scale = 1.5
	_vp.msaa_3d = Viewport.MSAA_2X
	add_child(_vp)
	var interior := Node3D.new()
	_vp.add_child(interior)
	var camera := Camera3D.new()
	interior.add_child(camera)
	camera.look_at_from_position(Vector3(4.32,5.49,8),Vector3(-.09,.98,0))
	camera.fov = 17.8
	camera.near = 1.0
	camera.far = 25
	camera.current = true
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = INK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("88afd4")
	env.ambient_light_energy = .48
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 5.4
	if RenderingServer.get_current_rendering_method()=="forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = .31
		env.ssao_intensity = 3.5
		env.glow_enabled = true
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity = .67
		env.glow_bloom = .042
	world.environment = env
	interior.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-52,-41,0)
	key.light_color = Color("ffddb5")
	key.light_energy = 1.04
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 16
	key.shadow_bias = .023
	interior.add_child(key)
	_g = Geo.new()
	_e = Geo.new()
	_room()
	_g.build(interior,"Bunker")
	_e.build(interior,"Lamps",true)
	_light(interior,Vector3(-2.54,1.82,.72),ICE,2.72,2.65)
	_light(interior,Vector3(2.32,1.59,-.83),WARM,2.3,2.43)
	_render()

func display(id: String, level: int) -> void:
	if id==_id and level==_tier:
		return
	_id = id
	_tier = clampi(level,0,2)
	if is_node_ready():
		_render()

func _render() -> void:
	if _props:
		_vp.remove_child(_props)
		_props.queue_free()
	_props = Node3D.new()
	_vp.add_child(_props)
	_g = Geo.new()
	_e = Geo.new()
	match _id:
		"store": _store()
		"clinic": _clinic()
		"lab": _lab()
		_: _bench()
	_g.build(_props,"Equipment")
	_e.build(_props,"Indicators",true)
	_g = null
	_e = null
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE

func _light(parent: Node3D, at: Vector3, tint: Color, energy: float, reach: float, shadow := false) -> void:
	var bulb := OmniLight3D.new()
	bulb.position = at
	bulb.light_color = tint
	bulb.light_energy = energy*(.72 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else 1.0)
	bulb.omni_range = reach
	bulb.omni_attenuation = 1.31
	bulb.light_size = .09
	bulb.shadow_enabled = shadow
	bulb.shadow_bias = .05
	parent.add_child(bulb)

func _box(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color,axes := Basis.IDENTITY) -> void:
	_g.box(Vector3(x,y,z),Vector3(w,h,d),tint,axes)

func _led(x: float,y: float,z: float,w: float,h: float,d: float,tint: Color) -> void:
	_e.box(Vector3(x,y,z),Vector3(w,h,d),tint)

func _cable(a: Vector3, b: Vector3, sag: float, width := .019, tint := INK) -> void:
	var last := a
	for i in range(1,13):
		var t := i/12.0
		var point := a.lerp(b,t)-Vector3.UP*(sag*4*t*(1-t))
		_g.rod(last,point,width,tint,6)
		last = point

func _room() -> void:
	# Recessed floor panels, drainage slots and the painted safety perimeter.
	_box(0,-.086,1,11,.10,7,INK)
	for x in range(-4,5):
		for z in range(-1,4):
			_box(x,-.033,z,.989,.066,.987,Color("364958") if (x+z)%3 else Color("30404e"))
			for s in [-1,1]:
				_box(x+.434*s,.001,z+.423,.044,.005,.044,BLACK)
	for i in range(-6,7):
		_box(i*.36,.004,1.08,.357,.008,.089,GOLD)
		_box(i*.36,.004,1.27,.115,.008,.214,GOLD,Basis(Vector3.UP,.62))
	_box(0,.005,1.83,8,.013,.43,INK)
	for i in range(-32,33):
		_box(i*.114,.013,1.83,.056,.02,.414,IRON)
	for s in [-1,1]:
		_box(s*1.83,.004,.18,.078,.008,1.807,GOLD)
		_box(0,.009,1.83+s*.216,8,.014,.026,STEEL)
	# Rear pressure wall with pipe couplings and steel channel sections.
	_box(0,1.8,-1.53,11,4,.23,INK)
	_box(-3.06,1.8,1,.23,4,6,IRON)
	for i in range(-3,5):
		var x := i*.932
		_box(x,1.65,-1.389,.90,3.32,.065,Color("223848"))
		_box(x,.51,-1.33,.828,.832,.047,IRON)
		_box(x,1.983,-1.31,.795,1.818,.092,Color("273e50"))
		_box(x+.466,1.68,-1.275,.099,3.36,.144,BLACK)
		for j in 7:
			_box(x,.246+.066*j,-1.293,.544,.027,.029,BLACK)
	for y in [.118,1.01,2.68]:
		_box(0,y,-1.24,8,.145,.125,BLACK)
		_box(0,y+.052,-1.17,8,.026,.037,IRON)
	for i in 3:
		var y := 2.16+i*.137
		_g.rod(Vector3(-3,y,-1.047),Vector3(4,y,-1.047),.052,STEEL if i!=1 else RED)
		for j in range(-3,4):
			_g.rod(Vector3(j-.05,y,-1.047),Vector3(j+.05,y,-1.047),.074,IRON)
	for s in [-1,1]:
		var x: float = s*2.23
		_g.rod(Vector3(x,0,-.998),Vector3(x,3.4,-.998),.126,IRON,10)
		for y in [.24,.46,1.17,1.79,2.65]:
			_g.rod(Vector3(x,y,-.998),Vector3(x,y+.09,-.998),.146,STEEL,10)
		_box(x,.89,-.883,.37,.415,.188,BLACK)
		_led(x,.977,-.784,.232,.038,.022,GOLD if s>0 else ICE)
		for i in 4:
			_box(x-.06+i*.049,.84,-.782,.022,.11,.019,IRON)
		_cable(Vector3(x,.786,-.92),Vector3(s*1.08,.56,-.59),.485,.027)
	_cable(Vector3(-2.78,2.76,-.688),Vector3(1.63,2.81,-.826),.873)
	_cable(Vector3(-2.76,2.68,-.665),Vector3(1.48,2.78,-.775),.915,.014,RED)
	for x in [-2.77,1.81]:
		_box(x,1.56,-1.104,.194,.922,.168,BLACK)
		_led(x,1.56,-1.007,.092,.792,.061,ICE if x<0 else WARM)
		for j in 3:
			_box(x,1.36+.206*j,-.968,.182,.036,.048,IRON)
	for z in [0,1.86]:
		_box(-2.868,1.37,z,.173,3.15,.241,BLACK)
		_led(-2.765,1.73,z,.055,.88,.101,ICE)
		_g.rod(Vector3(-2.703,0,z+.25),Vector3(-2.703,3,z+.25),.077,IRON)

func _drawers(x: float, tint: Color) -> void:
	_box(x,.465,0,.695,.831,.785,IRON)
	for i in 4:
		var y := .198+i*.181
		_box(x,y,.403,.646,.16,.04,tint)
		_box(x,y+.019,.439,.284,.049,.05,BLACK)
		_box(x,y+.038,.456,.274,.018,.037,EDGE)
		_box(x+.232,y,.429,.086,.05,.02,LINEN)

func _desk_lamp(x: float,z: float,side := 1.0) -> void:
	var foot := Vector3(x,1,z)
	var elbow := foot+Vector3(-.195*side,.58,0)
	var top := foot+Vector3(.263*side,.839,.019)
	var shade := top+Vector3(.122*side,-.183,.045)
	_g.rod(foot,foot+Vector3.UP*.08,.126,IRON,10)
	for s in [-1,1]:
		var offset := Vector3(s*.03,0,0)
		_g.rod(foot+offset,elbow+offset,.019,ORANGE)
		_g.rod(elbow+offset,top+offset,.019,ORANGE)
	for joint in [foot+Vector3.UP*.096,elbow,top]:
		_g.rod(joint-Vector3.BACK*.045,joint+Vector3.BACK*.045,.063,BLACK)
		_g.rod(joint+Vector3.BACK*.045,joint+Vector3.BACK*.055,.028,EDGE)
	_g.rod(top,shade,.062,GOLD,10,.184)
	_e.rod(shade,shade+(shade-top)*.067,.167,WARM,10)
	_light(_props,shade+Vector3(.093*side,-.15,.085),WARM,1.47,2.62,true)

func _bench() -> void:
	# A hand-built timber top, perforated tool board and the player's R30.
	for i in 5:
		_box(0,.948,(i-2)*.223,2.91,.105,.219,WOOD.lightened(.026*i))
	_box(0,.853,.02,2.82,.1,1.018,IRON)
	_box(0,.164,0,2.71,.094,.84,IRON)
	for side in [-1,1]:
		for j in [-1,1]:
			_box(1.336*side,.46,j*.441,.116,.92,.116,IRON)
			_box(1.336*side,.049,j*.441,.157,.098,.151,BLACK)
		_box(1.257*side,1.461,-.515,.091,1.14,.103,IRON)
		_box(1.336*side,.879,.526,.135,.242,.045,STEEL)
	_box(0,1.531,-.506,2.46,.914,.062,Color("895531"))
	for i in 23:
		for j in 8:
			_box((i-11)*.102,1.18+.101*j,-.472,.025,.024,.012,BLACK)
	_box(0,2,-.481,2.67,.096,.181,IRON)
	_led(0,1.941,-.418,1.741,.032,.046,WARM)
	_light(_props,Vector3(.28,1.764,-.144),WARM,.75,1.53)
	_drawers(-.931,RED)
	_desk_lamp(-1.242,.077)
	var rifle := Arms.new().display_rifle(_props)
	rifle.rotation.y = PI*.5
	rifle.scale = Vector3.ONE*1.48
	rifle.position = Vector3(.181,1.608,-.295)
	for x in [-.531,.477]:
		_box(x,1.517,-.354,.05,.055,.23,STEEL)
		_box(x,1.561,-.241,.05,.115,.047,IRON)
	for i in 3:
		var x := .831+i*.13
		_box(x,1.657+i*.033,-.443,.049,.361,.038,STEEL)
		_g.rod(Vector3(x,1.838+i*.033,-.463),Vector3(x,1.838+i*.033,-.405),.054,EDGE,8)
		_box(x,1.501+i*.033,-.432,.069,.166,.056,RED if i%2 else BLACK)
	_box(-.082,1.008,.086,1.438,.015,.798,BLUE)
	for i in 9:
		_box(-.723+i*.158,1.017,.091,.004,.003,.753,STEEL)
	for i in 5:
		_box(-.084,1.017,-.229+i*.158,1.405,.003,.004,STEEL)
	for i in 2:
		_box(-.432+i*.16,1.059,.023,.132,.083,.396,INK,Basis(Vector3.UP,.22))
		_box(-.473+i*.16,1.063,-.146,.135,.087,.042,ORANGE,Basis(Vector3.UP,.22))
	for i in 8:
		var a := Vector3(.083+i*.042,1.025,.159+i%2*.035)
		_g.rod(a,a+Vector3.BACK*.127,.016,GOLD)
		_g.rod(a,a-Vector3.BACK*.056,.014,RED,7,.004)
	_box(-1.042,1.103,.269,.341,.139,.178,RED)
	for i in 5:
		_g.rod(Vector3(-1.18+i*.073,1,.277),Vector3(-1.18+i*.073,1.29,.277),.023,STEEL,6)
	_box(.97,1.085,.013,.505,.164,.37,IRON)
	for i in 2:
		_box(.825+.282*i,1.194,.015,.112,.219,.357,BLUE)
		_box(.825+.282*i,1.295,.014,.13,.055,.379,EDGE)
	_g.rod(Vector3(.97,1.14,.146),Vector3(.97,1.14,.441),.038,STEEL)
	_g.rod(Vector3(.84,1.14,.433),Vector3(1.1,1.14,.433),.024,IRON)
	if _tier>=1:
		_drawers(.929,ORANGE)
		# An upright drill press sits above the vise.
		_g.rod(Vector3(.972,1,-.302),Vector3(.972,1.705,-.302),.074,STEEL)
		_box(.972,1.722,-.146,.385,.275,.548,ORANGE)
		_box(.972,1.869,-.146,.408,.082,.574,BLACK)
		_g.rod(Vector3(.972,1.683,.046),Vector3(.972,1.468,.046),.087,IRON)
		_g.rod(Vector3(.972,1.48,.046),Vector3(.972,1.264,.046),.024,STEEL)
		_led(.972,1.689,.135,.141,.041,.025,CYAN)
	if _tier>=2:
		_screen(-.566,1.342,-.135,.715,false)
		_case(.031,.212,.105,.639,.412,.511,TEAL)
		for i in 3:
			_case(-1.855,i*.302,.08,.666,.301,.59,IRON if i==1 else WOOD)

func _case(x: float, y: float, z: float, w: float, h: float, d: float, tint: Color) -> void:
	_box(x,y+h*.47,z,w,h*.904,d,tint)
	_box(x,y+h*.89,z,w+.018,h*.17,d+.018,tint.lightened(.12))
	_box(x,y+h*.767,z,w+.023,.018,d+.024,BLACK)
	for s in [-1,1]:
		_box(x+s*w*.337,y+h*.5,z,.052,h,d+.032,BLACK)
		_box(x+s*w*.337,y+h*.71,z+d*.5+.026,.075,.079,.033,STEEL)
		_box(x+s*w*.5,y+h*.55,z,.041,.065,d*.48,BLACK)
	_box(x,y+h*.45,z+d*.5,w*.31,h*.256,.014,LINEN)
	_box(x,y+h*.467,z+d*.5+.011,w*.205,.015,.008,BLACK)

func _screen(x: float,y: float,z: float,w: float,pulse: bool) -> void:
	_box(x,y-w*.38,z-.056,w*.147,w*.373,.09,STEEL)
	_box(x,y,z,w,w*.613,.089,INK)
	_box(x,y,z+.05,w*.922,w*.539,.018,Color("0d3840"))
	_led(x-w*.234,y+w*.217,z+.064,w*.367,.019,.016,CYAN)
	_led(x+w*.35,y+w*.217,z+.064,w*.124,.019,.016,GOLD)
	if pulse:
		var trace := [0,.1,.18,.06,.01,.47,-.87,1.02,-.09,.07,.11,.05,.06,.09,.21,.06,.06]
		var last := Vector3(x-.429*w,y,z+.067)
		for i in range(1,trace.size()):
			var next := Vector3(x-.429*w+i*.054*w,y+float(trace[i])*.179*w,z+.067)
			_e.beam(last,next,.018,.013,CYAN)
			last = next
	else:
		for i in 14:
			var h := w*(.184+.086*sin(i*.97)+.083*cos(i*1.76))
			_led(x+(i-6.5)*w*.059,y-.201*w+h*.5,z+.066,w*.042,h,.015,CYAN if i<10 else GOLD)

func _store() -> void:
	# Industrial shelving with a two-bay pallet rack and bolt-down feet.
	var height := 1.64 if _tier==0 else 2.039
	for x in [-1.393,0,1.393]:
		for z in [-.611,.281]:
			_box(x,height*.5,z,.108,height,.099,BLUE)
			_box(x,.06,z,.158,.118,.149,BLACK)
			_box(x,height,z,.142,.062,.133,STEEL)
			for i in 11:
				_box(x,.176+i*.132,z+.051,.047,.048,.019,INK)
		for i in 2:
			var y := .209+i*.73
			_g.beam(Vector3(x,y,-.619),Vector3(x,y+.652,.284),.052,.043,IRON)
	for i in (2 if _tier==0 else 3):
		var y := .129+i*.726
		_box(0,y,-.149,2.85,.082,.923,IRON)
		_box(0,y,.334,2.88,.12,.097,ORANGE)
		for x in [-1.386,0,1.386]:
			_box(x,y,.395,.181,.152,.031,GOLD)
			_box(x,y,.414,.051,.051,.011,BLACK)
		if i>0:
			_led(-.659,y-.081,.105,1.162,.026,.046,WARM)
			_led(.659,y-.081,.105,1.162,.026,.046,WARM)
			_light(_props,Vector3(-.529,y-.162,.308),WARM,.712,1.74)
	for s in [-1,1]:
		_g.beam(Vector3(-1.39*s,.187,-.664),Vector3(1.39*s,1.604,-.664),.066,.046,IRON)
	_case(.68,.171,-.118,1.09,.559,.704,Color("6e8051"))
	_case(-.684,.171,-.168,1.13,.46,.716,BLUE)
	_case(-.912,.896,-.091,.612,.522,.604,WOOD)
	_case(-.329,.896,-.101,.437,.414,.582,WOOD.lightened(.18))
	for i in 3:
		var x := .284+i*.388
		_box(x,1.109,-.067,.314,.423,.519,RED if i==0 else Color("75815c"))
		_box(x,1.148,.196,.252,.166,.015,LINEN)
		_box(x,1.353,-.087,.088,.114,.266,INK)
		_box(x,1.348,-.259,.075,.058,.089,STEEL)
		_box(x,1.352,.095,.115,.067,.096,BLACK)
		_box(x,1.34,-.084,.133,.079,.136,RED if i==0 else Color("75815c"))
	if _tier>=1:
		_case(-.713,1.624,-.153,1.108,.417,.635,TEAL)
		_case(.38,1.624,-.153,.557,.372,.62,WOOD)
		_case(.996,1.624,-.153,.563,.447,.572,WOOD.lightened(.1))
		_case(1.853,0,-.231,.681,.563,.728,IRON)
		_case(1.853,.56,-.231,.681,.427,.714,BLUE)
	if _tier>=2:
		for j in 2:
			_box(-.857,.078,.874+j*.281,1.653,.093,.152,WOOD)
		for j in 7:
			_box(-1.561+j*.232,.151,.931,.193,.061,.811,WOOD.lightened(.032*j))
		_case(-1.33,.189,.923,.571,.575,.644,ORANGE)
		for i in 2:
			_case(-.526,.188+i*.315,.929,.885,.315,.632,IRON if i else BLUE)
		_screen(1.853,1.246,-.199,.713,false)

func _cross(x: float,y: float,z: float,w: float,tint: Color) -> void:
	_led(x,y,z,w,w*.327,.029,tint)
	_led(x,y,z,w*.327,w,.034,tint)

func _clinic() -> void:
	# Cot, adjustable headrest, drape and IV stand.
	_box(-.072,.553,0,2.258,.157,1.029,IRON)
	_box(.229,.728,0,1.75,.211,1.037,LINEN)
	var slope := Basis(Vector3.BACK,-.38)
	_box(-.965,.842,0,.729,.21,1.033,LINEN,slope)
	_box(-.974,.991,.007,.398,.126,.862,Color("a4ced1"),slope)
	_box(.478,.825,0,1.233,.111,1.091,TEAL)
	_box(.478,.67,.549,1.233,.373,.074,TEAL)
	_box(.478,.524,.586,1.233,.037,.016,LINEN)
	for s in [-1,1]:
		_box(.095+s*.036,.881,0,.029,.012,1.079,LINEN)
		for j in [-1,1]:
			var x: float = .913*s
			var z: float = .413*j
			_g.rod(Vector3(x,.109,z),Vector3(x,.612,z),.042,STEEL)
			_g.rod(Vector3(x,.098,z-.055),Vector3(x,.098,z+.055),.099,INK)
			_g.rod(Vector3(x,.098,z+.055),Vector3(x,.098,z+.064),.049,STEEL)
		_g.beam(Vector3(-.924,.212,s*.414),Vector3(.932,.212,s*.414),.063,.064,STEEL)
		_g.rod(Vector3(1.183,.521,s*.433),Vector3(1.183,.97,s*.433),.032,EDGE)
	_g.rod(Vector3(1.183,.97,-.445),Vector3(1.183,.97,.445),.032,EDGE)
	_g.rod(Vector3(-1.572,.018,-.134),Vector3(-1.572,1.74,-.134),.026,EDGE)
	_g.rod(Vector3(-1.797,1.735,-.134),Vector3(-1.369,1.735,-.134),.028,EDGE)
	_g.rod(Vector3(-1.572,0,-.134),Vector3(-1.572,.068,-.134),.194,IRON)
	_box(-1.743,1.521,-.134,.207,.349,.102,LINEN)
	_box(-1.743,1.47,-.134,.19,.181,.109,Color("6fcdcb"))
	_cable(Vector3(-1.743,1.367,-.134),Vector3(-1.092,.826,-.379),.239,.009,EDGE)
	_box(-1.184,1.452,-.985,.876,.861,.099,IRON)
	_box(-1.184,1.452,-.925,.76,.743,.032,Color("16404c"))
	_cross(-1.184,1.452,-.893,.558,CYAN)
	_light(_props,Vector3(-1.19,1.62,-.697),CYAN,1.36,1.26)
	_light(_props,Vector3(.592,1.796,.296),WARM,1.43,2.6,true)
	_case(-.173,.061,.223,.71,.369,.442,RED)
	_cross(-.173,.227,.472,.157,LINEN)
	if _tier>=1:
		_box(.303,.91,-.842,1.291,.095,.317,IRON)
		_screen(.302,1.36,-.746,1.133,true)
		for i in 2:
			var x := 1.469+i*.318
			_g.rod(Vector3(x,.001,-.571),Vector3(x,.983,-.571),.151,TEAL,10)
			_g.rod(Vector3(x,.886,-.571),Vector3(x,1.103,-.571),.155,LINEN,10,.071)
			_g.rod(Vector3(x,1.063,-.571),Vector3(x,1.176,-.571),.046,IRON)
			_g.rod(Vector3(x,1.176,-.571),Vector3(x,1.228,-.571),.076,ORANGE)
			_g.rod(Vector3(x,.441,-.571),Vector3(x,.524,-.571),.155,STEEL,10)
	if _tier>=2:
		var a := Vector3(.688,2.19,-.879)
		var b := Vector3(.571,2.165,.144)
		var c := Vector3(.044,1.893,.372)
		_g.beam(a,b,.146,.151,EDGE)
		_g.beam(b,c,.089,.089,STEEL)
		_g.rod(b-Vector3.UP*.094,b+Vector3.UP*.101,.108,IRON)
		_g.rod(c,c+Vector3.UP*.191,.343,LINEN,10,.14)
		_g.rod(c,c-Vector3.UP*.038,.35,TEAL,10)
		for i in 6:
			var lens := c+Vector3(.221*cos(i*PI/3),-.042,.221*sin(i*PI/3))
			_e.rod(lens,lens-Vector3.UP*.034,.077,ICE)
		_light(_props,c-Vector3.UP*.125,ICE,1.894,1.873)
		_case(1.674,.031,.002,.697,.613,.673,STEEL)
		_cross(1.674,.312,.378,.259,CYAN)
		_case(1.674,.649,.002,.595,.254,.517,RED)

func _tank(x: float, y: float, z: float, h: float, r: float, glow: Color) -> void:
	var a := Vector3(x,y,z)
	var b := a+Vector3.UP*h
	_g.rod(a,b,r,IRON,12)
	_g.rod(a.lerp(b,.135),a.lerp(b,.871),r*1.021,Color("116667"),12)
	for t in [.108,.889]:
		var p := a.lerp(b,t)
		_g.rod(p-Vector3.UP*h*.06,p+Vector3.UP*h*.06,r*1.166,STEEL,12)
		_g.rod(p-Vector3.UP*h*.026,p+Vector3.UP*h*.026,r*1.185,BLACK,12)
	for t in [.181,.812]:
		var p := a.lerp(b,t)
		_e.rod(p,p+Vector3.UP*h*.023,r*1.074,glow,12)
	for side in [-1,1]:
		_box(x+r*side,y+h*.496,z,r*.146,h*.766,r*.297,INK)
		_led(x+r*side,y+h*.496,z+r*.169,r*.085,h*.508,r*.078,glow)
	_g.rod(b,b+Vector3.UP*h*.056,r*.59,BLACK,10)
	if h>1.5:
		# Two backlit helical traces identify the analysis column.
		for i in 32:
			var t := i/32.0
			var p := a.lerp(b,.275+.474*t)+Vector3.BACK*r*1.078
			var q := p+Vector3.UP*h*.474/32
			var turn := t*PI*3.6
			var c := Vector3.RIGHT*cos(turn)*r*.47
			var next := Vector3.RIGHT*cos(turn+PI*3.6/32)*r*.47
			_e.beam(p+c,q+next,.025,.023,CYAN)
			_e.beam(p-c,q-next,.025,.023,ICE)
			if i%3==0:
				_e.beam(p+c,p-c,.013,.013,glow)

func _lab() -> void:
	# Sealed research column, ventilated analyzer and sample tray.
	_tank(-.969,.025,-.18,1.972,.418,CYAN)
	_light(_props,Vector3(-.763,.692,.627),CYAN,1.051,1.83)
	_box(.531,.481,-.147,1.724,.914,.935,STEEL)
	_box(.531,.943,-.147,1.887,.112,1.055,LINEN)
	_box(.531,.451,.326,1.625,.67,.084,BLACK)
	for i in 3:
		var x := -.005+i*.523
		_box(x,.463,.398,.483,.613,.077,IRON)
		for j in 6:
			_box(x,.266+.041*j,.445,.346,.021,.022,BLACK)
		_led(x,.673,.448,.186,.034,.013,CYAN if i==0 else GOLD)
	_screen(.687,1.462,-.333,.973,false)
	_box(.77,1.034,.163,.857,.062,.282,BLACK)
	for i in 10:
		for j in 3:
			_box(.411+i*.078,1.071,.092+j*.067,.066,.022,.048,STEEL if i!=9 else RED)
	_box(-.04,1.044,.067,.542,.091,.347,IRON)
	for i in 4:
		var p := Vector3(-.246+i*.134,1.068,.125)
		_g.rod(p,p+Vector3.UP*.326,.047,EDGE,7)
		_e.rod(p+Vector3.UP*.055,p+Vector3.UP*(.166+.035*i),.049,CYAN if i<2 else GOLD,7)
		_g.rod(p+Vector3.UP*.291,p+Vector3.UP*.341,.057,RED)
	_cable(Vector3(-.948,1.912,-.456),Vector3(.876,.718,-.546),.536,.039)
	_desk_lamp(1.353,.039,-.203 if _tier>=2 else 1.0)
	if _tier>=1:
		_tank(-1.773,.041,-.383,1.364,.214,ICE)
		_tank(-1.898,.041,.176,1.129,.196,ICE)
		_g.rod(Vector3(-1.773,1.39,-.383),Vector3(-1.693,1.719,-.383),.057,STEEL)
		_g.rod(Vector3(-1.693,1.719,-.383),Vector3(-.966,1.72,-.383),.057,STEEL)
		_screen(-.061,1.661,-.451,.642,true)
		_box(-.061,1.164,-.508,.087,.345,.079,IRON)
	if _tier>=2:
		_box(1.769,.654,-.21,.572,1.272,.65,IRON)
		for i in 5:
			var y := .171+i*.219
			_box(1.769,y,.131,.521,.196,.141,INK)
			_led(1.653,y,.206,.131,.034,.017,CYAN if i%2 else GOLD)
			for j in 4:
				_box(1.76+j*.047,y,.21,.024,.134,.023,STEEL)
		_tank(1.781,1.297,-.22,.755,.186,GOLD)
		_case(-.775,.019,.768,.923,.354,.51,BLUE)
		_case(-.776,.376,.762,.918,.319,.505,IRON)
