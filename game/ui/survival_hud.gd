extends "res://ui/ink.gd"

const Run := preload("res://survival/expedition.gd")
const Field := preload("res://survival/field.gd")
const Survivor := preload("res://combat/survivor.gd")

var run: Run
var p: Survivor

func bind(mission: Run) -> void:
	run = mission
	p = run.battle.player if run else null
	visible = run!=null
	queue_redraw()

func _process(_dt: float) -> void:
	if visible:
		queue_redraw()

func _draw() -> void:
	if not run or not is_instance_valid(p):
		return
	canvas()
	_objective()
	_danger()
	_supplies()
	_marker()
	_prompts()

func _objective() -> void:
	var n := run.searched.size()
	var tint := MINT if run.unlocked else HOT
	var goal := "搜索补给箱"
	var hint := "靠近黄色箱子，按 E 搜索"
	if run.lab and not run.cleared:
		hint = "搜到第二箱会放出巨型变异体"
		if run.boss:
			hint = "避开红色扇区，瞄准头部"
			if n>=Run.REQUIRED:
				goal = "消灭变异体"
	if run.called:
		goal = "守住撤离区" if run.inside else "返回撤离区"
		hint = "离开青色区域将暂停计时"
	elif run.unlocked:
		goal = "前往北门"
		hint = "进圈按 E 呼叫撤离，或继续搜索"
	gradient(Rect2(33,28,449,92),Color("04111ce0"),Color("07111900"))
	rect(33,28,4,90,tint)
	icon("pin" if run.unlocked else "box",67,55,30,tint)
	label(goal,94,53,25,PAPER,heavy,LEFT,true)
	if n<Run.REQUIRED:
		number("%d / %d"%[n,Run.REQUIRED],246,53,29,tint,LEFT,true)
	else:
		label("已搜 %d 箱"%n,239,54,19,tint,heavy,LEFT,true)
	label(hint,52,94,19,WHITE,normal,LEFT,true)
	var optional := run.assignment
	var tone := MINT if optional.met(run) else MUTED
	gradient(Rect2(33,122,390,40),Color("04111ce0"),Color("07111900"))
	label("支线   "+optional.title(run)+"    经验 +40",51,141,18,tone,heavy,LEFT,true)
	if run.boss and not run.boss.dead:
		var cx := center.x
		cut_panel(cx-201,91,402,62,SHADE)
		icon("skull",cx-174,117,25,RED)
		label("巨型变异体",cx-150,115,21,PAPER,heavy)
		number("%d / %d"%[run.boss.health,run.boss.max_health],cx+181,115,26,PAPER,RIGHT)
		rect(cx-182,139,364,6,FAINT)
		rect(cx-182,139,364*float(run.boss.health)/run.boss.max_health,6,RED)
	var right := width-46
	var t := int(run.battle.seconds)
	number("%02d:%02d"%[t/60,t%60],right,51,30,PAPER,RIGHT,true)
	icon("clock",right-84,52,22,MUTED)
	rect(right-115,40,1.5,24,Color(MUTED,.51))
	number("%02d"%run.battle.kills,right-142,51,30,PAPER,RIGHT,true)
	icon("skull",right-188,51,24,ORANGE)

func _danger() -> void:
	var h := run.horde
	if run.lab:
		_special_warning()
	var right := width-46
	var tint := RED if h.raging or h.warning>0 else (HOT if h.noise>.4 else MINT)
	var status := "入夜" if h.night else ("暮色" if h.night_factor>0 else "黄昏")
	if run.lab:
		status = "应急供电" if h.night else ("电力衰减" if h.night_factor>0 else "供电正常")
	label(status+"    枪声",right-122,92,18,PAPER,normal,RIGHT,true)
	for i in 10:
		rect(right-106+i*11,86,8,13,tint if h.noise>i*.1 else Color("b9e4ec5c"))
	if run.called:
		var cx := center.x
		cut_panel(cx-171,88,342,62,SHADE)
		rect(cx-171,144,342,6,FAINT)
		var accent := MINT if run.inside else ORANGE
		rect(cx-171,144,342*(1-run.remaining/Run.EVAC_TIME),6,accent)
		icon("pin",cx-139,116,25,accent)
		label("撤离倒计时" if run.inside else "计时暂停",cx-112,114,23,accent,heavy)
		number("%.1f"%run.remaining,cx+118,114,36,WHITE,RIGHT)
		label("秒",cx+128,115,18,MUTED)
	if h.warning>0 or h.raging:
		var text := "尸潮来袭" if h.raging else "尸潮将在 %d 秒后抵达"%ceili(h.warning)
		var y := 136.0
		gradient(Rect2(right-265,y-21,269,45),Color("4a111100"),Color("5e181adb"))
		label(text,right-14,y,21,PAPER,heavy,RIGHT,true)
		rect(right-3,y-19,5,40,RED)

