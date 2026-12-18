extends RefCounted

## The same obstacle footprints drive static physics and navigation clearance.
const CELL := 0.5
const HALF_X := 18.0
const HALF_Z := 22.0
const RADIUS := 0.46
const BOUNDS := Rect2i(-35,-43,71,87)
var grid := AStarGrid2D.new()
var footprints: Array[Rect2] = []
var scenery: StaticBody3D

func _init(parent: Node3D) -> void:
	scenery = StaticBody3D.new()
	scenery.name = "StreetCollision"
	scenery.collision_layer = 1
	scenery.collision_mask = 0
	parent.add_child(scenery)
	block(Vector3(0,-0.22,0), Vector3(42,0.44,50),false)
	for side in [-1.0,1.0]:
		block(Vector3(side*(HALF_X+0.5),5,0),Vector3(1,12,46),false)
		block(Vector3(0,5,side*(HALF_Z+0.5)),Vector3(36,12,1),false)
		# Gate panels and warning lights project into the street.
		block(Vector3(0,2.5,side*21.872),Vector3(11.49,5.0,.79))

func block(center: Vector3, size: Vector3, obstructs := true) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position = center
	scenery.add_child(col)
	if obstructs:
		var area := Vector2(size.x,size.z)
		footprints.append(Rect2(Vector2(center.x,center.z) - area/2, area).grow(RADIUS))

func prepare() -> void:
	grid.region = BOUNDS
	grid.cell_size = Vector2(CELL,CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for rect in footprints:
		var start := Vector2i((rect.position/CELL).ceil())
		var end := Vector2i((rect.end/CELL).floor())
		var region := Rect2i(start,end-start+Vector2i.ONE).intersection(BOUNDS)
		if region.has_area():
			grid.fill_solid_region(region,true)

func nearest(world: Vector3) -> Vector2i:
	var p := Vector2(world.x,world.z) / CELL
	var id := Vector2i(p.round()).clamp(BOUNDS.position,BOUNDS.end-Vector2i.ONE)
	if not grid.is_point_solid(id):
		return id
	# A capsule may brush a wall inside a blocked cell. Find its nearest free center.
	for radius in range(1,10):
		var best := id
		var cost := INF
		for x in range(-radius,radius+1):
			for z in range(-radius,radius+1):
				var test := id + Vector2i(x,z)
				if BOUNDS.has_point(test) and not grid.is_point_solid(test):
					var dist := p.distance_squared_to(Vector2(test))
					if dist < cost:
						cost = dist
						best = test
		if cost < INF:
			return best
	return id

func path(a: Vector3, b: Vector3) -> PackedVector2Array:
	return grid.get_point_path(nearest(a),nearest(b))

func clear_line(a: Vector3, b: Vector3) -> bool:
	var from := Vector2(a.x,a.z)
	var step := Vector2(b.x-a.x,b.z-a.z)
	var intervals := ceili(step.length()/0.22)
	for i in range(1,intervals):
		var id := Vector2i(((from+step*float(i)/intervals)/CELL).round())
		if not BOUNDS.has_point(id) or grid.is_point_solid(id):
			return false
	return true
