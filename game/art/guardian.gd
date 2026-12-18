extends Node3D

## A non-interactive composition for the title camera, in the actual play space.
const Geo := preload("res://art/geometry.gd")
const WeaponArt := preload("res://combat/weapon_art.gd")
const Rig := preload("res://enemies/rig.gd")
const COAT := Color("243940")
const ARMOR := Color("34454b")
const SEAM := Color("172830")
const RUBBER := Color("10191f")
const STEEL := Color("67757a")
const OXIDE := Color("a8361b")
const ORANGE := Color("f16626")
const GOLD := Color("f69d43")
const MINT := Color("75d8ce")
const STRAP := Color("52493b")
const WORN := Color("928874")
var actor: Node3D
var helmet: Node3D
var rifle: Node3D
var rag: Node3D
var officers: Array[Rig] = []
var time := 0.0
var motion_scale := .7
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	name = "GuardAtSunset"
	rng.seed = 97
	actor = Node3D.new()
	actor.position = Vector3(.91,0,9.78)
	actor.rotation.y = .527
	add_child(actor)
	helmet = Node3D.new()
	helmet.position = Vector3(0,1.711,-.046)
	actor.add_child(helmet)
	_helmet()
	_coat()
	_pack()
	_arms()
	_scarf()
	rifle = WeaponArt.new().display_rifle(actor)
	rifle.position = Vector3(-.025,1.227,-.381)
	rifle.rotation = Vector3(-.257,.176,.01)
	_rim(Vector3(-.69,1.96,-.47),Color("ff9d51"),1.09,1.47)
	_rim(Vector3(-.571,1.31,.67),Color("71b5ec"),.49,1.28)
	_rim(Vector3(.21,2.16,.621),Color("adccd0"),.29,1.21)
	for i in 4:
		var f := Rig.new()
		add_child(f)
		f.create([3,0,2,1][i])
		f.position = [Vector3(-1.45,0,2.46),Vector3(.43,0,-.64),Vector3(-.51,0,-3.26),Vector3(-2.018,0,-6.36)][i]
		f.rotation.y = .39-i*.127
		officers.append(f)

func _rim(pos: Vector3, tint: Color, strength: float, reach: float) -> void:
	var light := OmniLight3D.new()
	light.position = pos
	light.light_color = tint
	light.light_energy = strength
	light.omni_range = reach
	light.omni_attenuation = 1.61
	actor.add_child(light)

func _process(dt: float) -> void:
	if not visible:
		return
	time += dt*motion_scale
	helmet.rotation = Vector3(-.107+.015*cos(time*1.213),.228+.087*sin(time*.51),-.04)
	actor.position.y = sin(time*1.83)*.005
	actor.rotation.y = .526+.013*sin(time*.979)
	rag.rotation = Vector3(-.112+.107*cos(time*3.9),.163*sin(time*2.73),-.132+.083*sin(time*2.63))
	rifle.position.y = 1.227+.004*cos(time*1.85)
	for i in officers.size():
		officers[i].animate(dt*motion_scale,.13+i*.015,0,0,0,0)
		officers[i].rotation.y = (.28-.09*i)+.147*sin(time*.864+i*1.63)