func _special_warning() -> void:
	# Show the attack with the tightest window first. Neither indicator
	# interferes with the reticle, a reload ring or the interaction prompt.
	var alert := ""
	var timing := 0.0
	if run.boss and run.boss.state==run.boss.State.WIND:
		alert = "重击蓄力    横向闪避"
		timing = run.boss.timer/run.boss.windup
	else:
		for foe in run.battle.enemies:
			if foe.state==foe.State.CALL:
				alert = "嘶鸣者正在呼叫    射击打断"
				timing = foe.timer/foe.CALL_TIME
				break
	if alert:
		var x := center.x
		cut_panel(x-172,168,344,50,SHADE)
		label(alert,x,190,20,PAPER,heavy,CENTER)
		rect(x-172,214,344,4,FAINT)
		rect(x-172,214,344*clampf(1.0-timing,0,1),4,RED)

func _supplies() -> void:
	var bag := run.pack
	var full := bag.weight()>=bag.capacity
	var y := height-159
	gradient(Rect2(30,y-25,460,51),Color("051019d9"),Color("04111800"))
	for i in 2:
		var x := 48+i*98
		keycap("H" if i==0 else "G",x,y,29,false,17)
		icon("med" if i==0 else "food",x+48,y,22,MINT if i==0 else HOT)
		number(str(bag.items.med if i==0 else bag.items.food),x+67,y-1,24,PAPER,LEFT,true)
	if bag.cooldown>0:
		rect(49,y+18,177,4,FAINT)
		rect(49,y+18,177*(1-bag.cooldown/bag.REUSE),4,MINT)
	keycap("TAB",250,y,45,false,17)
	label("背包",307,y-1,18,MUTED,heavy,LEFT,true)
	number("%d / %d"%[bag.weight(),bag.capacity],355,y-1,24,HOT if full else WHITE,LEFT,true)

func _marker() -> void:
	if p.aim>.28 or run.inside and run.unlocked:
		return
	var exit := run.unlocked
	var hunt := run.lab and not run.cleared and run.searched.size()>=Run.REQUIRED and is_instance_valid(run.boss)
	if not exit and not hunt and (run.target<0 or run.nearby>=0):
		return
	var point: Vector3
	if hunt:
		point = run.boss.position+Vector3.UP*3.3
	elif exit:
		point = Field.EXIT+Vector3.UP*1.85
	else:
		point = run.field.spots[run.target]+Vector3.UP*.77
	var dist := maxi(1,roundi(p.position.distance_to(point)))
	var tone := RED if hunt else (MINT if exit else HOT)
	if hunt and dist<6:
		return
	var rel := p.to_local(point)
	var angle := atan2(rel.x,-rel.z)
	var spot := Vector2.ZERO
	var edge := true
	if not p.camera.is_position_behind(point):
		spot = p.camera.unproject_position(point)
		edge = spot.x<113 or spot.x>width-113
		spot.y = clampf(spot.y,220,height-223)
	if edge:
		spot = Vector2(110 if angle<0 else width-110,center.y)
		icon("left" if angle<0 else "right",spot.x+(-64 if angle<0 else 64),spot.y,26,tone)
	elif spot.distance_to(center)<92:
		spot.y = center.y-98
	var x := spot.x
	var y := spot.y
	cut_panel(x-50,y-19,100,39,Color("061019d6"),8)
	icon("skull" if hunt else ("pin" if exit else "box"),x-27,y,21,tone)
	number("%d m"%dist,x+12,y-1,22,PAPER,CENTER,true)
	if not edge:
		poly([x-7,y+24,x,y+31,x+7,y+24],tone)

func _prompts() -> void:
	var cx := center.x
	var action := ""
	if run.inside and not run.called:
		if run.unlocked:
			action = "呼叫撤离"
	elif run.nearby>=0:
		action = "取走剩余物资" if run.searched.has(run.nearby) else "搜索补给箱"
	if action:
		var middle := center.y+113
		cut_panel(cx-116,middle-25,232,50,SHADE)
		keycap("E",cx-88,middle,35,false,19)
		label(action,cx-34,middle-2,22,MINT if run.inside else HOT,heavy)
	var notice := ""
	if run.message_time>0:
		notice = run.message
	elif p.max_health-p.health>=run.pack.healing("med") and run.pack.items.med>0 and run.pack.cooldown<=0:
		notice = "按 H 使用医疗包，恢复 %d 点生命"%run.pack.healing("med")
	elif run.battle.seconds<12:
		notice = "Tab  背包与地图      H  医疗包      G  罐头"
	if notice:
		var y := height-69
		var span := clampf(heavy.get_string_size(notice,LEFT,-1,20).x*.5+28,156,433)
		cut_panel(cx-span,y-26,span*2,52,Color("06111cda"))
		label(notice,cx,y-1,20,PAPER,heavy,CENTER,true)
