extends "res://world/scenery.gd"

## Footprints are supplied by the map. Replacing an asset preserves its collision.
func build(items: Array) -> void:
	for row in items:
		var size := Vector3(row[2],row[4],row[3])
		var pos := Vector3(row[0],0,row[1])
		nav.block(pos+Vector3.UP*size.y*.5,size)
		var style: String = row[5]
		place(pos,PI/2 if style=="wreck" else 0.0)
		match style:
			"barrier": _divider(size.x)
			"box": _supplies(Vector3.ZERO,size,0)
			"crates":
				_supplies(Vector3(-size.x*.22,0,0),Vector3(size.x*.535,size.y*.55,size.z*.91),0)
				_supplies(Vector3(-size.x*.22,size.y*.55,.12),Vector3(size.x*.487,size.y*.45,size.z*.83),2)
				_supplies(Vector3(size.x*.27,0,.035),Vector3(size.x*.41,size.y*.81,size.z*.91),1)
			"cargo": _container(size)
			"car","wreck": _sedan(style=="wreck")
			"bus","van": _coach(size,style=="bus")
	flush("RoadCover")

func _divider(width: float) -> void:
	var concrete := Color("8e9491")
	g.box(Vector3(0,.174,0),Vector3(width,.348,.864),concrete.darkened(.1))
	g.box(Vector3(0,.708,0),Vector3(width, .72,.443),concrete)
	for s in [-1,1]:
		g.box(Vector3(0,.399,.291*s),Vector3(width,.377,.23),concrete,Basis(Vector3.RIGHT,-s*.51))
		g.box(Vector3(s*(width/2-.29),.075,0),Vector3(.349,.157,.89),DARK)
		g.rod(Vector3(s*(width/2-.43),1.035,-.091),Vector3(s*(width/2-.43),1.142,-.091),.021,IRON)
		var old := g.frame
		g.frame = old*Transform3D(Basis(Vector3.UP,PI if s==-1 else 0.0),Vector3.ZERO)
		hazard(Vector3(0,.774,.238),width-.138,.399,Color("e29b34"))
		for i in range(13):
			g.box(Vector3(rng.randf_range(-.47,.47)*width,rng.randf_range(.084,.297),.434),Vector3(rng.randf_range(.025,.134),rng.randf_range(.018,.052),.009),Color("5b6261"))
		for i in [-1,1]:
			g.box(Vector3(i*(width/2-.26),.792,.273),Vector3(.173,.129,.029),BONE)
		g.frame = old
	for k in 8:
		g.box(Vector3(rng.randf_range(-.43,.43)*width,1.069,rng.randf_range(-.145,.145)),Vector3(rng.randf_range(.025,.18),.01,.069),MUTE)

func _supplies(bottom: Vector3, size: Vector3, paint: int) -> void:
	var center := bottom+Vector3.UP*size.y*.5
	var wood: Color = [Color("896345"),Color("36565b"),Color("85744a")][paint]
	g.box(center,size-Vector3(.037,.064,.037),wood)
	for s in [-1,1]:
		g.box(center+Vector3.UP*s*(size.y-.084)*.5,Vector3(size.x,.097,size.z),wood.lightened(.17))
		g.box(center+Vector3.RIGHT*size.x*.312*s,Vector3(.092,size.y+.017,size.z+.019),IRON)
		for k in [-1,1]:
			var edge := Vector3(s*(size.x-.011)*.5,0,k*(size.z-.023)*.5)
			g.box(center+edge,Vector3(.077,size.y,.077),wood.darkened(.39))
			g.box(center+edge+Vector3.UP*(size.y*.42),Vector3(.121,.151,.142),DARK)
		g.box(center+Vector3(0,0,s*size.z*.5),Vector3(size.x*.325,size.y*.33,.038),BONE)
		for i in 3:
			g.box(center+Vector3(.01,(i-1)*.046,s*(size.z*.5+.022)),Vector3(.157+i*.033,.025,.013),DARK)
		for j in 3:
			g.box(center+Vector3(size.x*.497*s,(j-1)*size.y*.237,0),Vector3(.03,.023,size.z-.07),wood.darkened(.21))
		g.box(center+Vector3(size.x*.499*s,0,0),Vector3(.08,.092,size.z*.89),wood.lightened(.138),Basis(Vector3.RIGHT,s*.294))