func _helmet() -> void:
	var g := Geo.new()
	var e := Geo.new()
	g.ellipsoid(Vector3(0,-.038,.014),Vector3(.151,.199,.166),RUBBER,12,6)
	# A dark shell, rolled edge and two angular forehead plates.
	g.taper(Vector3(0,-.019,.025),Vector3(0,.11,.019),Vector2(.199,.206),Vector2(.185,.207),ARMOR,12)
	g.taper(Vector3(0,.11,.019),Vector3(0,.167,.028),Vector2(.185,.207),Vector2(.131,.144),ARMOR,12)
	g.taper(Vector3(0,.167,.028),Vector3(0,.184,.036),Vector2(.131,.144),Vector2(.046,.077),STEEL.darkened(.34),12)
	g.taper(Vector3(0,-.028,.027),Vector3(0,.006,.027),Vector2(.209,.216),Vector2(.204,.218),SEAM,12)
	g.taper(Vector3(0,.043,.019),Vector3(0,.081,.019),Vector2(.202,.215),Vector2(.202,.215),RUBBER,12)
	g.taper(Vector3(0,.056,.019),Vector3(0,.067,.019),Vector2(.204,.218),Vector2(.204,.218),OXIDE,12)
	g.box(Vector3(0,.043,-.188),Vector3(.287,.052,.111),SEAM,Basis(Vector3.RIGHT,.11))
	g.box(Vector3(0,.107,-.174),Vector3(.121,.091,.035),RUBBER,Basis(Vector3.RIGHT,-.41))
	g.box(Vector3(0,.107,-.191),Vector3(.087,.064,.027),STEEL,Basis(Vector3.RIGHT,-.41))
	g.box(Vector3(0,.091,-.206),Vector3(.049,.025,.018),RUBBER)
	# Respirator body and narrow amber visor.
	g.taper(Vector3(0,-.194,-.116),Vector3(0,-.088,-.144),Vector2(.069,.053),Vector2(.119,.102),SEAM,8)
	g.box(Vector3(0,-.044,-.159),Vector3(.275,.087,.067),RUBBER)
	g.box(Vector3(0,-.046,-.193),Vector3(.262,.038,.009),Color("d65b1f"))
	for s: int in [-1,1]:
		var axis := Vector3.RIGHT*s
		var ear := Vector3(s*.168,-.049,.031)
		# Side hinges, radio earcup, flashlight and its bezel.
		g.box(ear+Vector3(0,.001,-.107),Vector3(.038,.045,.126),RUBBER)
		g.box(ear+Vector3(s*.009,.132,.018),Vector3(.047,.027,.136),STEEL)
		g.rod(ear-axis*.026,ear+axis*.049,.082,RUBBER,10)
		g.rod(ear+axis*.043,ear+axis*.067,.072,ARMOR,10)
		g.rod(ear+axis*.068,ear+axis*.073,.056,SEAM,9)
		g.box(ear+axis*.074,Vector3(.006,.018,.071),IRON_TAPE)
		for k in 3:
			g.box(ear+axis*.078+Vector3(0,0,(k-1)*.017),Vector3(.008,.025,.005),RUBBER)
		g.beam(ear+Vector3(s*.051,0,.061),ear+Vector3(s*.027,.105,.094),.021,.016,STEEL)
		g.box(Vector3(s*.121,-.135,-.117),Vector3(.064,.089,.12),RUBBER,Basis(Vector3.UP,-s*.21))
		g.rod(Vector3(s*.102,-.133,-.172),Vector3(s*.136,-.158,-.218),.056,ARMOR,9)
		g.rod(Vector3(s*.136,-.158,-.218),Vector3(s*.14,-.16,-.227),.048,SEAM,9)
		g.rod(Vector3(s*.14,-.16,-.227),Vector3(s*.144,-.162,-.232),.032,OXIDE,9)
		g.box(Vector3(s*.134,-.041,-.143),Vector3(.037,.052,.089),Color("c75b2b"),Basis(Vector3.UP,-s*.223))
		e.box(Vector3(s*.149,-.041,-.152),Vector3(.016,.021,.068),Color("ff9326"),Basis(Vector3.UP,-s*.223))
		g.rod(Vector3(s*.168,.066,-.141),Vector3(s*.168,.066,-.021),.034,SEAM)
		g.rod(Vector3(s*.168,.066,-.153),Vector3(s*.168,.066,-.118),.038,STEEL)
		e.rod(Vector3(s*.168,.066,-.159),Vector3(s*.168,.066,-.154),.024,Color("ffba74"))
		g.box(Vector3(s*.085,.023,.218),Vector3(.066,.038,.023),OXIDE)
		for i in 9:
			g.box(Vector3(s*.183,rng.randf_range(.006,.114),rng.randf_range(-.069,.093)),Vector3(.005,.004,rng.randf_range(.009,.033)),STEEL,Basis(Vector3.RIGHT,rng.randf_range(-.6,.7)))
	g.box(Vector3(0,.009,.226),Vector3(.119,.073,.048),RUBBER)
	g.box(Vector3(0,.009,.25),Vector3(.086,.039,.015),STEEL)
	e.box(Vector3(0,.009,.258),Vector3(.063,.012,.006),ORANGE)
	g.build(helmet,"Shell")
	e.build(helmet,"HelmetLights",true)

const IRON_TAPE := Color("aa965f")

