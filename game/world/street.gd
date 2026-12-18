extends "res://world/scenery.gd"

const PAINT := Color("abae9f")
const YELLOW := Color("d4953c")
const STONE := [Color("635e57"),Color("435255"),Color("404144"),Color("75564a")]
const POLES := [Vector3(-7.83,0,-7.96),Vector3(8.05,0,-6.08),Vector3(-7.40,0,8.91),Vector3(7.73,0,8.68)]
const FLARES := [Vector3(6.79,0,3.95),Vector3(-6.2,0,-2.51),Vector3(-13.3,0,-10.05),Vector3(-9.41,0,17.32)]

func build(cover: Array) -> void:
	_markings()
	flush("Markings",false)
	for i in POLES.size():
		_pole(POLES[i],i)
	place(Vector3.ZERO)
	for i in 3:
		cable(POLES[0]+Vector3(0,7.152-i*.093,0), POLES[1]+Vector3(0,6.999-i*.091,0),1.39+i*.377,.04)
		cable(Vector3(-18,10.13-i*.45,-15.2),POLES[0]+Vector3(0,7.0-i*.09,0),.801+i*.331,.036)
		cable(POLES[1]+Vector3(0,6.99-i*.11,0),Vector3(18,12.66-i*.56,5.1),1.98+i*.378,.044)
		cable(Vector3(-18,8.36-i*.31,1), POLES[2]+Vector3(0,7.12-i*.089,0),1.19+i*.192,.032)
	cable(POLES[2]+Vector3.UP*6.82, POLES[3]+Vector3.UP*6.921,2.073,.047)
	cable(POLES[2]+Vector3.UP*6.82, Vector3(-17.83,6.845,19.8),1.603,.054)
	cable(POLES[3]+Vector3.UP*6.921, Vector3(17.85,11.845,14.8),1.991,.042)
	for s in [-1,1]:
		for z in [-14,5,17]:
			var p := Vector3(16.166*s,0,z+rng.randf_range(-1.4,1.4))
			_tree(p)
			nav.block(p+Vector3.UP*1.48,Vector3(.43,2.96,.43))
	flush("LinesAndTrees")
	for asset in cover:
		var p := Vector3(asset[0],0,asset[1])
		for j in 4:
			var side := -1 if j%2==0 else 1
			var edge := Vector3(side*asset[2]*.49,0,rng.randf_range(-.53,.53)*asset[3])
			_scatter(p+edge,11)
			_weeds(p+edge,7)
		if asset[5]=="barrier":
			_cone(p+Vector3(asset[2]*.5+.38,0,.32))
	for i in 64:
		var edge := Vector3(rng.randf_range(-17.5,17.5),0,rng.randf_range(-21,21))
		if i%2==0:
			edge.x = (17.14 if i%4==0 else -17.0)
		_scatter(edge,rng.randi_range(5,18))
		if absf(edge.x)>6.8:
			_weeds(edge,rng.randi_range(3,9))
	for i in 48:
		_crack(Vector3(rng.randf_range(-16,16),.009,rng.randf_range(-20.8,20.8)))
	for i in 140:
		var p := Vector3(rng.randf_range(-16.5,16.5),.013,rng.randf_range(-20.7,20.7))
		var tilt := Basis(Vector3.UP,rng.randf_range(0,TAU))
		g.box(p,Vector3(.144,.007,.205),PAINT.darkened(rng.randf_range(.0,.36)),tilt)
		if i%4==0:
			g.box(p+Vector3.UP*.008,Vector3(.095,.005,.062),Color("645648"),tilt)
	for s in [-1,1]:
		for i in 3:
			_vent(Vector3(13.974*s,.012,i*14.8-14.3))
		_blood(Vector3(s*1.3,.011,7.731*s))
		_blood(Vector3(s*5.6,.011,-7.942*s))
		_blood(Vector3(s*9.6,.011,1.417*s))
		_blood(Vector3(-s*4.6,.011,-17.72*s))
	flush("Debris")
	for p in FLARES:
		_flare(p)
	flush("Flares")

