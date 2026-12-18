extends "res://ui/ink.gd"

const Run := preload("res://survival/expedition.gd")
const Pack := preload("res://survival/pack.gd")
signal close
signal cue(key: String)
var run: Run
var selected := 0
var note := ""
var origin: Vector2
var confirm := false

func _ready() -> void:
	super()
	hide_pack()

func open(expedition: Run) -> void:
	run = expedition
	selected = 0
	confirm = false
	note = ""
	visible = true
	queue_redraw()

func hide_pack() -> void:
	run = null
	visible = false

func _row(i: int) -> Rect2:
	return Rect2(origin+Vector2(39,169+i*58),Vector2(518,54))

func _action(i: int) -> Rect2:
	return Rect2(origin+Vector2([40,226,426][i],622),Vector2([172,183,132][i],54))

func _select(index: int) -> void:
	if selected!=index:
		confirm = false
		selected = index
		note = ""
		cue.emit("hover")
		queue_redraw()

func _activate(action: int) -> void:
	if action==2:
		close.emit()
		return
	var id: String = Pack.MASS.keys()[selected]
	var bag := run.pack
	if not bag.items[id]:
		note = "没有可用的"+Pack.LABELS[id]
	elif action==1:
		if confirm:
			bag.discard(id)
			cue.emit("discard")
			note = "已丢弃一件"+Pack.LABELS[id]
		else:
			note = "再次按 X 或点击确认，丢弃一件"+Pack.LABELS[id]
			confirm = true
			queue_redraw()
			return
	elif Pack.HEAL.has(id):
		var used := run.use(id,true)
		note = run.message
		if used:
			cue.emit("heal")
	else:
		note = "撤离时带回，可提升本局物资价值"
	confirm = false
	queue_redraw()

