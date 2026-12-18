extends RefCounted

## Weapon coordinates are shared with the animation controller. -Z is the bore.
const Geo := preload("res://art/geometry.gd")
const FRAME := Color("344550")
const SLATE := Color("50616a")
const EDGE := Color("809092")
const BLACK := Color("12202a")
const GRIP := Color("1e2b32")
const IRON := Color("364751")
const INSET := Color("0c151f")
const STRIPE := Color("e46028")
const PAINT := Color("db7c42")
const GOLD := Color("dfaa51")
const GLOW := Color("69f2d2")
const DOT := Color("ff3814")
const WHITE := Color("e6ddc1")
const RUBBER := Color("1e2227")
const FABRIC := Color("273b43")
const LEATHER := Color("473932")
var rng := RandomNumberGenerator.new()

func display_rifle(parent: Node3D) -> Node3D:
	var mount := Node3D.new()
	parent.add_child(mount)
	var metal := Geo.new()
	var glow := Geo.new()
	_rifle(metal,glow,metal,metal,glow)
	metal.build(mount,"Rifle")
	glow.build(mount,"Sight",true)
	return mount

func assemble(index: int) -> Dictionary:
	rng.seed = 8807
	var mount := Node3D.new()
	mount.name = "K14" if index==0 else "R30"
	var metal := Geo.new()
	var glow := Geo.new()
	var moving := Geo.new()
	var mag := Geo.new()
	var support := Geo.new()
	var sight := Geo.new()
	var trigger := Geo.new()
	if index==0:
		_pistol(metal,moving,mag,sight)
	else:
		_rifle(metal,glow,moving,mag,sight)
	_right_hand(trigger,index==1)
	_left_hand(support,index==1)
	metal.build(mount,"Frame")
	glow.build(mount,"Indicators",true)
	trigger.build(mount,"RightHand")
	var part := moving.build(mount,"Slide")
	var tracer := sight.build(part,"Sights",true)
	if index==1:
		tracer.reparent(mount,false)
	var magazine := mag.build(mount,"Magazine")
	var hand := support.build(mount,"Support")
	var tip := Vector3(0,.015,-.289) if index==0 else Vector3(0,.002,-.623)
	var fire := _flash(mount,tip)
	var devices := {"suppressor":_suppressor(mount),"brake":_brake(mount)}
	for device: MeshInstance3D in devices.values():
		device.visible = false
		device.position = tip
		if index==0:
			device.scale = Vector3(.82,.82,.81)
	return {"root":mount,"action":part,"magazine":magazine,"left":hand,"flash":fire,
		"devices":devices,"tip":tip}

## Each attachment starts at the standard muzzle and remains fixed to the
## barrel when the slide cycles. Teal bands identify the fluted suppressor.
func _suppressor(parent: Node3D) -> MeshInstance3D:
	var g := Geo.new()
	var axis := Vector3.FORWARD
	var mint := Color("51cfc1")
	g.rod(-axis*.032,axis*.014,.033,IRON,12,.045)
	g.rod(axis*.013,axis*.283,.044,GRIP,12)
	g.rod(axis*.015,axis*.038,.046,SLATE,12)
	g.rod(axis*.042,axis*.061,.045,mint,12)
	g.rod(axis*.069,axis*.078,.045,Color("287d7c"),12)
	for i in 12:
		var basis := Basis(Vector3.BACK,i*TAU/12.0)
		var ridge := basis.y*.042
		g.box(ridge+axis*.158,Vector3(.011,.006,.136),FRAME,basis)
		g.box(ridge+axis*.026,Vector3(.009,.011,.019),BLACK,basis)
	g.rod(axis*.234,axis*.248,.045,mint,12)
	g.rod(axis*.257,axis*.282,.046,SLATE,12)
	g.rod(axis*.282,axis*.30,.044,IRON,12,.032)
	g.rod(axis*.30,axis*.303,.016,INSET,10)
	return g.build(parent,"Suppressor")