func _container(size: Vector3) -> void:
	var red := Color("a4442c")
	var inset := Color("702f23")
	g.box(Vector3.UP*size.y/2,size-Vector3(.136,.13,.163),red)
	for s in [-1,1]:
		for i in 17:
			g.box(Vector3(s*(size.x*.5-.069),size.y*.5,-size.z*.448+i*size.z*.056),Vector3(.094,size.y-.28,.138),inset)
		for k in [-1,1]:
			g.box(Vector3(s*(size.x*.5-.064),size.y*.5+k*(size.y*.5-.072),0),Vector3(.152,.145,size.z+.027),inset)
			g.box(Vector3(s*(size.x*.5-.073),size.y*.5,k*(size.z*.5-.075)),Vector3(.158,size.y,.169),inset)
			g.box(Vector3(s*.674,size.y*.5,k*(size.z*.5-.062)),Vector3(1.248,size.y-.27,.114),red.darkened(.13))
			for j in [-1,1]:
				g.rod(Vector3(s*.669+j*.382,.24,k*size.z*.5),Vector3(s*.669+j*.382,size.y-.27,k*size.z*.5),.046,STEEL)
				g.box(Vector3(s*.669+j*.382,.826,k*(size.z*.5+.066)),Vector3(.35,.064,.061),IRON)
		for i in 4:
			g.box(Vector3(s*(size.x*.5+.018),.132,-2.504+i*1.662),Vector3(.044,.079,.433),BONE)
		var p := Vector3(s*(size.x*.5+.005),1.663,-1.672)
		g.box(p,Vector3(.057,1.171,2.367),Color("f1dbb4"))
		sign_text("物 资",p+Vector3(s*.045,0,0),.621,Color("872b1f"),false,false,s*PI/2)
	hazard(Vector3(0,.194,size.z*.5+.014),2.41,.227)
	sign_text("07",Vector3(-.61,1.959,size.z*.5+.034),.612,BONE,false,true)
	e.box(Vector3(-1.153,2.64,size.z*.5+.029),Vector3(.221,.128,.076),SIGNAL)
	pool(Vector3(-1.56,2.47,size.z*.5+.47),SIGNAL,.93,3.42)

func _wheel(p: Vector3, r: float, side: int) -> void:
	var axis := Vector3.RIGHT*side
	g.rod(p-axis*.213,p+axis*.105,r,RUBBER,12)
	g.rod(p+axis*.102,p+axis*.121,r*.65,Color("404245"),10)
	g.rod(p+axis*.12,p+axis*.139,r*.43,DARK,10)
	g.rod(p+axis*.135,p+axis*.158,r*.244,STEEL,8)
	for i in 5:
		var at := p+Vector3(0,cos(i*TAU/5),sin(i*TAU/5))*r*.483
		g.rod(at+axis*.118,at+axis*.133,r*.059,Color("9b8666"),5)

