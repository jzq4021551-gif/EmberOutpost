extends RefCounted

## Applied once to a freshly created expedition. Shared weapon specs stay
## immutable, so returning to defence cannot carry over a previous loadout.
static func apply(battle, levels: Dictionary) -> void:
	if not battle.run:
		return
	var p = battle.player
	var pack = battle.run.pack
	var survival := int(levels.get("survival",0))
	p.max_health += 10*survival
	p.health = p.max_health
	p.stock[1] += 10*int(levels.get("lab",0))
	p.weapon_tier.assign([levels.get("pistol",0),levels.get("rifle",0)])
	p.handling_scale = 1.0-.1*int(levels.get("combat",0))
	pack.capacity += 2*int(levels.get("store",0))
	pack.issued_med += int(levels.get("clinic",0))
	pack.items.med = pack.issued_med
	pack.med_bonus = 5*survival
	battle.run.horde.shot_noise_scale = 1.0-.2*int(levels.get("tech",0))
