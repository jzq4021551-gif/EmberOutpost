extends "res://ui/ink.gd"

const Pack := preload("res://survival/pack.gd")
signal choose(option: String)
signal adjust(setting: String, step: int)
signal hover_sound
const ROWS := ["sensitivity","volume","motion","fullscreen","performance"]
const NAMES := ["鼠标灵敏度","主音量","镜头晃动","全屏显示","画面模式"]
const KEYS := [
	["W A S D","移动"],["SHIFT","疾跑"],["SPACE","跳跃"],["CTRL / C","按住蹲伏"],
	["鼠标左键","射击"],["鼠标右键","按住瞄准"],["R","换弹"],["V","枪托近战"],
	["1 / 2","手枪 / 步枪"],["Q / 滚轮","切换武器"],["F","提前迎击"],["ESC","暂停 / 继续"],
	["E","搜索 / 撤离"],["TAB","背包 / 地图"],["H","医疗包"],["G","食用罐头"]
]
var state := "title"
var options := false
var selected := 0
var buttons: Array = []
var settings: Dictionary
var summary: Dictionary
var elapsed := 0.0
var mouse_position := Vector2(-1,-1)
var hero_x := 0.0
var top := 0.0
var panel_x := 0.0
var panel_y := 0.0

func show_state(page: String, stats: Dictionary={}) -> void:
	state = page
	visible = page!="playing"
	options = false
	selected = 0
	summary = stats
	elapsed = 0.0
	match page:
		"title":
			buttons = [["survival","南桥撤离"],["lab","实验室突袭"],["start","三波防守"],["shelter","避难所"],["settings","操作与设置"],["exit","退出游戏"]]
		"paused":
			buttons = [["resume","继续战斗"],["settings","操作与设置"],["again","重新开始"],["menu","返回标题"]]
		"won","lost":
			buttons = [["again","再战一局"],["menu","返回标题"]]
			if summary.has("run"):
				buttons.push_front(["shelter","返回避难所"])
		_:
			buttons = []
	_layout()
	queue_redraw()

func _process(dt: float) -> void:
	if visible:
		elapsed += dt
		if elapsed<.53:
			queue_redraw()

func _layout() -> void:
	canvas()
	hero_x = maxf(96.0,width*.078)
	top = (height-900.0)*.5
	panel_x = center.x-586
	panel_y = center.y-335

func _button(i: int) -> Rect2:
	if state=="title":
		return Rect2(hero_x,top+434+i*64,404,55)
	var y := 367.0 if state=="paused" else 543.0
	return Rect2(hero_x,top+y+i*84,404,69 if i==0 else 66)

func _option_hit(i: int) -> Rect2:
	if i==ROWS.size():
		return Rect2(panel_x+55,panel_y+551,239,60)
	return Rect2(panel_x+48,panel_y+127+i*70,443,63)

func _which(p: Vector2) -> int:
	for i in (ROWS.size()+1 if options else buttons.size()):
		if (_option_hit(i) if options else _button(i)).has_point(p):
			return i
	return -1

func back() -> void:
	if options:
		options = false
		selected = 4 if state=="title" else 1
		choose.emit("return")
	elif state=="paused":
		choose.emit("resume")
	elif state in ["lost","won"]:
		choose.emit("menu")
	queue_redraw()

func _select(i: int, step := 1) -> void:
	if i<0:
		return
	if options:
		if i==ROWS.size():
			back()
		else:
			adjust.emit(ROWS[i],step)
	elif i<buttons.size():
		var key: String = buttons[i][0]
		if key=="settings":
			options = true
			selected = 0
		choose.emit(key)
	queue_redraw()

