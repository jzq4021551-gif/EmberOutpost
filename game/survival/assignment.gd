extends RefCounted

## The optional objective never locks an exit. Only a successful extraction
## awards its bonus, so dropping a sample before the exit can forfeit it.
const BONUS := 40
const TASKS := [
	["搜索补给箱",5],
	["爆头击杀",4],
	["带回研究样本",1],
	["消灭感染者",8],
	["枪托击杀",1]
]
var index: int

func _init(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value:
		rng.seed = seed_value+1351
	index = rng.randi_range(0,TASKS.size()-1)

func count(mission) -> int:
	match index:
		0: return mission.searched.size()
		1: return mission.battle.headshots
		2: return mission.pack.items.sample
		3: return mission.battle.kills
		_: return mission.bashes

func met(mission) -> bool:
	return count(mission)>=TASKS[index][1]

func title(mission) -> String:
	var amount: int = TASKS[index][1]
	return "%s  %d / %d"%[TASKS[index][0],mini(count(mission),amount),amount]