## The brake has three open ports between beveled steel ribs.
func _brake(parent: Node3D) -> MeshInstance3D:
	var g := Geo.new()
	var axis := Vector3.FORWARD
	g.rod(-axis*.031,axis*.009,.032,BLACK,10,.037)
	g.rod(axis*.006,axis*.164,.015,INSET,10)
	for side in [-1,1]:
		g.box(Vector3(0,.029*side,-.085),Vector3(.061,.009,.159),FRAME)
		g.box(Vector3(0,.034*side,-.085),Vector3(.021,.006,.156),PAINT)
	for i in 4:
		var shift := axis*(.016+i*.046)
		_case(g,shift,Vector3(.098,.076,.018),.014,STRIPE if i==0 else EDGE)
		_case(g,shift+axis*.014,Vector3(.099,.077,.014),.014,INSET)
		for side in [-1,1]:
			_side_bolt(g,shift+Vector3(.049*side,.009,0),side,.005)
	g.rod(axis*.167,axis*.176,.021,IRON,10)
	g.rod(axis*.176,axis*.178,.012,INSET,10)
	return g.build(parent,"Brake")

## Octagonal cross-section with hard beveled edges.
func _case(g: Geo,p: Vector3,size: Vector3,cut: float,color: Color) -> void:
	var x := size.x*.5
	var y := size.y*.5
	var z := Vector3(0,0,size.z*.5)
	var ring := [Vector3(x,-y+cut,0),Vector3(x,y-cut,0),Vector3(x-cut,y,0),
		Vector3(-x+cut,y,0),Vector3(-x,y-cut,0),Vector3(-x,-y+cut,0),
		Vector3(-x+cut,-y,0),Vector3(x-cut,-y,0)]
	for i in 8:
		var a: Vector3 = p+ring[i]
		var b: Vector3 = p+ring[(i+1)%8]
		g.quad(a-z,b-z,b+z,a+z,color.lightened(.054) if i%2==1 else color)
		g.tri(p+z,a+z,b+z,color)
		g.tri(p-z,b-z,a-z,color)

func _side_bolt(g: Geo, p: Vector3, s: int, radius := .0034) -> void:
	g.rod(p,p+Vector3.RIGHT*s*.0025,radius,INSET,7)
	g.rod(p+Vector3.RIGHT*s*.0025,p+Vector3.RIGHT*s*.003,radius*.63,EDGE,6)
	g.box(p+Vector3.RIGHT*s*.00332,Vector3(.00057,.0009,radius),BLACK,Basis(Vector3.RIGHT,.61))

