extends RefCounted

## Ammo goes straight to the two weapon pouches. Only cargo counts against load.
const LABELS := {"med":"医疗包","food":"罐头","metal":"金属","chip":"电子元件","parts":"武器零件","sample":"研究样本","pistol":"手枪弹","rifle":"步枪弹"}
const MASS := {"med":1,"food":1,"metal":1,"chip":1,"parts":2,"sample":2}
const VALUE := {"med":15,"food":8,"metal":12,"chip":30,"parts":45,"sample":95}
const HEAL := {"med":45,"food":20}
const POUCH := {"pistol":0,"rifle":1}
const REUSE := 4.0
var items := {"med":1,"food":0,"metal":0,"chip":0,"parts":0,"sample":0}
var issued_med := 1
var med_bonus := 0
var capacity := 12
var cooldown := 0.0

static func generate(count: int, seed_value: int) -> Array[Dictionary]:
	var rolls := RandomNumberGenerator.new()
	if seed_value:
		rolls.seed = seed_value + 813
	var caches: Array[Dictionary] = [{"med":1,"metal":2,"rifle":15}]
	var rare := rolls.randi_range(1,count-1)
	for i in range(1,count):
		var loot := {}
		if i==rare or rolls.randf()<.10:
			loot.sample = 1
		else:
			var material: String = ["metal","chip","parts"][rolls.randi_range(0,2)]
			loot[material] = rolls.randi_range(2,4) if material=="metal" else rolls.randi_range(1,2)
		if rolls.randf()<.76:
			loot["food" if rolls.randf()<.58 else "med"] = 1
		if rolls.randf()<.55:
			loot.rifle = rolls.randi_range(14,26)
		else:
			loot.pistol = rolls.randi_range(9,18)
		caches.append(loot)
	return caches

func weight() -> int:
	var total := 0
	for id: String in items:
		total += items[id]*MASS[id]
	return total

static func value(cargo: Dictionary) -> int:
	var score := 0
	for id: String in cargo:
		score += cargo[id]*VALUE[id]
	return score

static func describe(goods: Dictionary) -> String:
	var list := PackedStringArray()
	for id: String in goods:
		if goods[id]>0:
			list.append("%s ×%d"%[LABELS[id],goods[id]])
	return "   ".join(list)

func recovered(success: bool) -> Dictionary:
	var result := items.duplicate()
	if success:
		return result
	# Subtract the original allocation before halving loot, preventing a
	# repeated defeat from converting free clinic supplies into stored stock.
	result.med = maxi(0,items.med-issued_med)
	for id: String in items:
		result[id] = floori(result[id]*.5)
	return result

func transfer(cache: Dictionary, player) -> Dictionary:
	# Remove only what actually fit. A partially looted cache remains interactive.
	var taken := {}
	for id: String in cache.keys():
		var count: int = cache[id]
		if POUCH.has(id):
			var slot: int = POUCH[id]
			count = mini(count,player.ARMS[slot].stock-player.stock[slot])
			if count>0:
				player.stock[slot] += count
		else:
			count = mini(count,floori(float(capacity-weight())/MASS[id]))
			if count>0:
				items[id] += count
		if count>0:
			taken[id] = count
			cache[id] -= count
			if cache[id]==0:
				cache.erase(id)
	return taken

func discard(id: String) -> bool:
	if items.get(id,0)<=0:
		return false
	items[id] -= 1
	return true

func healing(id: String) -> int:
	return HEAL.get(id,0)+(med_bonus if id=="med" else 0)

func consume(id: String, player) -> int:
	if not HEAL.has(id) or cooldown>0 or player.health<=0 or player.health>=player.max_health:
		return 0
	if not discard(id):
		return 0
	var restored := mini(player.max_health-player.health,healing(id))
	player.health += restored
	cooldown = REUSE
	return restored
