extends RefCounted

## Authored attack groups for the first combat scenario. No adaptive spawns.
const Arena := preload("res://world/block.gd")
const COUNTS := [4,6,8]
const DELAYS := [1.74,1.28,1.06]
const PACES := [1.67,1.91,2.08]
const BREAK := 6.0
var index := 0
var sent := 0
var cleared := 0
var elapsed := 0.0
var rest := 0.0
var due := .62
var previous: Array[int] = []
var rng := RandomNumberGenerator.new()

func remaining() -> int:
	return COUNTS[index]-cleared

func finished() -> bool:
	return index==COUNTS.size()-1 and remaining()==0

func advance() -> void:
	index += 1
	sent = 0
	cleared = 0
	rest = 0
	elapsed = 0
	due = .55
	previous.clear()

func tick(dt: float) -> bool:
	if rest>0:
		rest = maxf(0,rest-dt)
		if rest<=0 or Input.is_action_just_pressed("advance"):
			advance()
		return false
	elapsed += dt
	due -= dt
	if due>0 or sent>=COUNTS[index]:
		return false
	due = DELAYS[index]
	sent += 1
	return true

func location(player: Vector3, crowd: Array) -> Vector3:
	var points := Arena.ENTRIES
	# Teach the first shot before enemies can approach from behind.
	if index==0 and sent==1 and player.distance_to(Vector3(0,0,-6.4))>9:
		return Vector3(0,.05,-6.4)
	var best_score := -INF
	var best := 0
	for i in points.size():
		var spot: Vector3 = points[i]
		var distance := player.distance_to(spot)
		var score := rng.randf_range(-2.8,2.8) - absf(distance-19)*.12
		if index==0 and i>=5:
			score -= 24
		if previous.has(i):
			score -= 9
		if distance<10.5:
			score -= 90
		for actor in crowd:
			if not actor.dead and actor.position.distance_to(spot)<3.2:
				score -= 12
		if score>best_score:
			best = i
			best_score = score
	previous.append(best)
	if previous.size()>3:
		previous.pop_front()
	return points[best]