func _rifle(g: Geo, glow: Geo, slide: Geo, mag: Geo, sight: Geo) -> void:
	# Upper receiver, floating barrel, handguard and short compensator.
	_case(g,Vector3(0,0,-.093),Vector3(.083,.086,.263),.012,FRAME)
	_case(g,Vector3(0,-.044,-.084),Vector3(.074,.063,.228),.008,GRIP)
	_case(g,Vector3(0,.002,-.343),Vector3(.079,.081,.247),.014,BLACK)
	_case(g,Vector3(0,.003,-.313),Vector3(.083,.077,.206),.015,SLATE)
	g.rod(Vector3(0,.002,-.419),Vector3(0,.002,-.577),.019,BLACK,12)
	g.rod(Vector3(0,.002,-.541),Vector3(0,.002,-.632),.026,FRAME,10)
	for i in range(4):
		g.rod(Vector3(0,.002,-.555-i*.018),Vector3(0,.002,-.564-i*.018),.0268,BLACK,10)
	_case(g,Vector3(0,0,-.447),Vector3(.087,.088,.049),.014,IRON)
	_case(g,Vector3(0,0,-.432),Vector3(.089,.09,.012),.015,STRIPE)
	_case(g,Vector3(0,-.009,.064),Vector3(.073,.082,.087),.012,BLACK)
	g.rod(Vector3(0,-.012,.056),Vector3(0,-.012,.311),.03,GRIP,10)
	_case(g,Vector3(0,-.024,.189),Vector3(.071,.083,.17),.018,FRAME)
	_case(g,Vector3(0,-.021,.149),Vector3(.076,.089,.055),.017,GRIP)
	_case(g,Vector3(0,-.021,.114),Vector3(.076,.089,.015),.016,STRIPE)
	for i in range(6):
		_case(g,Vector3(0,-.009,.041+.009*i),Vector3(.074,.083,.0025),.012,SLATE)
	# Rail and housing around an open reflex sight.
	g.box(Vector3(0,.046,-.208),Vector3(.042,.012,.46),BLACK)
	for i in 29:
		g.box(Vector3(0,.056,-.427+i*.016),Vector3(.052,.011,.009),SLATE if i%2 else FRAME)
	_case(g,Vector3(0,.065,-.078),Vector3(.086,.028,.117),.006,BLACK)
	_case(g,Vector3(0,.081,-.078),Vector3(.073,.02,.103),.005,IRON)
	for s in [-1,1]:
		# Rounded protective hood and alignment screws.
		g.box(Vector3(s*.039,.103,-.088),Vector3(.011,.071,.048),BLACK)
		g.beam(Vector3(s*.039,.135,-.088),Vector3(s*.029,.151,-.088),.012,.048,BLACK)
		g.box(Vector3(s*.038,.117,-.061),Vector3(.005,.033,.008),EDGE)
		g.rod(Vector3(s*.037,.092,-.091),Vector3(s*.055,.092,-.091),.014,SLATE,10)
		g.rod(Vector3(s*.054,.092,-.091),Vector3(s*.06,.092,-.091),.012,GRIP,10)
		g.box(Vector3(s*.03,.089,-.049),Vector3(.01,.009,.024),INSET)
		glow.box(Vector3(s*.028,.09,-.036),Vector3(.006,.003,.006),GLOW)
	g.box(Vector3(0,.15,-.088),Vector3(.062,.012,.048),BLACK)
	g.box(Vector3(0,.155,-.087),Vector3(.032,.004,.035),IRON)
	g.box(Vector3(0,.078,-.019),Vector3(.042,.011,.008),RUBBER)
	sight.rod(Vector3(0,.118,-.113),Vector3(0,.118,-.111),.00145,DOT,10)
	# Grip, trigger, ejection port, receiver plates, mechanical details.
	g.rod(Vector3(0,-.049,-.012),Vector3(0,-.192,.027),.034,BLACK,9)
	g.box(Vector3(0,-.085,-.076),Vector3(.026,.014,.084),IRON)
	g.box(Vector3(0,-.074,-.066),Vector3(.009,.026,.011),INSET)
	_case(g,Vector3(0,-.064,-.151),Vector3(.078,.045,.091),.009,FRAME)
	_case(mag,Vector3(0,-.143,-.152),Vector3(.059,.159,.083),.008,GRIP)
	_case(mag,Vector3(0,-.219,-.152),Vector3(.065,.022,.091),.006,SLATE)
	_case(mag,Vector3(0,-.195,-.152),Vector3(.062,.021,.087),.005,STRIPE)
	slide.box(Vector3(0,0,-.036),Vector3(.102,.016,.095),INSET)
	slide.box(Vector3(-.058,.008,0),Vector3(.037,.018,.031),BLACK)
	slide.box(Vector3(-.067,.009,.004),Vector3(.018,.024,.036),SLATE)
	for s in [-1,1]:
		g.box(Vector3(s*.042,.003,-.044),Vector3(.005,.031,.115),BLACK)
		g.box(Vector3(s*.043,.018,-.154),Vector3(.006,.027,.092),STRIPE)
		g.box(Vector3(s*.043,-.012,-.151),Vector3(.006,.023,.085),SLATE)
		g.box(Vector3(s*.042,.016,-.346),Vector3(.008,.015,.131),INSET)
		for i in 5:
			g.box(Vector3(s*.043,-.009,-.379+.028*i),Vector3(.006,.021,.012),BLACK,Basis(Vector3.RIGHT,.43))
			g.box(Vector3(s*.045,.018,-.185+.012*i),Vector3(.002,.014,.006),BLACK,Basis(Vector3.RIGHT,.48))
		for i in 3:
			mag.box(Vector3(s*.03,-.141,-.175+i*.023),Vector3(.005,.088,.009),SLATE)
		for p in [Vector3(.043*s,-.019,.021),Vector3(.043*s,.024,-.012),Vector3(.043*s,-.015,-.183),Vector3(.043*s,.015,-.202),Vector3(.046*s,.004,-.451)]:
			_side_bolt(g,p,s,.0045)
		g.box(Vector3(s*.039,-.041,-.053),Vector3(.009,.028,.026),SLATE)
		g.box(Vector3(s*.041,-.04,-.053),Vector3(.009,.019,.021),STRIPE)
		g.box(Vector3(.037*s,.026,.027),Vector3(.013,.013,.015),BLACK)
		for i in 3:
			g.box(Vector3(s*.041,-.004,-.139+i*.009),Vector3(.011,.004,.004),WHITE)
	# End cap has relief that stays visible in a first-person perspective.
	_case(g,Vector3(0,.008,.037),Vector3(.087,.073,.012),.011,GRIP)
	_case(g,Vector3(0,.005,.043),Vector3(.062,.062,.009),.008,IRON)
	g.box(Vector3(0,.028,.05),Vector3(.032,.008,.004),INSET)
	for i in 4:
		glow.box(Vector3(-.011+i*.0073,.028,.053),Vector3(.004,.003,.002),LEMON_TINT if i==0 else GLOW)

