extends "res://world/scenery.gd"

const PLASTER := [Color("667581"),Color("8b7d73"),Color("5d747b"),Color("718088"),Color("7b716e")]
const TRIM := Color("3c5059")
const RUST := Color("894237")

func build() -> void:
	_skyline()
	_tower(Vector3(-7,8,-30),11.6)
	_tower(Vector3(30,17,11),6.0)
	flush("DistantRoofs",false)
	# Facades line the outer loop. An open sight line through the checkpoint
	# reveals the sunset and layered skyline.
	for side in [-1,1]:
		for i in 4:
			var width := 11.15
			place(Vector3(side*18.15,0,-16.62+i*width),-side*PI*.5)
			var height := [3,5,3,4] if side<0 else [4,3,4,2]
			_building(width,int(height[i]),i+(0 if side==-1 else 4))
			flush("Tenement")
		place(Vector3(side*13.1,0,-22.05),0)
		_building(10.5,5 if side<0 else 3,8 if side<0 else 9)
		flush("NorthCorner")
		place(Vector3(side*13.5,0,22.05),PI)
		_building(9.5,3 if side<0 else 4,10 if side<0 else 11)
		flush("SouthCorner")
	place(Vector3(0,0,-22.1))
	_checkpoint(false)
	flush("NorthCheckpoint")
	place(Vector3(0,0,22.1),PI)
	_checkpoint(true)
	flush("Outpost")

func _skyline() -> void:
	for edge in 4:
		for n in 15:
			var dir := Basis(Vector3.UP,PI*.5*edge)
			var x := -84+n*12+rng.randf_range(-4,4)
			var depth := rng.randf_range(46,85)
			var h := rng.randf_range(16,57)
			if edge==0 and x>=0 and x<34:
				h *= .42
			var w := rng.randf_range(9.5,16)
			place(dir*Vector3(x,0,-depth),edge*PI*.5)
			var tint := Color("34485b").lightened(rng.randf_range(0,.17))
			g.box(Vector3(0,h*.5,0),Vector3(w,h,11),tint)
			g.box(Vector3(-.9,h+.95,0),Vector3(w*.65,2.0,8),tint.darkened(.17))
			for k in rng.randi_range(1,4):
				var a := Vector3(rng.randf_range(-w*.3,w*.3),h+1,0)
				g.rod(a,a+Vector3.UP*rng.randf_range(2.5,8.8),.11,IRON,5)
			for x0 in range(4):
				g.box(Vector3(w*(-.38+x0*.25),h*.49,5.54),Vector3(.38,h,.39),tint.darkened(.22))
			for j in range(2,int(h/3.3)):
				g.box(Vector3(0,j*3.3,5.52),Vector3(w-.39,1.5,.12),DARK)
				if rng.randf()<.39:
					e.box(Vector3(rng.randf_range(-w*.33,w*.33),j*3.3,5.63),Vector3(1.52,1.04,.07),Color("bb7841"))
	place(Vector3.ZERO)

func _tower(base: Vector3, height: float) -> void:
	place(base)
	var rings := 7
	var seg := height/rings
	for i in rings:
		var accent := Color("bc4e37") if i%2==0 else BONE
		var r := lerpf(1.61,.25,float(i)/rings)
		var r1 := lerpf(1.61,.25,float(i+1)/rings)
		for j in 4:
			var b := Basis(Vector3.UP,j*PI/2)
			var a := b*Vector3(-r,i*seg,r)
			var c := b*Vector3(r1,(i+1)*seg,r1)
			g.beam(a,c,.083,.085,accent)
			g.beam(a,b*Vector3(-r1,(i+1)*seg,r1),.15,.15,accent)
			g.beam(a,b*Vector3(r,i*seg,r),.1,.1,accent)
	g.rod(Vector3.UP*height,Vector3.UP*(height+2.87),.074,BONE)
	e.rod(Vector3.UP*(height+2.85),Vector3.UP*(height+3.19),.137,SIGNAL)
	g.box(Vector3(0,-3,0),Vector3(5,7,6),IRON)
	if height>10:
		cable(Vector3(0,height-.4,0),Vector3(-14,-.4,0),.7,.037)
		cable(Vector3(0,height-.4,0),Vector3(19,2,0),1.6,.037)

