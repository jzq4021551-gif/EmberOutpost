extends RefCounted

## Permanent expedition rewards only. An empty path is an isolated in-memory
## profile, used by the gameplay checks and by the exported verification mode.
const Pack := preload("res://survival/pack.gd")
const VERSION := 1
const MAX_LEVEL := 2
const XP_PER_POINT := 100
const FACILITIES := ["bench","clinic","store","lab"]
const WEAPONS := ["pistol","rifle"]
const SKILLS := ["combat","survival","tech"]
const ATTACHMENTS := ["standard","suppressor","brake"]
var mods := ["standard","standard"]
const NAMES := {
	"bench":"武器工作台", "clinic":"医疗站", "store":"仓库", "lab":"研究室",
	"pistol":"K14 手枪", "rifle":"R30 步枪",
	"combat":"战斗训练", "survival":"生存训练", "tech":"消音技术"
}
const EFFECTS := {
	"bench":"解锁同级枪械升级", "clinic":"出发时医疗包 +1", "store":"背包负重上限 +2",
	"lab":"步枪备弹 +10，解锁同级消音技术",
	"pistol":"手枪伤害 +10%", "rifle":"步枪伤害 +10%",
	"combat":"后坐力与换弹时间各减 10%", "survival":"生命上限 +10，医疗包恢复 +5",
	"tech":"开火积累的噪声减少 20%"
}
const PRICES := {
	"bench":[{"metal":2,"parts":1},{"metal":5,"chip":2,"parts":2}],
	"clinic":[{"med":2,"food":1},{"med":4,"food":3,"chip":1}],
	"store":[{"metal":2},{"metal":5,"food":2}],
	"lab":[{"chip":1,"sample":1},{"metal":4,"chip":3,"sample":2}],
	"pistol":[{"metal":1,"parts":1},{"parts":2,"chip":1}],
	"rifle":[{"metal":2,"parts":2},{"parts":3,"chip":2,"sample":1}]
}
const REQUIRES := {"pistol":"bench","rifle":"bench","tech":"lab"}

var stash := {}
var levels := {}
var xp := 0
var points := 0
var runs := 0
var wins := 0
var notice := ""
var _path := ""
var _read_only := false
var _seen := {}

func _init(path: String = "") -> void:
	for id: String in Pack.MASS:
		stash[id] = 0
	for id: String in NAMES:
		levels[id] = 0
	if not path.is_empty():
		_path = ProjectSettings.globalize_path(path)
		_load()

func settle(summary: Dictionary, victory: bool, kills: int) -> int:
	# Pack.recovered already accounts for lost material and issued supplies.
	var cargo: Dictionary = summary.get("cargo",{})
	for id: String in stash:
		stash[id] += maxi(0,int(cargo.get(id,0)))
	runs += 1
	wins += int(victory)
	var earned := 70*int(victory)+10*maxi(0,int(summary.get("searched",0)))+3*clampi(kills,0,30)
	if victory:
		earned += int(summary.get("bonus",0))
	points += floori(float(xp+earned)/XP_PER_POINT)-floori(float(xp)/XP_PER_POINT)
	xp += earned
	_save()
	return earned

func cost(id: String) -> Dictionary:
	if not PRICES.has(id) or levels[id]>=MAX_LEVEL:
		return {}
	return PRICES[id][levels[id]].duplicate()

func blocked(id: String) -> String:
	if not levels.has(id):
		return "无效项目"
	var rank: int = levels[id]+1
	if rank>MAX_LEVEL:
		return "已满级"
	if REQUIRES.has(id) and levels[REQUIRES[id]]<rank:
		return "需要%s %d 级"%[NAMES[REQUIRES[id]],rank]
	if id in SKILLS and points<1:
		return "技能点不足"
	var price := cost(id)
	for item: String in price:
		if stash[item]<price[item]:
			return "%s不足"%Pack.LABELS[item]
	return ""

func upgrade(id: String) -> bool:
	if not blocked(id).is_empty():
		return false
	var price := cost(id)
	for item: String in price:
		stash[item] -= price[item]
	if id in SKILLS:
		points -= 1
	levels[id] += 1
	_save()
	return true

func cycle_mod(slot: int) -> bool:
	if slot<0 or slot>=WEAPONS.size() or levels[WEAPONS[slot]]<1:
		return false
	mods[slot] = ATTACHMENTS[(ATTACHMENTS.find(mods[slot])+1)%ATTACHMENTS.size()]
	_save()
	return true

func _snapshot() -> Dictionary:
	return {"version":VERSION,"stash":stash,"levels":levels,"xp":xp,"points":points,"runs":runs,"wins":wins,"mods":mods}

