extends "res://ui/ink.gd"

const Battle := preload("res://core/battle.gd")
const Survivor := preload("res://combat/survivor.gd")
const SurvivalHUD := preload("res://ui/survival_hud.gd")
var mission := SurvivalHUD.new()
var battle: Battle
var player: Survivor
var note := ""
var note_time := 0.0
var note_life := 0.0
var wave_card := 0.0

func _ready() -> void:
	super()
	add_child(mission)
	mission.hide()

func attach(session: Battle) -> void:
	mission.bind(session.run)
	battle = session
	player = session.player
	battle.contact.connect(_contact)
	battle.wave_start.connect(_new_wave)
	note_time = 0
	wave_card = 2.37
	visible = true
	queue_redraw()

func _process(dt: float) -> void:
	if visible:
		note_time -= dt
		wave_card -= dt
		queue_redraw()

func _new_wave(_index: int) -> void:
	wave_card = 2.09

func _contact(_p: Vector3,_n: Vector3,flesh: bool,head: bool,kill: bool,melee: bool) -> void:
	if flesh and kill:
		note = "爆头击杀" if head else ("近战击杀" if melee else "击杀")
		note_life = .98
		note_time = note_life

func _draw() -> void:
	if not visible or not is_instance_valid(battle):
		return
	canvas()
	_edges()
	if not battle.run:
		_objective()
	_compass()
	_status()
	_weapon()
	_reticle()
	if not battle.run:
		_notice()

func _edges() -> void:
	gradient(Rect2(0,0,width,121),Color("040a11b3"),Color("040a1100"),true)
	gradient(Rect2(0,height-169,width,169),Color("04090c00"),Color("04090cc9"),true)
	if player.hurt>.01 or player.health<=32:
		var opacity := player.hurt*.46+(.075+.049*sin(battle.seconds*4) if player.health<=32 else 0.0)
		var c := Color(.93,.085,.017,opacity)
		var t := Color(c,0)
		gradient(Rect2(0,0,width,176),c,t,true)
		gradient(Rect2(0,height-176,width,176),t,c,true)
		gradient(Rect2(0,0,216,height),c,t)
		gradient(Rect2(width-216,0,216,height),t,c)
		if player.hurt>.04:
			var source := player.to_local(player.damage_from)
			var bearing := atan2(source.x,-source.z)-PI/2
			draw_arc(center,111,bearing-.469,bearing+.469,31,Color(RED,player.hurt),6,true)

func _objective() -> void:
	var p := battle.waves
	var x := 48.0
	var y := 47.0
	gradient(Rect2(x-14,y-18,330,87),Color("071119c8"),Color("07111900"))
	rect(x-14,y-18,4,83,ORANGE)
	icon("shield",x+17,y+8,32,ORANGE)
	label("南桥封锁线",x+45,y+6,24,PAPER,heavy,LEFT,true)
	label("波次",x+4,y+43,19,MUTED,heavy,LEFT,true)
	number("%02d"%(p.index+1),x+55,y+42,29,WHITE,LEFT,true)
	number("/ 03",x+86,y+44,21,MUTED,LEFT,true)
	rect(x+134,y+33,1.5,20,Color(MUTED,.52))
	label("剩余",x+151,y+43,19,MUTED,heavy,LEFT,true)
	number("%02d"%p.remaining(),x+203,y+41,29,HOT,LEFT,true)
	var right := width-46
	var time := int(battle.seconds)
	number("%02d:%02d"%[time/60,time%60],right,51,30,PAPER,RIGHT,true)
	icon("clock",right-84,52,22,MUTED)
	rect(right-115,40,1.5,24,Color(MUTED,.51))
	number("%02d"%battle.kills,right-142,51,30,PAPER,RIGHT,true)
	icon("skull",right-188,51,24,ORANGE)