func _building(width: float, floors: int, style: int) -> void:
	var color: Color = PLASTER[style%PLASTER.size()]
	var h := 4.4+floors*3.19
	g.box(Vector3(0,h*.5,-4.74),Vector3(width+.04,h,9.3),color)
	g.box(Vector3(0,2,-.087),Vector3(width,4.1,.19),color.darkened(.40))
	g.box(Vector3(0,4.3,0),Vector3(width+.1,.30,.83),TRIM)
	g.box(Vector3(0,h,0),Vector3(width+.1,.39,.78),TRIM)
	g.box(Vector3(0,h+.5,-.15),Vector3(width,.71,.48),color.darkened(.19))
	g.box(Vector3(-1.1,h+1.33,-3),Vector3(width*.52,3,4.6),TRIM)
	for s in [-1,1]:
		g.box(Vector3(s*(width*.5-.20),h*.5,0),Vector3(.32,h,.38),TRIM)
		g.rod(Vector3(s*(width*.5-.38),.15,.13),Vector3(s*(width*.5-.38),h+.22,.13),.073,IRON,6)
		g.box(Vector3(s*(width*.5-.22),2,0),Vector3(.45,4,.59),color)
	for row in floors:
		var y := 5.96+row*3.19
		g.box(Vector3(0,y-1.45,-.041),Vector3(width,.14,.24),color.darkened(.31))
		for col in 4:
			var x := -width*.366+col*width*.244
			var p := Vector3(x,y,0)
			var a := rng.randf()
			var fire_damage := (style*7+col*3+row*5)%11==2 or (style==8 and col==2 and row>=2)
			if fire_damage:
				a = .29
			g.box(p,Vector3(1.82,2.14,.19),TRIM)
			g.box(p+Vector3(0,0,.098),Vector3(1.59,1.98,.072),GLASS if a>.53 else DARK)
			if a>.88:
				e.box(p+Vector3(-.403,.05,.141),Vector3(.711,1.77,.029),Color("e49954") if a<.97 else Color("76adb5"))
			if a<.16:
				for k in 3:
					g.box(p+Vector3(.03,k*.362-.46,.22),Vector3(2.08,.195,.09),Color("775d4d"),Basis(Vector3.BACK,rng.randf_range(-.36,.25)))
			g.box(p+Vector3(0,0,.16),Vector3(.073,1.92,.097),TRIM)
			g.box(p+Vector3(0,.35,.162),Vector3(1.61,.064,.116),TRIM)
			g.box(p+Vector3(0,-1.06,.113),Vector3(2.04,.13,.51),color.lightened(.04))
			if fire_damage:
				_broken_window(p,style+row+col)
			if a>.52 and a<.76:
				_ac(p+Vector3(.418,-1.03,.39))
			for k in rng.randi_range(0,3):
				var band := rng.randf_range(.43,1.12)
				g.box(p+Vector3(rng.randf_range(-.8,.8),-1.08-band*.47,-.059),Vector3(rng.randf_range(.036,.28),band,.075),color.darkened(.16))
			if (row+style)%3!=0 and (col==style%3 or (col==2 and style%2==0)):
				_balcony(p)
	if style%2==0:
		_tank(Vector3(width*.28,h+.41,-2.17))
	else:
		g.rod(Vector3(-.74,h+2,0),Vector3(-.74,h+6.56,0),.054,IRON)
		for i in 4:
			g.box(Vector3(-.74,h+5.06+i*.38,0),Vector3(2.72-i*.24,.045,.045),IRON)
	_store(width,style)
	_damage(width,h,style,color)

func _broken_window(p: Vector3, variant: int) -> void:
	g.box(p+Vector3(0,.09,.195),Vector3(1.72,2.03,.038),Color("121b23"))
	for k in range(5):
		var x := -.858+k*.344
		var shard := .167+.309*absf(sin(k+variant*1.37))
		g.tri(p+Vector3(x,1.02,.218),p+Vector3(x+.283,1.027-shard,.219),p+Vector3(x+.345,1.02,.218),Color("526571"))
		g.tri(p+Vector3(x,-.931,.216),p+Vector3(x+.31,-.931,.216),p+Vector3(x+.12,-.92+shard*.47,.22),Color("2e434a"))
	g.beam(p+Vector3(-.87,.292,.229),p+Vector3(.265,-.1,.376),.083,.062,IRON)
	g.beam(p+Vector3(.826,-.147,.243),p+Vector3(.367,-1.7,.441),.059,.097,TRIM)
	for i in 6:
		var h := .247+absf(sin(variant+i*.73))*.88
		g.box(p+Vector3((i-2.5)*.267,1.02+h*.44,-.02),Vector3(.268,h,.17),Color("41464d").darkened(.26*h))

