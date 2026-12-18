extends RefCounted

## Articulated additions in local rig space. +Z is forward. Apply poses
## after the shared walk cycle and before sampling joints for ray hitboxes.
const Geo := preload("res://art/geometry.gd")
const Rig := preload("res://enemies/rig.gd")
const SCALE := Color("422932")
const DARK := Color("152532")
const STEEL := Color("526779")
const PALE := Color("ccd8c4")
const BONE := Color("d9bd91")
const TOXIN := Color("fc3461")
const MINT := Color("37efd7")
const MAGENTA := Color("fc48c4")
const GOLD := Color("ffab32")
const FIRE := Color("ff4a17")
var rig: Rig
var strain: String
var cone: MeshInstance3D
var charge_ring: MeshInstance3D
var throat: MeshInstance3D
var chest_light: MeshInstance3D
var flare: MeshInstance3D

func _init(skeleton: Rig, kind: String) -> void:
	rig = skeleton
	strain = kind
	match kind:
		"runner": _runner()
		"armored": _armored()
		"screamer": _screamer()
		"lurker": _lurker()
		"titan": _titan()

func _vest(color: Color) -> Geo:
	var g := Geo.new()
	g.taper(Vector3(0,.08,0),Vector3(0,.49,0),Vector2(.224,.18),Vector2(.323,.205),color)
	g.taper(Vector3(0,.49,0),Vector3(0,.611,.012),Vector2(.323,.205),Vector2(.176,.155),color.darkened(.12))
	return g

func _runner() -> void:
	var red := Color("bf2e38")
	var g := _vest(red)
	var lit := Geo.new()
	for s in [-1,1]:
		g.beam(Vector3(.185*s,.538,.157),Vector3(.077*s,.102,.178),.06,.034,DARK)
		lit.beam(Vector3(.187*s,.47,.187),Vector3(.026*s,.312,.215),.038,.022,TOXIN)
		for j in 3:
			var start := Vector3(s*(.284-j*.047),.465+j*.042,-.05)
			var tip := start+Vector3(s*(.111-j*.02),.175+j*.017,-.292)
			g.rod(start,tip,.072,SCALE,6,.004)
			lit.rod(start.lerp(tip,.4),tip,.043,TOXIN,6,.003)
	g.build(rig.chest,"Harness")
	lit.build(rig.chest,"Runners",true)
	for i in 2:
		var s := i*2-1
		g = Geo.new()
		g.rod(Vector3.DOWN*.219,Vector3.UP*.041,.10,red,7,.124)
		g.rod(Vector3.DOWN*.151,Vector3.DOWN*.112,.115,DARK,7,.12)
		g.rod(Vector3(0,.007,0),Vector3(.184*s,.142,-.271),.091,SCALE,6,.005)
		g.build(rig.arms[i],"Spurs")
		g = Geo.new()
		g.rod(Vector3.DOWN*.24,Vector3.DOWN*.07,.067,red,7,.088)
		g.rod(Vector3.DOWN*.15,Vector3.DOWN*.10,.084,PALE,7,.09)
		g.build(rig.elbows[i],"Wraps")
	lit = Geo.new()
	for s in [-1,1]:
		lit.beam(Vector3(.026*s,.054,.16),Vector3(.131*s,-.061,.114),.016,.026,TOXIN)
	lit.build(rig.skull,"Scars",true)