func _compass() -> void:
	var azimuth := wrapf(-rad_to_deg(player.rotation.y),0,360)
	var middle := center.x
	var y := 43.0
	var range_width := 252.0
	for tick in range(-7,8):
		var degrees := (floori(azimuth/10.0)+tick)*10
		var delta := (degrees-azimuth)*4.35
		if absf(delta)>range_width:
			continue
		var fade := 1.0-smoothstep(160,range_width,absf(delta))
		var normalized := posmod(degrees,360)
		if normalized%90==0:
			var cardinal: String = ["北","东","南","西"][int(normalized/90)]
			label(cardinal,middle+delta,y-15,19,Color(PAPER,fade),heavy,CENTER,true)
		elif normalized%30==0:
			number(str(normalized),middle+delta,y-14,17,Color(MUTED,fade),CENTER,true)
		var tall := normalized%30==0
		rect(middle+delta-1,y,2,12 if tall else 6,Color(WHITE,fade*(.91 if tall else .52)))
	poly([middle-6,y+23,middle,y+15,middle+6,y+23],ORANGE)
	for foe in battle.enemies:
		if foe.dead:
			continue
		var rel := player.to_local(foe.position)
		var distance := rel.length()
		var x := rad_to_deg(atan2(rel.x,-rel.z))
		var tone := RED if distance<6.4 else HOT
		if absf(x)<57.0:
			var a := middle+x*4.35
			poly([a-5,y+5,a,y-1,a+5,y+5,a,y+11],tone)
		elif distance<12.8 or (not battle.run and battle.waves.remaining()<=2 and battle.waves.sent==battle.waves.COUNTS[battle.waves.index]):
			var radian := deg_to_rad(x)
			var r := (center+Vector2(sin(radian),-cos(radian))*176.0)
			draw_set_transform(r,radian)
			poly([-10,6,0,-4,10,6,0,2],Color(tone,.53 if distance>6.4 else .97))
			draw_set_transform(Vector2.ZERO)

func _status() -> void:
	var x := 48.0
	var y := height-75.0
	var hp := player.health
	var tint := RED if hp<=32 else MINT
	gradient(Rect2(x-15,y-52,341,93),Color("071119ce"),Color("07111900"))
	icon("heart",x+17,y-8,30,tint)
	number(str(hp),x+48,y-13,54,tint if hp<=32 else WHITE,LEFT,true)
	var offset := x+52+DIGITS.get_string_size(str(hp),LEFT,-1,54).x
	number("/ %d"%player.max_health,offset+3,y-5,23,MUTED,LEFT,true)
	if player.crouching or player.sprinting:
		label("蹲伏" if player.crouching else "疾跑",x+255,y-5,18,MUTED,heavy,RIGHT,true)
	for i in 10:
		rect(x+i*26,y+23,22.7,9,Color("b3dbdc46"))
		rect(x+i*26,y+23,22.7*clampf(float(hp)*10/player.max_health-i,0,1),9,tint)

func _weapon() -> void:
	var s := player.equipped
	var w := player.weapon
	var ammo := player.ammo[s]
	var low := ammo<=int(w.capacity*.24)
	var right := width-47
	var y := height-72
	var c := HOT if low else WHITE
	gradient(Rect2(right-345,y-93,361,136),Color("04111900"),Color("040e16de"))
	weapon_icon(s,right-278,y-27,1.065,PAPER)
	var ammo_size := number("%02d"%ammo,right-67,y-18,72,c,RIGHT,true)
	number("/",right-58,y-10,37,DIM)
	number("%03d"%player.stock[s],right,y-7,30,MUTED,RIGHT,true)
	var end := right-67-ammo_size
	if player.reload_left>0:
		rect(end,y+21,right-end,6,Color("effaff40"))
		rect(end,y+21,(right-end)*player.reload_progress,6,HOT)
	else:
		var step := (right-end)/w.capacity
		for k in w.capacity:
			rect(end+k*step,y+21,maxf(1.4,step-1.6),7,(HOT if low else ORANGE) if k<ammo else Color("e5edf045"))
	number(w.short_name,right-275,y+18,23,HOT)
	label("全自动" if w.automatic else "半自动",right-223,y+18,17,MUTED,heavy)
	var tier := player.weapon_tier[s]
	var title := w.title+"  +%d"%tier if tier>0 else w.title
	label(title,right,y-72,19,PAPER,heavy,RIGHT,true)
	var key_x := right-(150 if tier>0 else 113)
	keycap(str(s+1),key_x,y-72,26,false,16)
	if player.mods[s]!="standard":
		var accent := MINT if player.mods[s]=="suppressor" else HOT
		label(player.muzzle.title,key_x-15,y-72,18,accent,heavy,RIGHT,true)