func _damage(width: float, h: float, style: int, color: Color) -> void:
	var cracks := RandomNumberGenerator.new()
	cracks.seed = style+907
	for j in 4:
		var xpos := (j-1.5)*width*.237
		var start := Vector3(xpos,cracks.randf_range(4.31,h),-.015)
		for k in 9:
			var next := start+Vector3(cracks.randf_range(-.41,.352),cracks.randf_range(-.46,-.18),0)
			g.beam(start,next,.04,.063,color.darkened(.56))
			if k%3==1:
				g.beam(next,next+Vector3(.543,.203,0),.027,.062,color.darkened(.41))
			start = next
			if start.y<4:
				break
	if style in [0,2,5,8,9,11]:
		var edge := Vector3(width*.297,h+.62,-.12)
		for i in 8:
			var foot := edge+Vector3((i-4)*.41,0,0)
			g.rod(foot,foot+Vector3(cracks.randf_range(-.37,.29),cracks.randf_range(.507,2.371),.143),.038,Color("553f35"),5)
		g.box(edge+Vector3(-1.23,.454,0),Vector3(2.41,.529,.567),color.darkened(.286),Basis(Vector3.BACK,.317))
		g.box(edge+Vector3(.87,.26,0),Vector3(1.61,.511,.538),color.darkened(.153),Basis(Vector3.BACK,-.284))
		if style in [2,8,9]:
			var p := Vector3(-width*.226,h-.39,.696)
			g.box(p,Vector3(2.99,.158,1.423),TRIM,Basis(Vector3.FORWARD,.293))
			for k in 6:
				g.box(p+Vector3((k-2.5)*.477,-.37-.141*k,.594),Vector3(.041,1.877,.044),IRON,Basis(Vector3.BACK,.153))
	if style in [1,4,8,10]:
		var base := Vector3(-width*.232,6.317,1.405)
		g.box(base,Vector3(2.056,.108,.108),STEEL)
		for i in 11:
			var x := (i-5)*.155
			var bottom := -.164-cracks.randf_range(1.59,2.185)
			var bend := sin(x*9.01)*.111
			var tint := Color("913128").lightened(.058*sin(x*9.01))
			var upper := base+Vector3(x,0,.034)
			var end := base+Vector3(x+.208,bottom,bend)
			var side := Vector3(.159,0,.01)
			g.quad(upper,end,end+side,upper+side,tint)
			if i in [0,1,9,10]:
				g.beam(upper+Vector3.BACK*.035,end+Vector3.BACK*.035,.044,.031,Color("c88e5e"))
		for i in 2:
			g.beam(base+Vector3(-.483,-.408-i*.454,.201),base+Vector3(.152,-.927-i*.454,.201),.161,.053,BONE)
			g.beam(base+Vector3(.152,-.927-i*.454,.201),base+Vector3(.742,-.408-i*.454,.201),.161,.053,BONE)

func _tank(base: Vector3) -> void:
	for i in 4:
		var p := base+Basis(Vector3.UP,i*PI*.5)*Vector3(.9,0,0)
		g.box(p+Vector3.UP*.8,Vector3(.115,1.9,.115),IRON)
	g.rod(base+Vector3.UP*1.42,base+Vector3.UP*4.24,1.38,Color("69544a"),12)
	for j in 4:
		g.rod(base+Vector3.UP*(1.49+j*.84),base+Vector3.UP*(1.62+j*.84),1.417,DARK,12)
	g.rod(base+Vector3.UP*4.22,base+Vector3.UP*4.85,1.51,TRIM,12,.19)