func _coat() -> void:
	var g := Geo.new()
	g.taper(Vector3(0,.64,.068),Vector3(0,.996,.028),Vector2(.257,.193),Vector2(.229,.196),COAT,11)
	g.taper(Vector3(0,.98,.035),Vector3(0,1.377,0),Vector2(.231,.19),Vector2(.336,.243),COAT,11)
	g.taper(Vector3(0,1.377,0),Vector3(0,1.539,-.023),Vector2(.336,.243),Vector2(.153,.148),ARMOR,11)
	g.taper(Vector3(0,.975,.031),Vector3(0,1.094,.015),Vector2(.281,.223),Vector2(.288,.227),RUBBER,10)
	g.taper(Vector3(0,1.102,0),Vector3(0,1.384,0),Vector2(.262,.215),Vector2(.328,.259),SEAM,9)
	for s: int in [-1,1]:
		g.beam(Vector3(s*.197,.962,.18),Vector3(s*.215,1.491,.075),.074,.078,STRAP)
		g.beam(Vector3(s*.131,1.232,-.192),Vector3(s*.216,1.456,.013),.097,.046,STRAP)
		for i in 3:
			g.box(Vector3(s*.242,1.055+i*.087,.026),Vector3(.071,.056,.324),Color("263237"),Basis(Vector3.FORWARD,.096*s))
		g.box(Vector3(s*.267,.938,.031),Vector3(.115,.19,.143),STRAP)
		g.box(Vector3(s*.279,.974,.035),Vector3(.136,.057,.164),SEAM)
	g.build(actor,"Armor")

func _pack() -> void:
	var g := Geo.new()
	var e := Geo.new()
	var fabric := Color("33434a")
	g.box(Vector3(.059,1.183,.231),Vector3(.437,.592,.188),SEAM,Basis(Vector3.RIGHT,-.08))
	g.box(Vector3(.069,1.238,.303),Vector3(.396,.511,.159),fabric,Basis(Vector3.RIGHT,-.122))
	g.rod(Vector3(-.129,1.427,.289),Vector3(.279,1.427,.289),.115,COAT,9)
	g.box(Vector3(.077,1.267,.376),Vector3(.338,.245,.086),RUBBER,Basis(Vector3.RIGHT,-.16))
	g.box(Vector3(.077,1.264,.415),Vector3(.312,.227,.033),ARMOR,Basis(Vector3.RIGHT,-.16))
	g.box(Vector3(.077,1.298,.429),Vector3(.223,.108,.028),SEAM,Basis(Vector3.RIGHT,-.16))
	g.box(Vector3(.077,1.068,.39),Vector3(.34,.184,.113),SEAM)
	for i in 3:
		g.box(Vector3(.074,1.018+i*.049,.45),Vector3(.337,.029,.01),STRAP)
	for s: int in [-1,1]:
		var x := .069+.127*s
		g.box(Vector3(x,1.453,.292),Vector3(.052,.191,.189),SEAM,Basis(Vector3.RIGHT,-.116))
		g.box(Vector3(x,1.39,.373),Vector3(.057,.109,.044),STEEL)
		g.box(Vector3(x,1.384,.395),Vector3(.034,.049,.023),RUBBER)
		g.box(Vector3(x,1.143,.432),Vector3(.066,.23,.029),STRAP)
	# Emergency beacon, handset and long flexible antenna.
	g.box(Vector3(-.163,1.29,.224),Vector3(.093,.244,.128),RUBBER)
	g.box(Vector3(-.187,1.329,.218),Vector3(.066,.168,.106),ARMOR)
	for i in 6:
		g.box(Vector3(-.22,1.286+i*.015,.215),Vector3(.009,.006,.076),RUBBER)
	e.box(Vector3(-.223,1.386,.237),Vector3(.008,.009,.033),MINT)
	g.rod(Vector3(-.173,1.396,.262),Vector3(-.174,1.518,.266),.018,SEAM)
	g.rod(Vector3(-.174,1.518,.266),Vector3(-.164,1.941,.396),.007,RUBBER,6,.004)
	g.rod(Vector3(-.164,1.941,.396),Vector3(-.164,1.973,.397),.006,STEEL)
	g.rod(Vector3(.25,1.177,.269),Vector3(.382,1.673,.345),.041,STRAP)
	g.rod(Vector3(.377,1.642,.341),Vector3(.409,1.754,.357),.046,SEAM,10)
	for i in 6:
		g.rod(Vector3(.403,1.732,.349)+Vector3(.003,.014,0)*i,Vector3(.403,1.732,.349)+Vector3(.003,.014,0)*i+Vector3(.002,.009,0),.036,OXIDE,9)
	for i in 3:
		e.box(Vector3(.018+.054*i,1.308,.453),Vector3(.039,.064,.009),ORANGE if i==0 else GOLD,Basis(Vector3.FORWARD,-.332))
	g.build(actor,"Pack")
	e.build(actor,"Beacon",true)