func _paint(p: Vector3, w: float, length: float, tone: Color) -> void:
	var h := p.y+.006
	var remaining := length
	while remaining>.0001:
		var l := minf(remaining,rng.randf_range(.164,.71))
		if rng.randf()>.078:
			g.box(Vector3(p.x,h,p.z+length*.5-remaining+l*.5),Vector3(w*rng.randf_range(.88,1.0),.004,l-.013),tone.darkened(rng.randf_range(0,.24)))
		remaining -= l

func _markings() -> void:
	for s in [-1,1]:
		_paint(Vector3(s*.192,0,0),.111,43.3,YELLOW)
		_paint(Vector3(s*7.236,0,0),.116,43.5,PAINT)
		_paint(Vector3(s*13.863,0,0),.081,42.9,YELLOW)
		for j in 11:
			_paint(Vector3(s*3.693,0,-20+j*4.016),.154,2.475,PAINT)
		for j in 14:
			g.box(Vector3(s*11.573,.004,-21.118+j*3.722),Vector3(4.46,.006,.114),PAINT.darkened(.298))
		for i in 13:
			_paint(Vector3(s*(.818+i*.498),.003,-6.487),.313,2.536,PAINT)
		g.box(Vector3(s*3.61,.007,-4.72),Vector3(6.213,.004,.173),PAINT.darkened(.142))
		for k in 46:
			g.box(Vector3(s*14.64,.024,k-22.522),Vector3(.359,.062,.988),Color("48545a") if k%3 else Color("7d776a"))
		g.box(Vector3(s*16.54,.02,0),Vector3(3.26,.047,44.142),Color("495563"))
		for j in 15:
			g.box(Vector3(s*16.53,.045,j*3-21),Vector3(3.29,.013,.038),DARK)
		for z in [-16.5,1.21,12.23]:
			var p := Vector3(1.903*s,.009,z)
			_paint(p,.196,1.19,PAINT)
			for signum in [-1,1]:
				g.box(p+Vector3(.157*signum,.002,-.383*s),Vector3(.171,.004,.591),PAINT,Basis(Vector3.UP,.739*signum*s))
		for z in [-12,5]:
			var manhole := Vector3(s*5.31,.009,z)
			g.rod(manhole,manhole+Vector3.UP*.011,.437,IRON,14)
			g.rod(manhole+Vector3.UP*.011,manhole+Vector3.UP*.019,.381,DARK,14)
			for i in 8:
				g.box(manhole+Vector3(0,.022,(i-3.5)*.073), Vector3(.563,.009,.031),IRON)

func _pole(base: Vector3, index: int) -> void:
	nav.block(base+Vector3.UP*3.589,Vector3(.363,7.18,.363))
	place(base,0 if index%2==0 else PI)
	g.rod(Vector3.ZERO,Vector3.UP*.72,.221,IRON)
	g.rod(Vector3.UP*.64,Vector3.UP*7.193,.135,IRON,9,.091)
	for i in 4:
		g.rod(Vector3.UP*(.168*i+.716),Vector3.UP*(.168*i+.813),.141,YELLOW)
	for h in [1.46,3.31,6.842,7.145]:
		g.rod(Vector3.UP*h,Vector3.UP*(h+.079),.148,STEEL)
	g.beam(Vector3(0,5.65,0),Vector3(1.025,6.511,0),.093,.107,IRON)
	g.beam(Vector3(0,6.511,0),Vector3(2.741,6.511,0),.137,.174,IRON)
	g.box(Vector3(2.67,6.397,0),Vector3(1.067,.193,.406),DARK)
	var lamp := LEMON if index%3==0 else Color("a3e2f6")
	e.box(Vector3(2.693,6.276,0),Vector3(.884,.067,.344),lamp)
	pool(Vector3(2.559,5.71,0),lamp,3.04,8.46)
	g.box(Vector3(0,4.681,.011),Vector3(.11,.094,1.153),IRON)
	for s in [-1,1]:
		g.box(Vector3(0,4.345,s*.433),Vector3(.4,1.17,.414),RUBBER)
		for j in 3:
			g.rod(Vector3(0,4.724-j*.371,.633*s),Vector3(0,4.724-j*.371,.71*s),.13,DARK)
			if j==0:
				e.rod(Vector3(0,4.724,.708*s),Vector3(0,4.724,.743*s),.112,SIGNAL)
	if index==0 or index==3:
		g.box(Vector3(.508,3.238,.107),Vector3(2.182,.715,.138),BONE)
		g.box(Vector3(.508,3.238,.107),Vector3(2.109,.644,.16),Color("136165"))
		sign_text("南 桥 路",Vector3(.508,3.256,.215),.383,BONE,true)
	place(Vector3.ZERO)

