extends "res://ui/ink.gd"

## The shelter owns only presentation and selection. The profile validates
## spending, saves changes and supplies every number shown on this screen.
const Profile := preload("res://progression/profile.gd")
const Workshop := preload("res://progression/workshop.gd")
const Pack := preload("res://survival/pack.gd")
const Survivor := preload("res://combat/survivor.gd")
const PAGES := [Profile.FACILITIES,Profile.WEAPONS,Profile.SKILLS]
const HEADINGS := ["设施建设","枪械强化","技能训练"]
const SYMBOLS := {
	"bench":"parts","clinic":"med","store":"box","lab":"sample",
	"combat":"target","survival":"heart","tech":"chip"
}
const ROOMS := {"pistol":"bench","rifle":"bench","combat":"bench","survival":"clinic","tech":"lab"}

signal choose(option: String)
signal cue(key: String)
var profile: Profile
var workshop: Workshop
var section := 0
var selected := 0
var origin := Vector2.ZERO
var feedback := ""
var hover := -1
var id: String:
	get:
		return PAGES[section][selected]

func _ready() -> void:
	super()
	hide()
	resized.connect(_layout)

func open(data: Profile) -> void:
	profile = data
	section = 0
	selected = 0
	feedback = ""
	hover = -1
	show()
	workshop = Workshop.new()
	workshop.size = Vector2(648,396)
	_preview()
	add_child(workshop)
	_layout()
	queue_redraw()

func dismiss() -> void:
	hide()
	if workshop:
		remove_child(workshop)
		workshop.queue_free()
		workshop = null

func _layout() -> void:
	canvas()
	origin = (center-Vector2(688,397)).round()
	if workshop:
		workshop.position = origin+Vector2(680,196)
	queue_redraw()

func _preview() -> void:
	var room: String = ROOMS.get(id,id)
	workshop.display(room,profile.levels[room])

func _change(page: int, index: int) -> void:
	var category := posmod(page,PAGES.size())
	var row := posmod(index,PAGES[category].size())
	if section==category and selected==row:
		return
	section = category
	selected = row
	feedback = ""
	_preview()
	cue.emit("hover")
	queue_redraw()

func _purchase() -> void:
	if profile.upgrade(id):
		feedback = "%s已升至 %d 级"%[Profile.NAMES[id],profile.levels[id]]
		cue.emit("clear")
		_preview()
	else:
		feedback = profile.blocked(id)
		cue.emit("empty")
	queue_redraw()

func _change_mod() -> void:
	if section!=1:
		return
	if profile.cycle_mod(selected):
		feedback = "已装配"+Survivor.MODS[profile.mods[selected]].title if profile.mods[selected]!="standard" else "已恢复原装枪口"
		cue.emit("equip")
	else:
		feedback = "请先强化这把枪"
		cue.emit("empty")
	queue_redraw()

func _tab(i: int) -> Rect2:
	return Rect2(origin+Vector2(48+i*199,196),Vector2(192,55))

func _row(i: int) -> Rect2:
	return Rect2(origin+Vector2(48,266+i*82),Vector2(590,76))

func _button(i: int) -> Rect2:
	return Rect2(origin+Vector2([48,286,1102,890][i],686),Vector2([210,226,226,198][i],64))

func _hit(point: Vector2) -> int:
	if _button(3).has_point(point):
		return 24
	if section==1 and Rect2(origin+Vector2(48,442),Vector2(590,86)).has_point(point):
		return 23
	for i in 3:
		if _tab(i).has_point(point):
			return 10+i
		if _button(i).has_point(point):
			return 20+i
	for i in PAGES[section].size():
		if _row(i).has_point(point):
			return i
	return -1