func _sedan(wreck: bool) -> void:
	var paint := Color("976843") if wreck else Color("53727b")
	var pane := Color("14252e")
	if wreck:
		paint = Color("765342")
	g.box(Vector3(0,.38,0),Vector3(1.787,.365,4.16),RUBBER)
	g.box(Vector3(0,.626,0),Vector3(1.977,.501,4.397),paint)
	g.box(Vector3(0,.83,-.041),Vector3(2.012,.12,4.436),paint.lightened(.15))
	g.box(Vector3(0,.92,1.545),Vector3(1.931,.114,1.265),paint,Basis(Vector3.RIGHT,.069 if not wreck else -.225))
	g.box(Vector3(0,.941,-1.776),Vector3(1.941,.187,.801),paint)
	g.box(Vector3(0,1.412,-.226),Vector3(1.635,.114,1.866),paint.darkened(.052))
	for s in [-1,1]:
		for z in [-1.39,1.39]:
			_wheel(Vector3(s*.934,.386,z),.387,s)
			g.box(Vector3(s*.966,.819,z),Vector3(.113,.117,1.035),paint.darkened(.09))
		g.box(Vector3(s*.939,1.071,.677),Vector3(.258,.118,.217),DARK)
		g.box(Vector3(s*.992,.653,.05),Vector3(.064,.351,.041),DARK)
		g.box(Vector3(s*.994,.812,.273),Vector3(.047,.047,.222),DARK)
		g.box(Vector3(s*1.003,.523,.021),Vector3(.055,.075,1.948),IRON)
		var near := Vector3(s*.967,.89,1.044)
		var far := Vector3(s*.967,.89,-1.526)
		var upper := Vector3(s*.801,1.399,.656)
		var upper2 := Vector3(s*.801,1.399,-1.113)
		if s==1:
			g.quad(near,far,upper2,upper,pane)
		else:
			g.quad(far,near,upper,upper2,pane)
		g.beam(near,upper,.076,.091,paint)
		g.beam(far,upper2,.154,.081,paint)
		g.beam(near.lerp(far,.471),upper.lerp(upper2,.471),.102,.057,paint)
		g.box(Vector3(0,.392,s*2.213),Vector3(2.071,.212,.161),IRON)
		g.box(Vector3(0,.62,s*2.203),Vector3(1.045,.211,.075),DARK)
		for k in [-1,1]:
			g.box(Vector3(k*.755,.711,s*2.207),Vector3(.406,.156,.078),BONE if s==1 else Color("872624"))
		g.box(Vector3(0,.395,s*2.305),Vector3(.54,.151,.039),Color("223a4f"))
	g.quad(Vector3(-.971,.887,1.052),Vector3(.971,.887,1.052),Vector3(.803,1.398,.66),Vector3(-.803,1.398,.66),GLASS)
	g.quad(Vector3(.972,.889,-1.526),Vector3(-.972,.889,-1.526),Vector3(-.803,1.398,-1.11),Vector3(.803,1.398,-1.11),pane)
	for i in 9:
		var angle := TAU*i/9
		var y := sin(angle)*rng.randf_range(.08,.221)
		var end := Vector3(.291+cos(angle)*rng.randf_range(.143,.31),1.113+y,.891-y*.765)
		g.beam(Vector3(.291,1.113,.891),end,.012,.016,STEEL)
	if not wreck:
		e.box(Vector3(-.757,.719,2.255),Vector3(.294,.098,.083),LEMON)
		pool(Vector3(-.737,.644,2.65),LEMON,1.43,4.66)
	else:
		g.box(Vector3(0,1.512,-.38),Vector3(1.116,.18,.243),DARK)
		e.box(Vector3(-.287,1.531,-.38),Vector3(.478,.14,.266),SIGNAL)

