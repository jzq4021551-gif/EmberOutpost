extends Node3D

## Local forward is +Z. Art is split only at moving joints.
const Geo := preload("res://art/geometry.gd")
const BOOT := Color("21232b")
const COAL := Color("222327")
const WOUND := Color("702229")
const FLARE := Color("ff481b")
const CLOTH := [Color("ca542c"),Color("326277"),Color("b4a071"),Color("8e3a38")]
const SKINS := [Color("9fa595"),Color("85978a"),Color("acac88"),Color("93a49f")]
var chest: Node3D
var skull: Node3D
var thighs: Array[Node3D] = []
var shins: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var phase := 0.0
var skin: Color
var cloth: Color
var pants: Color
var variant: int
var lean: float

func _joint(parent: Node3D, p: Vector3, title: String) -> Node3D:
	var n := Node3D.new()
	n.name = title
	parent.add_child(n)
	n.position = p
	return n

func create(style: int) -> void:
	variant = style%4
	phase = style*2.296
	lean = 0.115 if style%2==0 else -0.08
	cloth = CLOTH[variant]
	skin = SKINS[variant]
	pants = Color("343e49") if variant!=1 else Color("554238")
	chest = _joint(self,Vector3.UP*0.88,"Spine")
	skull = _joint(chest,Vector3(0,0.764,0.112),"Skull")
	_torso()
	_face()
	for s in [-1,1]:
		_arm(s)
		_leg(s)
	animate(0,0,0,0,0,0)

func _torso() -> void:
	var g := Geo.new()
	g.taper(Vector3(0,-0.06,0),Vector3(0,0.13,0),Vector2(.216,.153),Vector2(.18,.16),pants)
	g.taper(Vector3(0,.09,0),Vector3(0,.50,0),Vector2(.208,.16),Vector2(.304,.18),cloth)
	g.taper(Vector3(0,.50,0),Vector3(0,.60,.013),Vector2(.307,.182),Vector2(.169,.133),cloth.darkened(.09))
	g.taper(Vector3(0,.566,.025),Vector3(0,.69,.10),Vector2(.112,.096),Vector2(.094,.092),skin.darkened(.32))
	g.taper(Vector3(0,.029,0),Vector3(0,.09,0),Vector2(.222,.167),Vector2(.224,.175),BOOT)
	g.box(Vector3(-.012,.058,.166),Vector3(.09,.051,.017),Color("999890"))
	# Ragged uniform hem, safety tape and a torn front panel.
	g.taper(Vector3(0,.28,0),Vector3(0,.32,0),Vector2(.26,.174),Vector2(.27,.18),Color("c4b46f"))
	g.taper(Vector3(0,.52,.012),Vector3(0,.616,.012),Vector2(.161,.144),Vector2(.142,.13),cloth.darkened(.42))
	g.box(Vector3(.105,.418,.172),Vector3(.124,.095,.021),cloth.darkened(.23))
	g.box(Vector3(.105,.451,.186),Vector3(.116,.02,.014),Color("d4cbb5"))
	g.beam(Vector3(-.156,.535,.139),Vector3(.074,.107,.159),.059,.039,COAL)
	for i in 6:
		var x := -.165+i*.057
		g.tri(Vector3(x,.162,.159),Vector3(x+.023,.002-(i%3)*.028,.19),Vector3(x+.061,.162,.159),cloth.darkened(.1+.07*(i%3)))
	for i in 5:
		g.box(Vector3(-.078+i*.014,.48-i*.036,.174),Vector3(.09-i*.009,.067,.028),WOUND,Basis(Vector3.BACK,0.34-i*.21))
	g.build(chest,"Jacket")

func _face() -> void:
	var g := Geo.new()
	var lights := Geo.new()
	var pale := skin.lightened(.11)
	g.taper(Vector3(0,-.125,0),Vector3(0,.007,0),Vector2(.098,.098),Vector2(.146,.139),skin)
	g.taper(Vector3(0,.007,0),Vector3(0,.12,-.011),Vector2(.146,.141),Vector2(.127,.134),pale)
	g.taper(Vector3(0,.12,-.011),Vector3(0,.161,-.022),Vector2(.129,.135),Vector2(.075,.099),skin)
	g.box(Vector3(0,-.042,.13),Vector3(.041,.055,.047),skin.darkened(.23),Basis(Vector3.RIGHT,-.26))
	g.box(Vector3(0,-.105,.095),Vector3(.159,.107,.083),Color("35191e"))
	g.box(Vector3(0,-.166,.123),Vector3(.139,.043,.055),skin.darkened(.29),Basis(Vector3.BACK,.156))
	for j in 5:
		g.box(Vector3((j-2)*.024,-.065,.143),Vector3(.018,.024-(j%2)*.009,.022),Color("dfcea6"))
		if j!=1:
			g.box(Vector3((j-2)*.023,-.136,.137),Vector3(.015,.026+j*.002,.022),Color("c9b489"))
	for s in [-1,1]:
		var tilt := Basis(Vector3.BACK,s*.24)
		g.box(Vector3(s*.068,.009,.12),Vector3(.094,.066,.041),Color("291e22"),tilt)
		g.box(Vector3(s*.077,.049,.126),Vector3(.123,.038,.041),skin.darkened(.34),tilt)
		g.box(Vector3(s*.099,-.046,.097),Vector3(.050,.066,.04),skin.darkened(.14),tilt)
		g.box(Vector3(s*.135,-.024,-.017),Vector3(.04,.068,.034),skin.darkened(.18))
		lights.box(Vector3(s*.068,.011,.144),Vector3(.060,.019,.009),Color("ff2608"),tilt)
		lights.box(Vector3(s*.060,.012,.151),Vector3(.019,.015,.007),Color("ffac33"))
	# Asymmetric clusters of ember-colored growths are a shared infection mark.
	for i in 4:
		var p := Vector3(-.121-.009*sin(i),.041+i*.029,.079-.034*i)
		g.ellipsoid(p,Vector3(.042,.046,.046),WOUND,5,2)
		lights.ellipsoid(p+Vector3(-.019,.012,.026),Vector3(.022,.023,.021),FLARE,5,2)
	if variant==0 or variant==2:
		g.taper(Vector3(0,.083,-.03),Vector3(0,.19,-.055),Vector2(.158,.165),Vector2(.111,.099),Color("353338"),7)
		g.box(Vector3(.096,.086,-.012),Vector3(.073,.106,.181),COAL,Basis(Vector3.FORWARD,.24))
	else:
		g.box(Vector3(.058,.099,.102),Vector3(.094,.027,.024),WOUND,Basis(Vector3.FORWARD,.54))
	g.build(skull,"Jaw")
	lights.build(skull,"Embers",true)