func _armored() -> void:
	var g := _vest(DARK)
	var lit := Geo.new()
	for i in 4:
		var h := .146+.097*i
		var span := .329+.048*i
		g.box(Vector3(0,h,.188),Vector3(span,.085,.085),STEEL)
		g.box(Vector3(0,h+.026,.235),Vector3(span-.025,.014,.009),PALE)
	for s in [-1,1]:
		g.beam(Vector3(.196*s,.55,.166),Vector3(.19*s,.346,.229),.074,.059,DARK)
		lit.box(Vector3(.19*s,.42,.265),Vector3(.062,.025,.022),GOLD)
	g.build(rig.chest,"LamellarVest")
	lit.build(rig.chest,"Clips",true)
	g = Geo.new()
	g.taper(Vector3(0,.029,0),Vector3(0,.168,-.012),Vector2(.205,.204),Vector2(.153,.152),STEEL)
	g.taper(Vector3(0,.166,-.012),Vector3(0,.21,-.015),Vector2(.153,.152),Vector2(.099,.11),DARK)
	g.box(Vector3(0,.016,.148),Vector3(.32,.093,.10),DARK)
	g.box(Vector3(0,.064,.184),Vector3(.34,.023,.064),STEEL)
	for s in [-1,1]:
		g.box(Vector3(s*.157,-.005,-.02),Vector3(.076,.185,.165),STEEL)
		g.box(Vector3(s*.163,-.074,.044),Vector3(.049,.16,.056),DARK)
	g.build(rig.skull,"BallisticHelmet")
	lit = Geo.new()
	lit.box(Vector3(0,.015,.203),Vector3(.256,.025,.013),GOLD)
	lit.build(rig.skull,"Visor",true)
	for i in 2:
		g = Geo.new()
		g.taper(Vector3(0,-.22,0),Vector3(0,.082,0),Vector2(.112,.128),Vector2(.151,.15),STEEL)
		g.rod(Vector3.DOWN*.113,Vector3.DOWN*.066,.148,Color("ec9131"))
		g.box(Vector3(0,.077,0),Vector3(.256,.061,.253),DARK)
		g.build(rig.arms[i],"Pauldron")
		g = Geo.new()
		g.box(Vector3(0,-.084,.068),Vector3(.174,.27,.097),STEEL)
		g.box(Vector3(0,.002,.097),Vector3(.161,.118,.084),DARK)
		g.build(rig.shins[i],"Greave")

func _screamer() -> void:
	var g := _vest(Color("552b4d"))
	var lit := Geo.new()
	for s in [-1,1]:
		var root := Vector3(.213*s,.47,.052)
		g.ellipsoid(root,Vector3(.164,.21,.166),SCALE)
		for i in 3:
			var base := root+Vector3(.034*s,-.047+i*.04,-.025)
			var lip := base+Vector3(s*(.188-i*.057),.212+i*.061,-.052)
			var axis := (lip-base).normalized()
			g.rod(base,lip,.064,Color("854459"),7,.092)
			g.rod(lip,lip+axis*.014,.076,DARK,7)
			lit.rod(lip-axis*.041,lip-axis*.006,.094,MAGENTA,7)
		g.ellipsoid(root+Vector3(0,.014,.113),Vector3(.108,.142,.066),Color("914057"))
		for j in 4:
			var gate := root+Vector3(0,-.069+j*.055,.179)
			lit.box(gate,Vector3(.118 if j in [0,3] else .157,.018,.015),MAGENTA,Basis(Vector3.BACK,-.245*s))
	g.ellipsoid(Vector3(0,.448,.188),Vector3(.143,.158,.082),SCALE)
	for i in 4:
		lit.box(Vector3(0,.38+i*.045,.269),Vector3(.155+i*.017,.018,.012),MAGENTA)
	g.build(rig.chest,"Larynx")
	throat = lit.build(rig.chest,"Resonators",true)
	g = Geo.new()
	g.rod(Vector3(0,-.105,.121),Vector3(0,-.125,.182),.101,Color("37182f"),8,.114)
	for i in 9:
		var t := TAU*i/9
		var edge := Vector3(cos(t),sin(t),0)
		var lip := Vector3(0,-.125,.186)
		g.rod(lip+edge*.108,lip+edge*.058+Vector3.BACK*.021,.016,BONE,5,.004)
	g.build(rig.skull,"Fangs")
	lit = Geo.new()
	lit.ellipsoid(Vector3(0,-.12,.186),Vector3(.058,.058,.014),MAGENTA)
	lit.build(rig.skull,"Voice",true)