func _ac(p: Vector3) -> void:
	g.box(p,Vector3(1.01,.601,.491),Color("a7aab0"))
	g.rod(p+Vector3(-.148,0,.235),p+Vector3(-.148,0,.272),.244,DARK,9)
	g.rod(p+Vector3(-.148,0,.266),p+Vector3(-.148,0,.285),.081,MUTE,7)
	for i in 4:
		g.box(p+Vector3(.26,-.14+.09*i,.255),Vector3(.32,.025,.041),TRIM)

func _balcony(p: Vector3) -> void:
	g.box(p+Vector3(0,-1.03,.68),Vector3(2.45,.24,1.45),Color("56636a"))
	g.box(p+Vector3(0,-.204,1.336),Vector3(2.33,.079,.065),IRON)
	for i in 8:
		g.box(p+Vector3(-1.12+i*.32,-.61,1.33),Vector3(.041,.82,.045),IRON)
	for s in [-1,1]:
		g.box(p+Vector3(s*1.13,-.204,.675),Vector3(.058,.079,1.36),IRON)

func _store(width: float, style: int) -> void:
	var pharmacy := style==1
	var shop := style in [1,3,5,6,8,9]
	var accent := CYAN if pharmacy else (LEMON if style%2==0 else SIGNAL)
	for s in [-1,1]:
		var p := Vector3(s*width*.226,1.46,.051)
		g.box(p,Vector3(width*.43,2.94,.084),DARK)
		if style%3==1 or s==-1:
			for i in 13:
				g.box(p+Vector3(0,i*.211-1.24,.071),Vector3(width*.397,.194,.108),Color("465762") if i%2==0 else TRIM)
			if style%2==0:
				hazard(p+Vector3(0,-.51,.18),width*.38,.23)
		else:
			for j in 3:
				g.box(p+Vector3((j-1)*width*.134,0,.1),Vector3(width*.123,2.7,.123),GLASS)
				g.box(p+Vector3((j-1)*width*.134,.55,.18),Vector3(width*.123,.081,.11),STEEL)
			for i in 3:
				g.box(p+Vector3(0,i*.52-.58,.275),Vector3(width*.43,.228,.105),Color("765748"),Basis(Vector3.BACK,rng.randf_range(-.27,.28)))
	g.box(Vector3(0,3.53,.23),Vector3(width*.93,1.17,.59),Color("1a5a63") if pharmacy else INK)
	if shop:
		var names := {1:"南 桥 药 房",3:"汽 车 维 修",5:"东 岸 旅 店",6:"华 光 五 金",8:"南 桥 车 站",9:"救 援 中 心"}
		sign_text(names[style],Vector3(0,3.56,.548),.714,BONE,true)
		e.box(Vector3(0,3.03,.553),Vector3(width*.89,.061,.07),accent)
		g.box(Vector3(0,2.895,.69),Vector3(width*.91,.191,1.38),TRIM)
		for s in [-1,1]:
			e.box(Vector3(s*2.5,2.77,1.09),Vector3(1.5,.051,.095),accent)
		pool(Vector3(0,2.55,1.65),accent,2.6,5.5)
		if pharmacy:
			cross_mark(Vector3(-3.12,3.57,.581),.85,CYAN)
			g.box(Vector3(-3.3,4.86,1.1),Vector3(.291,2.15,2.14),Color("12323b"))
			var t := e.frame
			e.frame = t*Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-3.3,4.86,1.1))
			cross_mark(Vector3.ZERO,1.61,CYAN)
			e.box(Vector3.ZERO,Vector3(1.61,.498,.42),CYAN)
			e.box(Vector3.ZERO,Vector3(.498,1.61,.42),CYAN)
			e.frame = t
	else:
		for s in [-1,1]:
			_ac(Vector3(s*2.2,3.48,.66))
		for j in range(3):
			var high := 4.7+j*.27
			g.rod(Vector3(-width*.48,high,.455),Vector3(width*.48,high,.455),.067,TRIM)
	if style==5 or style==2:
		_vertical_sign(Vector3(4.04,7.38,1.17),"旅店" if style==5 else "南桥",accent)

func _vertical_sign(p: Vector3, words: String, accent: Color) -> void:
	g.box(p,Vector3(.37,4.66,1.75),DARK)
	for s in [-1,1]:
		g.box(p+Vector3(0,s*1.842,-.87),Vector3(.164,.159,1.21),IRON)
		for i in words.length():
			sign_text(words[i],p+Vector3(s*.208,.834-i*1.657,0),1.305,accent,true,false,s*PI/2)
		e.box(p+Vector3(.216*s,0,.782),Vector3(.052,4.61,.06),accent)