func _reticle() -> void:
	var cx := center.x
	var cy := center.y
	if player.aim<.98 and player.reload_left<=0 and player.bash_left==0 and player.swap_left==0:
		var alpha := (1-player.aim)
		var gap := clampf(6+player.dispersion()*height*.6,7,47)
		for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
			var a: Vector2 = center+v*gap
			var b: Vector2 = center+v*(gap+8)
			draw_line(a,b,Color(BLACK,alpha*.78),4.5,true)
			draw_line(a,b,Color(WHITE,alpha),2.3,true)
		draw_circle(center,2.35,Color(BLACK,alpha*.8),true,-1,true)
		draw_circle(center,1.53,Color(WHITE,alpha),true,-1,true)
	if player.last_hit<.21:
		var a := 1.0-smoothstep(.073,.21,player.last_hit)
		var color := ORANGE if player.hit_kill else (HOT if player.hit_head else WHITE)
		for i in 4:
			var v := Vector2.RIGHT.rotated(PI*.25+i*PI*.5)
			var inner := center+v*10
			var outer := center+v*(23 if player.hit_kill else 19)
			draw_line(inner,outer,Color(BLACK,a*.83),5.5,true)
			draw_line(inner,outer,Color(color,a),3,true)
	if note_time>0:
		var opacity := smoothstep(0,.27,note_time)
		var y := cy-46+note_time*12
		var c := Color(HOT if note=="爆头击杀" else PAPER,opacity)
		label(note,cx+45,y,19,c,heavy,LEFT,true)
	if player.reload_left>0:
		draw_arc(center,24,0,TAU,48,Color(WHITE,.27),2,true)
		draw_arc(center,24,-PI*.5,-PI*.5+TAU*player.reload_progress,52,HOT,3.5,true)
		label("装填中",cx,cy+52,18,PAPER,heavy,CENTER,true)
	elif player.ammo[player.equipped]<=int(player.weapon.capacity*.20) and player.swap_left==0:
		var stock := player.stock[player.equipped]
		var text := "R  换弹" if stock>0 else ("Q  切换武器" if player.stock[1-player.equipped]+player.ammo[1-player.equipped]>0 else "V  枪托近战")
		label(text,cx,cy+64,21,HOT,heavy,CENTER,true)

func _notice() -> void:
	var waves := battle.waves
	var cx := center.x
	if waves.rest>0:
		cut_panel(cx-211,89,422,65,SHADE,11)
		rect(cx-211,89,5,65,MINT)
		label("本轮肃清",cx-184,121,23,MINT,heavy)
		label("下一波",cx-68,121,19,PAPER)
		number("%d"%ceili(waves.rest),cx+2,120,28,WHITE)
		keycap("F",cx+50,121,29,false,17)
		label("提前开始",cx+91,121,19,PAPER)
	elif wave_card>0:
		var opacity := smoothstep(0,.53,wave_card)
		var x := cx-146
		gradient(Rect2(x,93,146,57),Color(COAL,0),Color(COAL,.91*opacity))
		gradient(Rect2(cx,93,146,57),Color(COAL,.91*opacity),Color(COAL,0))
		label("第 %d 波来袭"%(waves.index+1) if waves.index<2 else "最后一波",cx,120,27,Color(PAPER,opacity),heavy,CENTER,true)
	if battle.seconds<10.8 and waves.rest<=0 and player.aim<.1 and player.hurt<=0:
		var y := height-55
		gradient(Rect2(cx-352,y-28,120,56),Color(COAL,0),Color(COAL,.72))
		rect(cx-232,y-28,464,56,Color(COAL,.72))
		gradient(Rect2(cx+232,y-28,120,56),Color(COAL,.72),Color(COAL,0))
		label("左键射击     右键瞄准     R  换弹     Q  切枪     V  近战",cx,y,19,WHITE,heavy,CENTER,true)