func _lurker() -> void:
	var g := _vest(DARK)
	g.taper(Vector3(0,-.022,-.049),Vector3(0,.508,-.058),Vector2(.274,.199),Vector2(.355,.19),Color("17313a"))
	for i in 8:
		var x := (i-3.5)*.059
		g.tri(Vector3(x-.04,.095,.174),Vector3(x,-.21+.06*(i%3),.152),Vector3(x+.03,.095,.174),DARK)
	g.build(rig.chest,"Mantle")
	g = Geo.new()
	g.taper(Vector3(0,.05,0),Vector3(0,.209,-.018),Vector2(.196,.207),Vector2(.117,.115),DARK)
	g.box(Vector3(0,-.064,.107),Vector3(.277,.196,.103),DARK)
	for s in [-1,1]:
		g.box(Vector3(.15*s,-.032,-.005),Vector3(.079,.255,.243),DARK,Basis(Vector3.BACK,s*.14))
	g.build(rig.skull,"Cowl")
	var lit := Geo.new()
	for s in [-1,1]:
		lit.box(Vector3(.068*s,.006,.164),Vector3(.094,.017,.013),MINT,Basis(Vector3.BACK,.19*s))
	lit.build(rig.skull,"Lenses",true)
	for i in 2:
		g = Geo.new()
		lit = Geo.new()
		g.rod(Vector3.DOWN*.312,Vector3.DOWN*.052,.059,DARK,7,.092)
		for k in 3:
			var root := Vector3((k-1)*.043,-.365,.013)
			var tip := Vector3((k-1)*.097,-.568-.028*(k%2),.107)
			g.rod(root,tip,.031,STEEL,5,.004)
			lit.rod(root+Vector3.BACK*.025,tip,.014,MINT,5,.002)
		g.build(rig.elbows[i],"Talons")
		lit.build(rig.elbows[i],"Edges",true)

func _titan() -> void:
	var g := _vest(SCALE)
	var lit := Geo.new()
	var hot := Vector3(0,.414,.206)
	g.ellipsoid(hot,Vector3(.161,.18,.083),Color("611d21"))
	lit.ellipsoid(hot+Vector3.BACK*.052,Vector3(.109,.138,.055),FIRE)
	lit.ellipsoid(hot+Vector3.BACK*.091,Vector3(.042,.079,.027),GOLD)
	for s in [-1,1]:
		for j in 4:
			var root := Vector3(.26*s,.215+j*.08,.084)
			var mid := Vector3(.158*s,.212+j*.084,.218)
			var tip := Vector3((.03+.026*j)*s,.167+j*.08,.264)
			g.rod(root,mid,.044,SCALE,6,.052)
			g.rod(mid,tip,.052,BONE,6,.009)
		for j in 3:
			var root := Vector3((.351-j*.087)*s,.488,-.073)
			var tip := root+Vector3((.252-j*.08)*s,.23+j*.107,-.168)
			g.rod(root,tip,.106,SCALE,6,.004)
			g.rod(root.lerp(tip,.49),tip,.058,BONE,6,.004)
			lit.rod(root.lerp(tip,.22),root.lerp(tip,.32),.089,FIRE,6,.076)
	g.build(rig.chest,"Ribs")
	chest_light = lit.build(rig.chest,"Core",true)
	g = Geo.new()
	g.taper(Vector3(0,-.018,0),Vector3(0,.131,0),Vector2(.24,.19),Vector2(.235,.199),DARK)
	for j in 7:
		g.box(Vector3((j-3)*.056,.061,.191),Vector3(.046,.116,.027),STEEL)
	g.build(rig.chest,"Straps")
	lit = Geo.new()
	for j in 8:
		var a := j*TAU/8
		var radial := Vector3(sin(a),cos(a),0)
		var tangent := Vector3(cos(a),-sin(a),0)
		lit.tri(radial*.177-tangent*.043,radial*.116,radial*.177+tangent*.043,GOLD)
	flare = lit.build(rig.chest,"Flare",true)
	flare.position = hot+Vector3.BACK*.148
	flare.hide()
	for i in 2:
		var side := i*2-1
		g = Geo.new()
		g.ellipsoid(Vector3(.024*side,-.029,.006),Vector3(.195,.197,.202),SCALE,7,4)
		g.rod(Vector3.DOWN*.31,Vector3.DOWN*.062,.121,SCALE,7,.158)
		g.rod(Vector3.DOWN*.28,Vector3.DOWN*.19,.143,STEEL)
		g.build(rig.arms[i],"Deltoid")
		g = Geo.new()
		g.rod(Vector3.DOWN*.3,Vector3.DOWN*.018,.106,SCALE,7,.152)
		g.rod(Vector3.DOWN*.293,Vector3.DOWN*.208,.132,DARK)
		g.ellipsoid(Vector3(0,-.379,.036),Vector3(.14,.151,.138),SCALE,7,4)
		for k in 4:
			var pos := Vector3((k-1.5)*.052,-.426,.113)
			g.rod(pos,pos+Vector3(0,-.115,-.008),.036,BONE,6,.012)
		g.build(rig.elbows[i],"Gauntlet")
		lit = Geo.new()
		lit.rod(Vector3.DOWN*.264,Vector3.DOWN*.244,.137,FIRE)
		lit.build(rig.elbows[i],"Fissure",true)
		g = Geo.new()
		g.rod(Vector3.DOWN*.394,Vector3.DOWN*.067,.119,DARK,7,.151)
		g.box(Vector3(.119*side,-.203,.057),Vector3(.075,.162,.136),STEEL)
		g.build(rig.thighs[i],"ThighGuard")
		g = Geo.new()
		g.rod(Vector3.DOWN*.345,Vector3.DOWN*.029,.109,DARK,7,.144)
		g.rod(Vector3.DOWN*.16,Vector3.DOWN*.11,.143,STEEL)
		g.build(rig.shins[i],"LegBrace")