func _tree(base: Vector3) -> void:
	var bark := Color("403f3d")
	var lean := Vector3(rng.randf_range(-.55,.6),3.131,rng.randf_range(-.58,.42))
	var top := base+lean
	g.rod(base,top,.216,bark,7,.148)
	for i in range(7):
		var a := top-lean*rng.randf_range(0,.334)
		var b := a+Vector3(rng.randf_range(-1.637,1.637),rng.randf_range(1.17,3.598),rng.randf_range(-1.593,1.593))
		g.rod(a,b,.098,bark,6,.035)
		for k in range(4):
			var f := b.lerp(a,k*.179)
			var end := f+Vector3(rng.randf_range(-1.29,1.26),rng.randf_range(.626,1.931),rng.randf_range(-.968,.994))
			g.rod(f,end,.048,bark,5,.008)
			if rng.randf()<.33:
				var leaves := Color("5e5843") if i%2==0 else Color("4c5446")
				g.ellipsoid(end,Vector3(.917,.515,1.101)*rng.randf_range(.57,1.008),leaves.darkened(rng.randf_range(0,.29)),6,3)

func _scatter(p: Vector3, count: int) -> void:
	for i in count:
		var f := p+Vector3(rng.randfn(0,.493),.03,rng.randfn(0,.41))
		var scale := rng.randf_range(.026,.183)
		var axes := Basis.from_euler(Vector3(.177,rng.randf_range(-PI,PI),rng.randf_range(-.34,.35)))
		g.box(f,Vector3(scale,.73*scale,scale*1.761),STONE[rng.randi()%4],axes)

func _weeds(p: Vector3, count: int) -> void:
	for i in count:
		var tip := p+Vector3(rng.randf_range(-.73,.67),rng.randf_range(.116,.651),rng.randf_range(-.657,.681))
		var color := Color("787035").lightened(rng.randf_range(-.22,.173))
		var stem := p.lerp(tip,.66)
		stem.y = 0
		var axis := Basis(Vector3.UP,rng.randf_range(0,PI)).x*.062
		g.tri(stem-axis,stem+axis,tip,color)
		g.tri(stem+axis,stem-axis,tip,color)

func _vent(p: Vector3) -> void:
	g.box(p,Vector3(.58,.02,1.076),IRON)
	for i in 8:
		g.box(p+Vector3(0,.014,i*.123-.428),Vector3(.45,.009,.078),RUBBER)

func _blood(p: Vector3) -> void:
	for i in range(18):
		var point := p+Vector3(rng.randfn(0,.239),i*.00026,rng.randfn(0,.438))
		var r := rng.randf_range(.022,.173)
		g.rod(point,point+Vector3.UP*.002,r,Color("58252a").darkened(rng.randf_range(0,.26)),7)

func _cone(p: Vector3) -> void:
	g.box(p+Vector3.UP*.046,Vector3(.411,.078,.411),RUBBER,Basis(Vector3.UP,.54))
	g.rod(p+Vector3.UP*.071,p+Vector3.UP*.596,.161,Color("ec5c1c"),8,.041)
	g.rod(p+Vector3.UP*.32,p+Vector3.UP*.436,.111,BONE,8,.083)

func _crack(from: Vector3) -> void:
	var heading := Basis(Vector3.UP,rng.randf_range(0,TAU)).x
	var last := from
	for i in 8:
		var to := last+heading*rng.randf_range(.101,.531)+heading.cross(Vector3.UP)*rng.randf_range(-.221,.221)
		g.beam(last,to,.023,.013,Color("182229"))
		if i%3==0:
			g.beam(last,last+heading*.224+heading.cross(Vector3.UP)*.259,.011,.013,DARK)
		last = to

func _flare(p: Vector3) -> void:
	var tip := p+Vector3(.291,.038,.123)
	g.rod(p+Vector3.UP*.037,tip,.035,Color("9b2418"))
	e.rod(tip,tip+Vector3(.07,.011,.034),.047,Color("ff7343"))
	pool(tip+Vector3.UP*.181,Color("ff3413"),2.324,3.728)