const LEMON_TINT := Color("ffbc53")

func _pistol(g: Geo,slide: Geo,mag: Geo,sight: Geo) -> void:
	_case(g,Vector3(0,-.014,-.092),Vector3(.058,.045,.239),.009,GRIP)
	g.rod(Vector3(0,-.022,.001),Vector3(0,-.169,.049),.034,GRIP,8,.039)
	g.box(Vector3(0,-.043,-.077),Vector3(.019,.05,.011),IRON)
	g.box(Vector3(0,-.068,-.044),Vector3(.018,.012,.072),SLATE)
	g.box(Vector3(0,-.039,-.039),Vector3(.009,.039,.011),INSET,Basis(Vector3.RIGHT,.24))
	g.rod(Vector3(0,.012,-.057),Vector3(0,.013,-.281),.014,BLACK,12)
	g.rod(Vector3(0,.012,-.229),Vector3(0,.013,-.285),.022,FRAME,12)
	g.rod(Vector3(0,.012,-.252),Vector3(0,.013,-.265),.023,STRIPE,12)
	_case(mag,Vector3(0,-.13,.033),Vector3(.044,.093,.048),.005,FRAME)
	_case(mag,Vector3(0,-.179,.048),Vector3(.067,.022,.063),.005,BLACK)
	_case(slide,Vector3(0,.015,-.098),Vector3(.062,.055,.269),.008,SLATE)
	_case(slide,Vector3(0,.018,-.186),Vector3(.063,.052,.073),.01,STRIPE)
	_case(slide,Vector3(0,.016,.034),Vector3(.056,.043,.011),.006,BLACK)
	_case(slide,Vector3(0,.017,.043),Vector3(.034,.031,.008),.005,IRON)
	slide.box(Vector3(0,.016,.047),Vector3(.024,.017,.003),INSET)
	slide.box(Vector3(0,.042,-.067),Vector3(.035,.004,.067),INSET)
	slide.box(Vector3(0,.045,-.071),Vector3(.026,.004,.051),EDGE)
	slide.box(Vector3(0,.047,.014),Vector3(.063,.009,.022),BLACK)
	slide.box(Vector3(0,.050,-.209),Vector3(.009,.021,.009),GRIP)
	sight.box(Vector3(0,.060,-.203),Vector3(.005,.006,.006),DOT)
	for s in [-1,1]:
		slide.box(Vector3(s*.0189,.054,.021),Vector3(.021,.015,.012),BLACK)
		sight.box(Vector3(s*.0139,.056,.028),Vector3(.005,.004,.003),GLOW)
		for i in 7:
			slide.box(Vector3(.031*s,.017,.013-i*.0073),Vector3(.003,.032,.0036),GRIP,Basis(Vector3.RIGHT,.29))
		for i in 3:
			slide.box(Vector3(.031*s,.016,-.208+i*.015),Vector3(.006,.025,.007),BLACK,Basis(Vector3.RIGHT,-.48))
		g.box(Vector3(.029*s,-.013,-.058),Vector3(.01,.011,.054),IRON)
		g.box(Vector3(.031*s,-.012,-.032),Vector3(.01,.014,.019),STRIPE)
		_side_bolt(g,Vector3(.029*s,-.022,-.092),s,.005)
	for i in 4:
		g.box(Vector3(0,-.036,-.181+i*.013),Vector3(.052,.007,.008),FRAME)

func _sleeve(g: Geo, elbow: Vector3, wrist: Vector3, cuff: float) -> void:
	var direction := (wrist-elbow).normalized()
	g.rod(elbow,wrist,.079,FABRIC,9,cuff)
	for i in 6:
		var f := .14+i*.117
		var r := lerpf(.084,cuff+.003,f)
		g.rod(elbow.lerp(wrist,f),elbow.lerp(wrist,f+.066),r,Color("34505b") if i%2==0 else Color("263944"),9,r*.936)
	g.rod(wrist-direction*.051,wrist+direction*.005,cuff+.007,GRIP,10)
	g.rod(wrist-direction*.043,wrist-direction*.021,cuff+.009,STRIPE,10)
	g.rod(wrist-direction*.018,wrist-direction*.014,cuff+.011,PAINT,10)
	g.rod(wrist-direction*.011,wrist+direction*.017,cuff+.005,RUBBER,10)