func slam_cone(actor: Node3D, radius: float, half_angle: float) -> void:
	var g := Geo.new()
	for i in 18:
		var a := lerpf(-half_angle,half_angle,i/18.0)
		var b := lerpf(-half_angle,half_angle,(i+.92)/18.0)
		var u := Vector3(sin(a),0,cos(a))
		var v := Vector3(sin(b),0,cos(b))
		g.quad(u*radius,v*radius,v*(radius-.062),u*(radius-.062),FIRE)
		if i in [0,17]:
			var dir := u if i==0 else v
			g.beam(dir*.53,dir*radius,.033,.018,FIRE)
	cone = g.build(actor,"SlamReach",true)
	cone.position.y = .044
	cone.hide()
	g = Geo.new()
	for i in 12:
		var angle := lerpf(-half_angle,half_angle,(i+.5)/12.0)
		var v := Vector3(sin(angle),0,cos(angle))
		var side := v.cross(Vector3.UP)*.104
		g.tri(v*2.55-side,v*2.55+side,v*radius,GOLD)
	charge_ring = g.build(actor,"Impact",true)
	charge_ring.position.y = .054
	charge_ring.hide()

func stop() -> void:
	if cone:
		cone.hide()
		charge_ring.hide()
		flare.hide()

func pose(walk: float, wind: float, strike: float, call_power: float, fall: float, hiding: bool) -> void:
	var swing := sin(rig.phase)
	var up := 1.0-fall
	match strain:
		"runner":
			rig.chest.rotation.x += .22*walk*up
			rig.skull.rotation.x -= .18*walk*up
			for i in 2:
				rig.arms[i].rotation.x += (1-i*2)*swing*walk*.97*up
				rig.elbows[i].rotation.x -= .63*walk*up
		"armored":
			rig.chest.rotation.z *= .46
			rig.skull.rotation.z *= .54
		"screamer":
			rig.chest.rotation.x -= .34*call_power
			rig.skull.rotation.x -= .33*call_power
			throat.scale = Vector3.ONE*(1+.085*call_power*(1+sin(9*rig.phase)))
			for i in 2:
				rig.arms[i].rotation.z += (i*2-1)*call_power
		"lurker":
			var duck := (.29 if hiding else .08)*up
			rig.chest.position.y -= duck
			rig.chest.rotation.x += duck*1.66
			rig.skull.rotation.x -= duck*1.47
			for i in 2:
				rig.thighs[i].position.y = .892-duck
				rig.thighs[i].rotation.x -= duck*2.42
				rig.shins[i].rotation.x += duck*5.26
				rig.arms[i].rotation.z += (i*2-1)*duck*1.43
		"titan":
			cone.visible = wind>0 and fall==0
			charge_ring.visible = cone.visible
			flare.visible = cone.visible
			flare.scale = Vector3.ONE*(1.34-.61*wind)
			flare.rotation.z = wind*PI*.53
			charge_ring.scale = Vector3.ONE*lerpf(.24,1.0,wind)
			chest_light.scale = Vector3.ONE*(1+.12*wind)
			rig.chest.rotation.x += .25*strike
			for i in 2:
				var arm := rig.arms[i]
				arm.rotation.x = lerpf(arm.rotation.x,-2.92,wind)
				arm.rotation.x = lerpf(arm.rotation.x,-1.88,strike)
				arm.rotation.z += (i*2-1)*.13*up