func _apply(data: Dictionary) -> void:
	# JSON numbers are floats in Godot. Restore integer counts after validation.
	for id: String in stash:
		stash[id] = int(data.stash[id])
	for id: String in levels:
		levels[id] = int(data.levels[id])
	xp = int(data.xp)
	points = int(data.points)
	runs = int(data.runs)
	wins = int(data.wins)
	# Version 0.3 had no attachments. Keep its balances and issue standard barrels.
	mods = data.get("mods",["standard","standard"]).duplicate()

func _whole(value: Variant, limit := 1000000000) -> bool:
	return (value is int or value is float) and value>=0 and value<=limit and value==floorf(value)

func _valid(data: Dictionary) -> bool:
	if not data.get("stash") is Dictionary or not data.get("levels") is Dictionary:
		return false
	for key: String in ["xp","points","runs","wins"]:
		if not _whole(data.get(key)):
			return false
	for id: String in stash:
		if not _whole(data.stash.get(id)):
			return false
	for id: String in levels:
		if not _whole(data.levels.get(id),MAX_LEVEL):
			return false
	for id: String in REQUIRES:
		if data.levels[id]>data.levels[REQUIRES[id]]:
			return false
	if data.has("mods"):
		if not data.mods is Array or data.mods.size()!=WEAPONS.size():
			return false
		for i in WEAPONS.size():
			if data.mods[i] not in ATTACHMENTS or (data.mods[i]!="standard" and data.levels[WEAPONS[i]]<1):
				return false
	var spent := 0
	for id: String in SKILLS:
		spent += int(data.levels[id])
	return data.wins<=data.runs and int(data.points)+spent==floori(float(data.xp)/XP_PER_POINT)

func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file:
		return {"error":"无法读取存档"}
	var parser := JSON.new()
	var text := file.get_as_text()
	var status := parser.parse(text)
	file.close()
	if status!=OK or not parser.data is Dictionary:
		return {"corrupt":true,"text":text}
	var data: Dictionary = parser.data
	if data.has("version") and (not _whole(data.version) or data.version!=VERSION):
		return {"error":"存档版本不兼容"}
	if not data.has("version") or not _valid(data):
		return {"corrupt":true,"text":text}
	return {"data":data,"text":text}

func _protect(reason: String) -> void:
	_read_only = true
	notice = reason+"，仅保留本次会话进度"

func _load() -> void:
	var main := _read(_path)
	var backup := _read(_path+".bak")
	_seen[_path] = main.get("text")
	_seen[_path+".bak"] = backup.get("text")
	if main.has("data"):
		_apply(main.data)
	if main.has("error") or backup.has("error"):
		_protect(main.get("error",backup.get("error")))
	elif main.has("data"):
		return
	elif backup.has("data"):
		_apply(backup.data)
		if _replace(_path,backup.data):
			notice = "已从备份恢复进度"
		elif not _read_only:
			notice = "已载入备份，写回存档失败"
	elif main.has("corrupt") or backup.has("corrupt"):
		_protect("存档损坏，原文件已保留")

# Compare the small JSON documents directly. A second game can spend a point
# without changing XP, run count or even the file's timestamp to the second.
func _unchanged(path: String, current: Dictionary) -> bool:
	if current.has("error"):
		_protect(current.error)
	elif current.get("text")!=_seen[path]:
		_protect("存档已在别处变更")
	else:
		return true
	return false

func _save() -> void:
	if _path.is_empty() or _read_only:
		return
	var main := _read(_path)
	var backup := _read(_path+".bak")
	if not _unchanged(_path,main) or not _unchanged(_path+".bak",backup):
		return
	var next := _snapshot()
	notice = "保存失败，本次进度尚未写入"
	# Never rotate a damaged main file into the last good backup. On the
	# first save create a mirror so even a single completed run is recoverable.
	if main.has("data") or not backup.has("data"):
		if not _replace(_path+".bak",main.get("data",next)):
			return
	if _replace(_path,next):
		notice = ""

func _replace(path: String, data: Dictionary) -> bool:
	var temp := path+".%d.tmp"%OS.get_process_id()
	var file := FileAccess.open(temp,FileAccess.WRITE)
	if not file:
		return false
	var text := JSON.stringify(data)
	file.store_string(text)
	file.flush()
	var written := file.get_error()==OK
	file.close()
	if written and _read(temp).has("data") and _unchanged(path,_read(path)):
		if DirAccess.rename_absolute(temp,path)==OK:
			_seen[path] = text
			return true
	DirAccess.remove_absolute(temp)
	return false