func _coach(sz: Vector3, bus: bool) -> void:
	var w := sz.x*.5
	var h := sz.y
	var length := sz.z*.5
	var base := Color("b99765") if bus else Color("b9bdaa")
	var band := Color("24656a") if bus else Color("922f2a")
	g.box(Vector3(0,.59,0),Vector3(sz.x-.27,.553,sz.z-.24),RUBBER)
	g.box(Vector3(0,h*.558,0),Vector3(sz.x-.141,h*.79,sz.z-.18),base)
	g.box(Vector3(0,h-.121,0),Vector3(sz.x-.06,.248,sz.z-.09),base.darkened(.05))
	g.box(Vector3(0,h+.09,-.417),Vector3(w,.199,1.859),IRON)
	for s in [-1,1]:
		g.box(Vector3(0,.46,s*(length-.037)),Vector3(sz.x-.064,.215,.16),DARK)
		g.box(Vector3(0,1.154,s*(length-.071)),Vector3(sz.x-.143,.291,.086),band)
		g.box(Vector3(s*(w-.063),1.154,0),Vector3(.082,.291,sz.z-.13),band)
		g.box(Vector3(s*(w-.041),.522,0),Vector3(.098,.157,sz.z-.218),IRON)
		for k in [-1,1]:
			_wheel(Vector3(s*(w-.135),.474,k*length*.643),.478,s)
			g.box(Vector3(s*(w-.327),.828,k*(length-.071)),Vector3(.394,.18,.135),BONE if k==1 else Color("913d32"))
			g.box(Vector3(s*(w-.143),h*.523,k*(length-.135)),Vector3(.206,h*.82,.167),base.darkened(.14))
		var count := 6 if bus else 4
		for i in count:
			var z := (i-(count-1)*.5)*(sz.z-.39)/count
			var p := Vector3(s*(w-.065),h-.882,z)
			if bus or i==count-1:
				g.box(p,Vector3(.112,h*.374,(sz.z-.91)/count),DARK)
				g.box(p+Vector3(s*.045,.036,0),Vector3(.057,h*.31,(sz.z-1.414)/count),GLASS if i%3 else RUBBER)
				g.box(p+Vector3(s*.082,.209,0),Vector3(.048,.06,(sz.z-.927)/count),IRON)
			else:
				g.box(p,Vector3(.062,h*.31,(sz.z-1.414)/count),base.darkened(.083))
			g.box(Vector3(s*(w-.057),.803,z),Vector3(.055,.463,.034),DARK)
		if bus:
			for i in 3:
				g.box(Vector3(s*(w+.039),2.283+i*.19,1.662),Vector3(.077,.115,2.017),Color("826348"),Basis(Vector3.RIGHT,s*(.284*i-.38)))
		else:
			var p := Vector3(s*w,1.765,-.591)
			g.box(p,Vector3(.058,.786,.232),band)
			g.box(p,Vector3(.059,.232,.786),band)
		g.box(Vector3(s*(w+.037),h-.763,length-.362),Vector3(.222,.365,.204),DARK)
	g.box(Vector3(0,h-.841,length-.093),Vector3(sz.x-.327,h*.387,.206),GLASS)
	g.box(Vector3(0,h-.849,length+.031),Vector3(.082,h*.39,.089),DARK)
	for i in 2:
		g.beam(Vector3(-.801+i*1.005,h-1.301,length+.019),Vector3(-.221+i*1.005,h-.955,length+.045),.036,.036,RUBBER)
	g.box(Vector3(0,h-.18,length-.038),Vector3(sz.x-.368,.379,.162),DARK)
	g.box(Vector3(0,.773,length-.071),Vector3(w*.88,.322,.14),DARK)
	for i in 4:
		g.box(Vector3(0,.667+i*.072,length+.027),Vector3(w*.79,.024,.045),IRON)
	sign_text("停 运" if bus else "急 救",Vector3(0,h-.188,length+.064),.26,LEMON,true)
	for s in [-1,1]:
		g.box(Vector3(s*.533,h*.586,-length+.037),Vector3(w*.822,h*.723,.133),base.darkened(.127))
		g.box(Vector3(s*.533,h-.815,-length-.043),Vector3(w*.708,.73,.104),DARK)
		g.box(Vector3(s*.171,1.22,-length-.097),Vector3(.055,.338,.064),IRON)
	if not bus:
		e.box(Vector3(0,h+.071,length-.531),Vector3(.741,.18,.216),SIGNAL)
		pool(Vector3(0,h+.314,length-.425),SIGNAL,2.04,4.82)