func perform(event: InputEvent) -> void:
	if not visible:
		return
	# A click may have changed screens before the button is released. Do not
	# let that release move the keyboard selection on the newly opened page.
	if event is InputEventMouseButton and not event.pressed:
		return
	_layout()
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		mouse_position = event.position
		var over := _which(mouse_position)
		if over>=0 and selected!=over:
			selected = over
			hover_sound.emit()
		if event is InputEventMouseButton and event.pressed:
			if event.button_index==MOUSE_BUTTON_LEFT:
				var step := -1 if mouse_position.x<panel_x+361 else 1
				_select(over,step)
			if options and over>=0 and over<ROWS.size() and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				_select(over,1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
		queue_redraw()
	if event is InputEventKey and event.pressed:
		var count := ROWS.size()+1 if options else buttons.size()
		match event.keycode:
			KEY_W,KEY_UP:
				selected = posmod(selected-1,count)
				hover_sound.emit()
			KEY_S,KEY_DOWN:
				selected = posmod(selected+1,count)
				hover_sound.emit()
			KEY_LEFT,KEY_A:
				if options and selected<ROWS.size():
					_select(selected,-1)
			KEY_RIGHT,KEY_D:
				if options and selected<ROWS.size():
					_select(selected,1)
			KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:
				if not event.echo:
					_select(selected)
			KEY_ESCAPE:
				if not event.echo:
					back()
		queue_redraw()

func _draw() -> void:
	_layout()
	if options:
		_options()
		return
	if state=="title":
		_title()
	elif state in ["paused","lost","won"]:
		_overlay()
	else:
		return
	for i in buttons.size():
		_draw_button(i)
	_footer()
	if elapsed<.31:
		rect(0,0,width,height,Color(BLACK,.34*(1.0-smoothstep(0,.31,elapsed))))

func _title() -> void:
	var x := hero_x
	var y := top
	gradient(Rect2(0,0,width*.54,height),Color("050c12f5"),Color("07131a00"))
	gradient(Rect2(0,0,width*.685,height),Color("08121adc"),Color("09151a00"))
	gradient(Rect2(0,height-266,width,266),Color("070e1500"),Color("070d14b5"),true)
	mark(x,y+166,40,ORANGE)
	label("EMBER OUTPOST",x+59,y+185,28,ORANGE,english)
	var title_pos := Vector2(x-5,y+292)
	draw_set_transform_matrix(Transform2D(Vector2(1,0),Vector2(-.115,1),title_pos))
	label("余烬防线",0,0,118,PAPER,display,LEFT,true)
	draw_set_transform(Vector2.ZERO)
	rect(x,y+375,457,1.5,Color(MUTED,.33))
	icon("pin",x+12,y+409,22,ORANGE)
	label("地下实验室" if selected==1 else "南桥封锁线",x+35,y+408,22,PAPER,heavy)
	rect(x+165,y+398,1.5,22,Color(MUTED,.43))
	var hint := "搜索补给，撤至北门"
	if selected==1:
		hint = "高危区域，击杀巨型变异体"
	elif selected==2:
		hint = "抵御三波感染者"
	elif selected==3:
		hint = "建设设施，强化装备"
	label(hint,x+187,y+409,20,MUTED,normal)
	if summary.get("notice",""):
		label(summary.notice,x+350,height-51,18,HOT,heavy,LEFT,true)

func _overlay() -> void:
	var x := hero_x
	var y := top
	rect(0,0,width,height,Color("04101a80"))
	gradient(Rect2(0,0,width*.678,height),Color("030a11f5"),Color("060f1900"))
	gradient(Rect2(0,height-268,width,268),Color("090e1300"),Color("030910b3"),true)
	var victory := state=="won"
	var paused := state=="paused"
	var theme_color := ORANGE if paused else (MINT if victory else RED)
	mark(x,y+121,35,theme_color)
	label("地下实验室" if summary.has("run") and summary.run.lab else "南桥封锁线",x+51,y+139,24,PAPER,heavy)
	var headline := "防守成功" if victory else "防线失守"
	if summary.has("run"):
		headline = "撤离成功" if victory else "行动失败"
	label("战斗暂停" if paused else headline,x-3,y+232,78,PAPER,display)
	if paused:
		var progress := "已搜索 %d 箱"%summary.run.searched if summary.has("run") else "第 %d 波"%summary.wave
		label(progress+"    /    已击杀 %d 名感染者"%summary.kills,x,y+307,22,MUTED)
		return
	var description := "三波进攻已全部肃清。" if victory else "在第 %d 波进攻中倒下。"%summary.wave
	if summary.has("run"):
		description = "已搜索 %d 箱    /    遭遇 %d 次尸潮"%[summary.run.searched,summary.run.waves]
		_salvage(summary.run, victory)
	label(description,x,y+309,23,theme_color,heavy)
	rect(x,y+359,496,1.4,Color(MUTED,.35))
	var t := int(summary.time)
	var values := [str(summary.kills),str(summary.heads),"%d%%"%summary.accuracy,"%02d:%02d"%[t/60,t%60]]
	for i in 4:
		var at := x+i*128
		label(["击杀","爆头","命中率","用时"][i],at,y+397,20,MUTED)
		number(values[i],at,y+449,46,PAPER)
	rect(x,y+492,496,1.4,Color(MUTED,.35))

func _salvage(data: Dictionary, victory: bool) -> void:
	var x := width-hero_x-425
	var y := top+170
	cut_panel(x,y,425,526,Color("081620ed"),23)
	rect(x,y,425,4,MINT if victory else RED)
	icon("box",x+43,y+54,31,HOT)
	label("带回物资" if victory else "回收物资",x+74,y+52,26,PAPER,heavy)
	label("带回" if victory else "回收 / 原有",x+391,y+54,18,MUTED,normal,RIGHT)
	var at := y+119
	for id: String in Pack.MASS:
		var qty: int = data.cargo[id]
		var tint := PAPER if qty>0 else DIM
		rect(x+30,at-26,365,1,FAINT)
		icon(id,x+47,at,25,HOT if qty else DIM)
		label(Pack.LABELS[id],x+81,at,21,tint)
		number(str(qty) if victory else "%d / %d"%[qty,data.original[id]],x+391,at,28,tint,RIGHT)
		at += 50
	rect(x+30,at-24,365,1,FAINT)
	label("物资价值",x+32,y+441,21,PAPER,heavy)
	number(str(data.value),x+391,y+439,38,MINT,RIGHT)
	label("物资已全部入库" if victory else "扣除配给医疗包后，各类保留一半",x+32,y+487,18,MUTED)
	var earned := "经验 +%d    /    可用技能点 %d"%[summary.xp,summary.points]
	label(earned,x,y+566,23,MINT,heavy,LEFT,true)
	var task: String = "支线   "+data.optional
	if data.contract_bonus>0:
		task += "   +%d"%data.contract_bonus
	if data.zone_bonus>0:
		task += "     高危区 +%d"%data.zone_bonus
	label(task,x,y+608,18,PAPER,normal,LEFT,true)
	if summary.notice:
		label(summary.notice,x,y+643,18,HOT,heavy,LEFT,true)

func _draw_button(i: int) -> void:
	var box := _button(i)
	var x := box.position.x
	var y := box.position.y
	var w := box.size.x
	var h := box.size.y
	var at := y+h*.5
	var active := i==selected
	var color := COAL if active else PAPER
	var code: String = buttons[i][0]
	cut_panel(x,y,w,h,ORANGE if active else Color("0e202ae8"))
	if active:
		rect(x,y,4,h,HOT)
		for j in 5:
			line(x+w-154+j*8,y+h-3,x+w-122+j*8,y+1,Color("fcb88044"),3)
		var key := "ESC" if code=="resume" else "ENTER"
		keycap(key,x+w-88,at,62,true,18)
	else:
		rect(x,y,3,h,Color("7f999d78"))
		rect(x+3,y,w-3,1,Color("a9d4cf2b"))
	var symbol: String = {"lab":"sample","shelter":"shield"}.get(code,code)
	icon(symbol,x+35,at,25,color if active else MUTED)
	if code=="lab":
		label("高危",x+282,at,17,COAL if active else HOT,heavy,RIGHT)
	label(buttons[i][1],x+72,at-1,26 if active else 24,color,heavy)
	if code=="shelter" and state=="title" and summary.get("points",0)>0:
		label("%d 技能点"%summary.points,x+288,at,18,color if active else MINT,heavy,RIGHT)

func _footer() -> void:
	var x := hero_x
	var y := height-51
	keycap("F11",x,y,46,false,16)
	label("全屏",x+59,y,18,MUTED)
	if state=="title":
		rect(x+120,y-9,1,19,Color(MUTED,.47))
		label("单人模式",x+143,y,18,MUTED)
		number("v"+str(ProjectSettings.get_setting("application/config/version")),x+232,y+1,20,MUTED)
	else:
		keycap("ESC",x+132,y,49,false,16)
		label("继续" if state=="paused" else "返回标题",x+194,y,18,MUTED)

func _options() -> void:
	var x := panel_x
	var y := panel_y
	rect(0,0,width,height,Color("03090fd9"))
	cut_panel(x,y,1172,670,Color("0c1b24fc"),25)
	rect(x,y,1172,4,ORANGE)
	icon("settings",x+75,y+66,33,ORANGE)
	label("操作与设置",x+114,y+65,34,PAPER,heavy)
	rect(x+52,y+113,1066,1.1,FAINT)
	rect(x+529,y+154,1.2,440,FAINT)
	for i in ROWS.size():
		var box := _option_hit(i)
		var at := box.get_center().y
		var hot := i==selected
		var id: String = ROWS[i]
		var value := "开启" if settings.fullscreen else "关闭"
		if id=="performance":
			value = "流畅" if settings.performance else "精细"
		elif id!="fullscreen":
			value = "%d%%"%roundi(settings[id]*100)
		if hot:
			rect(box.position.x,box.position.y,443,box.size.y,Color("233846"))
			rect(box.position.x,box.position.y,3,box.size.y,ORANGE)
		label(NAMES[i],x+69,at,22,PAPER,heavy)
		icon("left",x+265,at,20,ORANGE if hot else MUTED)
		icon("right",x+458,at,20,ORANGE if hot else MUTED)
		label(value,x+359,at,23,HOT if hot else PAPER,heavy,CENTER)
	var hint := "流畅模式降低阴影与抗锯齿开销" if selected==4 else "点击左右箭头或滚动鼠标滚轮调整"
	label(hint,x+55,y+505,18,MUTED)
	for i in KEYS.size():
		var a := x+562+floori(i/8.0)*284
		var b := y+170+(i%8)*59
		keycap(KEYS[i][0],a,b,112,false,18)
		label(KEYS[i][1],a+130,b,19,PAPER)
	var back_box := _option_hit(ROWS.size())
	var chosen := selected==ROWS.size()
	cut_panel(back_box.position.x,back_box.position.y,239,60,ORANGE if chosen else Color("213542"))
	keycap("ESC",x+77,y+581,49,chosen,17)
	label("返回",x+155,y+581,22,COAL if chosen else WHITE,heavy)