func perform(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		hover = -1
		match event.keycode:
			KEY_ESCAPE:
				choose.emit("menu")
			KEY_SPACE:
				choose.emit("survival")
			KEY_L:
				choose.emit("lab")
			KEY_R:
				_change_mod()
			KEY_ENTER,KEY_KP_ENTER:
				_purchase()
			KEY_1,KEY_2,KEY_3:
				_change(event.keycode-KEY_1,0)
			KEY_TAB,KEY_RIGHT,KEY_D:
				_change(section+1,0)
			KEY_LEFT,KEY_A:
				_change(section-1,0)
			KEY_W,KEY_UP:
				_change(section,selected-1)
			KEY_S,KEY_DOWN:
				_change(section,selected+1)
		queue_redraw()
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		var over := _hit(event.position)
		if over!=hover:
			hover = over
			queue_redraw()
		if not (event is InputEventMouseButton and event.pressed):
			return
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_change(section,selected-1)
			MOUSE_BUTTON_WHEEL_DOWN:
				_change(section,selected+1)
			MOUSE_BUTTON_LEFT:
				match over:
					20: choose.emit("menu")
					21: _purchase()
					22: choose.emit("survival")
					23: _change_mod()
					24: choose.emit("lab")
					10,11,12: _change(over-10,0)
					0,1,2,3: _change(section,over)

func _draw() -> void:
	if not visible or not profile:
		return
	var x := origin.x
	var y := origin.y
	rect(0,0,width,height,Color("030910b8"))
	cut_panel(x,y,1376,794,Color("0a1821fc"),28)
	rect(x,y,1376,4,ORANGE)
	mark(x+48,y+34,40,ORANGE)
	label("南桥避难所",x+106,y+52,35,PAPER,display)
	label("成功撤离 %d 次    /    出勤 %d 次"%[profile.wins,profile.runs],x+355,y+55,20,MUTED,normal)
	var progress := profile.xp%Profile.XP_PER_POINT
	label("下个技能点",x+808,y+46,19,MUTED)
	number("%d / %d"%[progress,Profile.XP_PER_POINT],x+1074,y+45,27,PAPER,RIGHT)
	rect(x+808,y+69,266,5,FAINT)
	rect(x+808,y+69,266*float(progress)/Profile.XP_PER_POINT,5,MINT)
	rect(x+1120,y+36,1,39,FAINT)
	label("技能点",x+1168,y+54,21,MUTED)
	number(str(profile.points),x+1325,y+52,41,HOT,RIGHT)
	_stash(x,y)
	_choices(x,y)
	_details(x,y)
	_actions(x,y)

func _stash(x: float, y: float) -> void:
	rect(x+48,y+103,1280,64,Color("122832"))
	var price := profile.cost(id)
	for i in Pack.MASS.size():
		var item: String = Pack.MASS.keys()[i]
		var left := x+48+i*213
		var required := price.has(item)
		if i:
			rect(left,y+119,1,32,FAINT)
		icon(item,left+28,y+135,24,HOT if required else MUTED)
		label(Pack.LABELS[item],left+51,y+134,19,PAPER if required else MUTED)
		number(str(profile.stash[item]),left+192,y+133,30,PAPER if profile.stash[item] else DIM,RIGHT)
		if required:
			rect(left+6,y+164,201,3,MINT if profile.stash[item]>=price[item] else ORANGE)

func _choices(x: float,y: float) -> void:
	for i in 3:
		var active := i==section
		var t := _tab(i).position
		var tint := COAL if active else WHITE
		cut_panel(t.x,t.y,192,55,ORANGE if active else (Color("324651") if hover==10+i else Color("1a303b")),8)
		keycap(str(i+1),t.x+22,t.y+27,29,active,16)
		label(HEADINGS[i],t.x+68,t.y+26,21,tint,heavy)
	for i in PAGES[section].size():
		var a := _row(i).position
		var code: String = PAGES[section][i]
		var rank: int = profile.levels[code]
		var active: bool = i==selected
		var tone := HOT if active else MUTED
		rect(a.x,a.y,590,76,Color("233c49") if active else (Color("19313e") if hover==i else Color("11242e")))
		if active:
			rect(a.x,a.y,4,76,ORANGE)
		if section==1:
			weapon_icon(i,a.x+6,a.y+31,.55,tone)
		else:
			icon(SYMBOLS[code],a.x+39,a.y+38,30,tone)
		label(Profile.NAMES[code],a.x+78,a.y+22,22,PAPER,heavy)
		label(Profile.EFFECTS[code],a.x+78,a.y+53,18,MUTED)
		if profile.blocked(code).is_empty():
			label("可升级",a.x+475,a.y+36,17,MINT,heavy,RIGHT)
		for step in Profile.MAX_LEVEL:
			rect(a.x+500+step*32,a.y+34,26,9,HOT if step<rank else FAINT)
	if section!=0:
		var hint := "枪械等级不能超过武器工作台等级。" if section==1 else "每 100 点经验获得 1 个技能点。"
		label(hint,x+48,y+562,19,MUTED)
	if section==1:
		var unlocked: bool = profile.levels[id]>0
		var attachment: String = profile.mods[selected]
		cut_panel(x+48,y+442,590,86,Color("24414c") if hover==23 else Color("132d37"))
		keycap("R",x+68,y+485,35)
		label("枪口改装    /    "+Survivor.MODS[attachment].title,x+124,y+465,21,HOT if unlocked else MUTED,heavy)
		var effects := {"standard":"按 R 或点击切换配件","suppressor":"枪声和听觉半径 -70%    伤害 -8%","brake":"后坐力 -30%    枪声和听觉半径 +20%"}
		label(effects[attachment] if unlocked else "这把枪升至 1 级后解锁",x+124,y+502,18,PAPER)

func _details(x: float,y: float) -> void:
	border(x+679,y+195,650,398,FAINT)
	icon(SYMBOLS.get(id,"ammo"),x+697,y+628,24,MINT)
	label("%s   %d 级"%[Profile.NAMES[id],profile.levels[id]],x+725,y+626,21,PAPER,heavy)
	if profile.notice:
		label(profile.notice,x+1327,y+626,17,HOT,normal,RIGHT)
	else:
		label("升级效果在下次生存行动生效",x+1327,y+626,18,MUTED,normal,RIGHT)
	var at := x+48
	var rank: int = profile.levels[id]
	if rank==Profile.MAX_LEVEL:
		label("已升至最高等级",at,y+627,21,MINT,heavy)
		return
	label("升级消耗",at,y+626,19,MUTED)
	at += 104
	if section==2:
		label("技能点 ×1",at,y+625,21,MINT if profile.points else HOT,heavy)
		return
	var price := profile.cost(id)
	for item: String in price:
		var amount: int = price[item]
		var tint := MINT if profile.stash[item]>=amount else HOT
		at += label("%s ×%d"%[Pack.LABELS[item],amount],at,y+625,20,tint,heavy)+23

func _actions(x: float,y: float) -> void:
	rect(x+48,y+664,1280,1,FAINT)
	var blocked := profile.blocked(id)
	for i in 4:
		var area := _button(i)
		var at := area.position
		var bright := i==2 or (i==1 and blocked.is_empty())
		var bg := ORANGE if i==2 else (MINT if bright else Color("1d3440"))
		cut_panel(at.x,at.y,area.size.x,64,bg.lightened(.12) if hover==(24 if i==3 else 20+i) else bg)
		var key_width: float = [47,64,70,36][i]
		keycap(["ESC","ENTER","SPACE","L"][i],at.x+21,at.y+32,key_width,bright,18)
		var name_text: String = ["返回标题","确认升级","前往南桥","实验室"][i]
		label(name_text,at.x+key_width+40,at.y+31,22,COAL if bright else PAPER,heavy)
	var hint := feedback if feedback else blocked
	label(hint if hint else "上下键选择，回车升级",x+552,y+717,20,MINT if "已升至" in hint else MUTED,heavy)