func _checkpoint(home: bool) -> void:
	var tint := LEMON if home else SIGNAL
	var nameplate := "南桥避难所" if home else "南桥检疫站"
	var base := Color("3e575a") if home else Color("50606b")
	g.box(Vector3(0,2.5,-1.18),Vector3(18.45,5.04,2.38),base)
	g.box(Vector3(0,2.40,.055),Vector3(9.55,4.82,.18),DARK)
	for i in range(-7,8):
		g.box(Vector3(i*.60,2,.166),Vector3(.574,4.0,.226),Color("283944"))
	for side in [-1,1]:
		var p := Vector3(2.15*side,2,.349)
		g.box(p,Vector3(.11,4,.14),STEEL)
		g.box(p+Vector3(0,-.819,0),Vector3(4.24,.165,.151),OCHRE)
		g.box(p+Vector3(0,.405,0),Vector3(4.24,.075,.155),OCHRE)
		g.box(Vector3(5*side,2.77,.162),Vector3(.91,5.62,.85),TRIM)
		g.box(Vector3(5*side,5.64,.138),Vector3(1.28,.268,1.05),IRON)
		e.rod(Vector3(5*side,5.82,.17),Vector3(5*side,6.16,.17),.158,tint)
		e.box(Vector3(5*side,2.59,.618),Vector3(.122,3.08,.089),tint)
		g.box(Vector3(6.975*side,2.83,.088),Vector3(2.73,1.66,.31),DARK)
		for k in 3:
			e.box(Vector3(6.975*side+(k-1)*.84,2.83,.266),Vector3(.749,1.295,.079),Color("c07741") if home else Color("396574"))
		hazard(Vector3(7*side,1.28,.185),2.59,.382)
		for k in 2:
			g.box(Vector3(side*7.27,.79+k*.55,.24),Vector3(2.53,.052,.085),STEEL)
		pool(Vector3(4.99*side,2.67,1.18),tint,3.5,6.8)
		for j in 3:
			g.box(Vector3(side*(5.47+j*1.41),5.6,0),Vector3(.058,1.69,.085),IRON)
		for k in 4:
			g.box(Vector3(side*6.86,5.27+k*.29,.064),Vector3(3.99,.025,.025),RUBBER)
	g.box(Vector3(0,4.76,.431),Vector3(9.42,1.51,.53),INK)
	g.box(Vector3(0,5.5,.496),Vector3(9.91,.24,1.07),IRON)
	g.box(Vector3(0,4.01,.535),Vector3(9.56,.193,.84),IRON)
	sign_text(nameplate,Vector3(-.698,4.799,.712),.898,BONE,true)
	sign_text("07",Vector3(3.13,4.83,.712),1.535,tint,true,true)
	e.box(Vector3(2.024,4.779,.696),Vector3(.072,.99,.086),tint)
	for i in 3:
		e.box(Vector3(-3+i*3,3.876,.779),Vector3(1.38,.111,.077),tint)
	pool(Vector3(0,3.31,1.02),tint,2.8,6.0)
	if home:
		cross_mark(Vector3(0,2.432,.499),1.57,LEMON)
		g.box(Vector3(-4.88,6.38,-1.931),Vector3(5.76,3.26,3.39),TRIM)
		g.box(Vector3(-4.88,8.06,-1.93),Vector3(6.006,.35,4.04),IRON)
		for i in 5:
			e.box(Vector3(-6.78+i*.95,6.94,-.195),Vector3(.87,1.14,.15),LEMON)
	else:
		hazard(Vector3(0,1.916,.491),7.62,.5)
		sign_text("封  锁",Vector3(0,2.989,.563),.751,tint,true)
		g.box(Vector3(0,5.95,-1.66),Vector3(9.94,1.399,1.41),TRIM)
		for j in 6:
			g.box(Vector3(-4.6+j*1.84,7.16,-1.38),Vector3(.083,1.38,.072),IRON)
		for j in 2:
			g.box(Vector3(0,7.09+j*.71,-1.38),Vector3(9.27,.063,.063),IRON)