func _right_hand(g: Geo, rifle: bool) -> void:
	var base := Vector3(.037,-.097,.046) if rifle else Vector3(.037,-.093,.057)
	var wrist := base+Vector3(.044,-.048,.055)
	_sleeve(g,Vector3(.302,-.261,.341),wrist,.055)
	g.ellipsoid(base,Vector3(.063,.068,.069),LEATHER,9,5)
	g.rod(wrist,base,.053,GRIP,9,.061)
	for j in 4:
		var p := base+Vector3(-.014,-.031+j*.02,-.025)
		g.rod(p+Vector3(.023,0,0),p+Vector3(-.046,0,-.038),.014,RUBBER,7)
	g.rod(base+Vector3(.009,.033,0),base+Vector3(-.007,.052,-.104),.014,RUBBER,7)
	g.rod(base+Vector3(-.012,.004,.022),base+Vector3(-.065,.057,-.022),.021,LEATHER,7)
	g.ellipsoid(base+Vector3(.013,.012,.044),Vector3(.045,.045,.024),GRIP,7,3)
	for k in 3:
		g.box(base+Vector3(.01,k*.012,.063),Vector3(.037,.005,.009),FRAME)

func _left_hand(g: Geo, rifle: bool) -> void:
	var center := Vector3(-.049,-.043,-.331) if rifle else Vector3(-.043,-.098,.001)
	var wrist := center+Vector3(-.068,-.043,.069)
	var elbow := Vector3(-.415,-.319,.163) if rifle else Vector3(-.359,-.305,.235)
	_sleeve(g,elbow,wrist,.053)
	g.rod(wrist,center,.046,LEATHER,9,.058)
	g.ellipsoid(center,Vector3(.055,.06,.069),GRIP,8,4)
	g.ellipsoid(center+Vector3(-.032,.009,-.006),Vector3(.031,.046,.053),LEATHER,8,4)
	for i in 4:
		var p := center+Vector3(.023,-.017,(i-1.5)*.025)
		var end := p+Vector3(.073,.015,.003)
		g.rod(p,end,.016,RUBBER,7)
		g.rod(end,end+Vector3(.004,.039,.005),.0145,LEATHER,7,.013)
		g.ellipsoid(p+Vector3(-.055,.016,.003),Vector3(.022,.022,.019),GRIP,6,3)
	g.rod(center+Vector3(-.008,.016,.03),center+Vector3(-.008,.044,-.026),.021,LEATHER,8)
	g.rod(center+Vector3(-.008,.044,-.026),center+Vector3(.003,.055,-.061),.02,GRIP,8,.016)
	var watch := wrist+Vector3(-.041,.032,.028)
	g.box(watch,Vector3(.067,.033,.068),BLACK,Basis(Vector3.RIGHT,.34))
	g.box(watch+Vector3(0,.016,.007),Vector3(.052,.01,.053),EDGE,Basis(Vector3.RIGHT,.34))
	g.box(watch+Vector3(0,.02,.008),Vector3(.046,.009,.047),INSET,Basis(Vector3.RIGHT,.34))
	for i in 3:
		g.box(watch+Vector3(-.012+i*.012,.025,.012),Vector3(.007,.003,.019+i*.005),Color("6ed1c2"),Basis(Vector3.RIGHT,.34))

func _flash(parent: Node3D, position: Vector3) -> Node3D:
	var g := Geo.new()
	for i in range(11):
		var angle := TAU*i/11.0
		var length := rng.randf_range(.061,.145)
		var tip := Vector3(cos(angle)*length,sin(angle)*length,-rng.randf_range(.03,.23))
		g.rod(Vector3.ZERO,tip,.026,Color("ff8c13") if i%2==0 else Color("ffe057"),5,.0003)
	g.rod(Vector3.ZERO,Vector3(0,0,-.27),.055,Color("fff7c2"),8,.001)
	var node := g.build(parent,"MuzzleFlash",true)
	node.position = position
	node.visible = false
	return node