func _arms() -> void:
	var g := Geo.new()
	for s: int in [-1,1]:
		var shoulder := Vector3(s*.284,1.357,-.016)
		var elbow := Vector3(-.338,1.019,-.213) if s==-1 else Vector3(.329,1.017,.01)
		var grip := Vector3(-.109,1.093,-.676) if s==-1 else Vector3(.013,1.113,-.365)
		var dir := (elbow-shoulder).normalized()
		g.rod(shoulder,elbow,.147,COAT,10,.094)
		g.ellipsoid(shoulder,Vector3(.147,.141,.159),COAT,9,5)
		g.rod(shoulder+dir*.056,shoulder+dir*.228,.154,SEAM,9,.137)
		g.rod(shoulder+dir*.071,shoulder+dir*.206,.157,ARMOR,9,.142)
		g.rod(shoulder+dir*.24,shoulder+dir*.279,.123,OXIDE,9,.121)
		g.rod(shoulder+dir*.276,shoulder+dir*.286,.12,ORANGE,9)
		for i in 3:
			g.rod(shoulder+dir*(.295+i*.022),shoulder+dir*(.307+i*.022),.111-i*.003,ARMOR,10)
		g.ellipsoid(elbow,Vector3(.113,.116,.108),SEAM)
		g.rod(elbow,grip,.103,FABRIC,9,.069)
		g.rod(elbow.lerp(grip,.53),elbow.lerp(grip,.842),.102,SEAM,8,.078)
		g.rod(elbow.lerp(grip,.782),elbow.lerp(grip,.834),.084,ORANGE)
		g.ellipsoid(grip,Vector3(.08,.093,.068),RUBBER)
		for i in 4:
			g.ellipsoid(grip+Vector3(.048 if s==-1 else -.034,.068,(i-1.5)*.027),Vector3(.044,.023,.019),STRAP,6,3)
	# Stenciled shoulder insignia is built in the arm's local plane.
	g.frame = Transform3D(Basis.from_euler(Vector3(-.252,-1.39,0)),Vector3(-.469,1.257,-.092))
	g.box(Vector3.ZERO,Vector3(.134,.11,.014),SEAM)
	for i in 3:
		g.box(Vector3(-.032+i*.032,.01,.009),Vector3(.016,.051,.006),ORANGE,Basis(Vector3.BACK,-.423))
	g.box(Vector3(0,-.032,.01),Vector3(.092,.008,.003),WORN)
	g.build(actor,"Sleeves")

const FABRIC := Color("32454e")

func _scarf() -> void:
	var g := Geo.new()
	for j in 4:
		var base := Vector3(.008*j,1.439+j*.035,-.044)
		var half := Vector2(.247-j*.013,.228-j*.01)
		g.taper(base,base+Vector3(.009,.066,.007),half,half-Vector2(.012,.012),[OXIDE,Color("bf401d"),Color("842a1c"),Color("d04a21")][j],11)
	g.ellipsoid(Vector3(.029,1.509,.18),Vector3(.132,.079,.071),OXIDE)
	g.build(actor,"Wrap")
	rag = Node3D.new()
	rag.position = Vector3(.066,1.519,.194)
	actor.add_child(rag)
	g = Geo.new()
	var a := Vector3(-.088,.04,0)
	var b := Vector3(.056,.013,0)
	for i in 7:
		var direction := Vector3(.059,-.043-i*.002,.052)
		var c := a+direction+Vector3(.007,.023*sin(i*1.4),-.007)
		var d := b+direction+Vector3(-.006,.021*cos(i*1.4),.009)
		var color := OXIDE if i%2==0 else Color("bb3b1c")
		g.quad(a,b,d,c,color)
		g.quad(b,a,c,d,color)
		a = c
		b = d
	g.build(rag,"Scarf")