func _arm(s: int) -> void:
	var upper := _joint(chest,Vector3(.282*s,.505,0),"Shoulder")
	var elbow := _joint(upper,Vector3(0,-.327,0),"Elbow")
	arms.append(upper)
	elbows.append(elbow)
	var g := Geo.new()
	g.taper(Vector3(0,-.336,0),Vector3(0,.008,0),Vector2(.076,.083),Vector2(.113,.116),cloth,7)
	g.taper(Vector3(0,.008,0),Vector3(-s*.022,.071,0),Vector2(.113,.116),Vector2(.058,.068),cloth,7)
	g.taper(Vector3(0,-.263,0),Vector3(0,-.209,0),Vector2(.094,.097),Vector2(.101,.102),Color("d4b06a"),7)
	g.build(upper,"Sleeve")
	g = Geo.new()
	g.taper(Vector3(0,-.31,0),Vector3(0,.03,0),Vector2(.05,.047),Vector2(.082,.079),skin,7)
	g.taper(Vector3(0,-.118,0),Vector3(0,-.041,0),Vector2(.078,.076),Vector2(.081,.082),WOUND if s==-1 else cloth.darkened(.29),7)
	g.box(Vector3(0,-.339,0),Vector3(.106,.139,.091),skin.darkened(.19))
	for j in 4:
		g.rod(Vector3((j-1.5)*.025,-.39,0),Vector3((j-1.5)*.037,-.455-(j%3)*.012,.039),.015,WOUND,5,.009)
	g.rod(Vector3(-s*.047,-.335,.02),Vector3(-s*.077,-.405,.055),.023,skin,5,.013)
	g.build(elbow,"Claws")

func _leg(s: int) -> void:
	var thigh := _joint(self,Vector3(.119*s,.892,0),"Hip")
	var knee := _joint(thigh,Vector3(0,-.427,0),"Knee")
	thighs.append(thigh)
	shins.append(knee)
	var g := Geo.new()
	g.taper(Vector3(0,-.446,0),Vector3.ZERO,Vector2(.085,.088),Vector2(.121,.133),pants,7)
	g.box(Vector3(s*.089,-.206,0),Vector3(.066,.158,.16),pants.darkened(.15))
	g.build(thigh,"Pants")
	g = Geo.new()
	g.taper(Vector3(0,-.387,0),Vector3(0,.023,0),Vector2(.064,.059),Vector2(.094,.093),pants.lightened(.06),7)
	g.box(Vector3(0,-.012,.081),Vector3(.139,.13,.034),WOUND if s==1 else BOOT)
	g.taper(Vector3(0,-.389,0),Vector3(0,-.244,0),Vector2(.081,.091),Vector2(.089,.084),BOOT)
	g.box(Vector3(0,-.402,.05),Vector3(.155,.113,.272),BOOT)
	g.box(Vector3(0,-.453,.05),Vector3(.162,.033,.28),Color("171b24"))
	g.build(knee,"Boot")

func animate(dt: float, walking: float, wind: float, strike: float, hit: float, fallen: float) -> void:
	phase += dt*(2.3+walking*4.55)
	var swing := sin(phase)
	var bob := sin(phase*2.0)
	rotation.x = -fallen*1.615
	position.y = fallen*.19
	chest.position.y = .879 + bob*.029*walking + sin(phase*.5)*.014 - wind*.071
	chest.rotation = Vector3(.196 + swing*.037 - wind*.31 + strike*.52 - hit*.31, swing*.135, lean*.5+cos(phase)*.091*walking)
	skull.rotation = Vector3(-.073+.077*cos(phase)+hit*.46,sin(phase*.77)*.13,lean*2.05-cos(phase)*.131-hit*.224)
	for i in 2:
		var s := 1.0 if i==1 else -1.0
		thighs[i].rotation = Vector3((-s*swing*.575-.136)*walking-.06-fallen*.22,0,s*.055)
		shins[i].rotation.x = (.16+maxf(0,s*cos(phase))*.645)*walking
		arms[i].rotation = Vector3(-.68 + s*swing*.44 + s*.31 - wind*(1.44+s*.48)-strike*1.3+hit*.6,0,s*(.18+wind*.3+fallen*.59))
		elbows[i].rotation = Vector3(-.39-.24*cos(phase+s)-wind*.6+strike*.22,-s*.2,-s*.16)