func perform(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_TAB,KEY_ESCAPE:
				close.emit()
			KEY_W,KEY_UP:
				_select(posmod(selected-1,Pack.MASS.size()))
			KEY_S,KEY_DOWN:
				_select(posmod(selected+1,Pack.MASS.size()))
			KEY_X:
				_activate(1)
			KEY_H,KEY_G:
				_select(0 if event.keycode==KEY_H else 1)
				_activate(0)
			KEY_ENTER,KEY_KP_ENTER:
				_activate(0)
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for i in 3:
			if _action(i).has_point(event.position):
				_activate(i)
				return
		for i in Pack.MASS.size():
			if _row(i).has_point(event.position):
				_select(i)
				return

func _draw() -> void:
	if not run:
		return
	canvas()
	origin = center-Vector2(580,353)
	var x := origin.x
	var y := origin.y
	var bag := run.pack
	var p = run.battle.player
	var full := bag.weight()>=bag.capacity
	rect(0,0,width,height,Color("030910b0"))
	cut_panel(x,y,1160,706,Color("0a1922fa"),28)
	rect(x,y,1160,4,ORANGE)
	icon("box",x+57,y+58,35,ORANGE)
	label("行动背包",x+92,y+56,33,PAPER,heavy)
	label("已暂停",x+255,y+59,18,MUTED)
	label("负重",x+407,y+57,20,MUTED)
	number("%d / %d"%[bag.weight(),bag.capacity],x+552,y+55,34,HOT if full else PAPER,RIGHT)
	for i in bag.capacity:
		var step := 514.0/bag.capacity
		rect(x+41+i*step,y+96,step-4,7,(HOT if full else MINT) if i<bag.weight() else FAINT)
	label("物资",x+59,y+140,18,MUTED)
	for i in 3:
		label(["单重","单价","数量"][i],x+331+i*99,y+140,18,MUTED,normal,RIGHT)
	for i in Pack.MASS.size():
		var id: String = Pack.MASS.keys()[i]
		var active := i==selected
		var a := _row(i).position
		var cy := a.y+25
		var tint := PAPER if bag.items[id] or active else DIM
		rect(a.x,a.y,518,54,Color("233946") if active else Color("11242e"))
		if active:
			rect(a.x,a.y,4,54,HOT)
		icon(id,x+74,cy,26,HOT if active else tint)
		label(Pack.LABELS[id],x+108,cy,22,tint,heavy)
		number(str(Pack.MASS[id]),x+331,cy,24,MUTED,RIGHT)
		number(str(Pack.VALUE[id]),x+430,cy,24,MUTED,RIGHT)
		number(str(bag.items[id]),x+529,cy,29,HOT if active else tint,RIGHT)
	icon("heart",x+54,y+550,22,MINT)
	number("%d / %d"%[p.health,p.max_health],x+78,y+549,25,PAPER)
	label("物资价值",x+345,y+549,19,MUTED)
	number(str(Pack.value(bag.items)),x+547,y+547,29,HOT,RIGHT)
	var item: String = Pack.MASS.keys()[selected]
	var hint := "带回避难所，或丢弃来腾出空间"
	if Pack.HEAL.has(item):
		hint = "使用可恢复 %d 点生命    共用冷却 %d 秒"%[bag.healing(item),Pack.REUSE]
	label(note if note else hint,x+42,y+591,19,HOT if confirm else MUTED)
	for i in 3:
		var box := _action(i)
		var a := box.position
		var hot := confirm if i==1 else (i==0 and Pack.HEAL.has(item) and not confirm)
		cut_panel(a.x,a.y,box.size.x,54,ORANGE if hot else Color("213541"))
		keycap(["ENTER","X","TAB"][i],a.x+12,a.y+27,[61,32,40][i],hot,17)
		label(["使用","确认丢弃" if confirm else "丢弃一件","返回"][i],a.x+[89,63,64][i],a.y+25,20,COAL if hot else WHITE,heavy)
	rect(x+597,y+40,1,627,FAINT)
	_map(x+637,y)

func _project(point: Vector3, middle: Vector2) -> Vector2:
	return middle+Vector2(point.x,point.z)*10.0

func _map(x: float, y: float) -> void:
	label("地下实验室" if run.lab else "南桥封锁线",x,y+57,28,PAPER,heavy)
	label("已搜索  %d / %d"%[run.searched.size(),run.caches.size()],x+474,y+58,20,MUTED,heavy,RIGHT)
	var middle := Vector2(x+235,y+324)
	rect(x,y+102,472,446,Color("051117"))
	for i in 19:
		rect(x+10+i*25,y+102,1,446,Color("21394363"))
		rect(x,y+104+i*24.5,472,1,Color("21394363"))
	border(middle.x-180,middle.y-220,360,440,Color("456473"),2)
	label("北",x+444,y+130,18,MUTED,heavy,CENTER)
	for block in run.battle.level.layout:
		var size_x: float = block[2]*10
		var size_y: float = block[3]*10
		rect(middle.x+block[0]*10-size_x/2,middle.y+block[1]*10-size_y/2,size_x,size_y,Color("4a6470"))
	var exit := _project(run.Field.EXIT,middle)
	draw_circle(exit,run.Field.RADIUS*10,Color(MINT,.15))
	draw_circle(exit,run.Field.RADIUS*10,MINT,false,1.6,true)
	icon("pin",exit.x,exit.y,24,MINT)
	for i in run.field.spots.size():
		var point := _project(run.field.spots[i],middle)
		if not run.caches[i].is_empty():
			icon("box",point.x,point.y,21,MUTED if run.searched.has(i) else HOT)
	var actor = run.battle.player
	if run.boss:
		var point := _project(run.boss.position,middle)
		icon("skull",point.x,point.y,25,RED)
	draw_set_transform(_project(actor.position,middle),-actor.rotation.y)
	poly([-11,10,0,-15,11,10,0,6],COAL)
	poly([-8,7,0,-12,8,7,0,3],WHITE)
	draw_set_transform(Vector2.ZERO)
	for i in 3:
		var at: float = x+[11,165,322][i]
		icon(["box","box","pin"][i],at,y+581,22,[HOT,MUTED,MINT][i])
		label(["未搜索","有剩余","北门撤离"][i],at+23,y+580,19,PAPER)
	var task := "搜索 3 个补给箱，前往北门呼叫撤离"
	if run.lab and not run.cleared:
		task = "搜索 3 箱并消灭巨型变异体，解锁北门"
	if run.unlocked:
		task = "回到青色区域，守住撤离点" if run.called else "北门信标已就绪，进圈按 E 呼叫撤离"
	label(task,x,y+632,21,MINT if run.unlocked else HOT,heavy)
	label("手枪弹 %d    步枪弹 %d    备用弹药不占负重"%[actor.stock[0],actor.stock[1]],x,y+668,18,MUTED)
