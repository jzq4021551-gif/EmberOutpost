extends Node

## Exercise every candidate site against the actual static physics shapes.
const Lab := preload("res://world/lab.gd")
const Field := preload("res://survival/field.gd")
const Arena := preload("res://world/block.gd")
var level: Lab
var eye: Camera3D
var field: Field
var failures := 0
var world: PhysicsDirectSpaceState3D
var folder := ProjectSettings.globalize_path("res://../.local/shots/")

func _ready() -> void:
	if DisplayServer.get_name()!="headless":
		get_window().unfocusable = true
		get_window().position = Vector2i(-get_window().size.x-180,0)
		DirAccess.make_dir_recursive_absolute(folder)
	level = Lab.new()
	add_child(level)
	field = Field.new()
	add_child(field)
	field.setup(307,Lab.LAB_SECTORS)
	eye = Camera3D.new()
	eye.fov = 74
	add_child(eye)
	eye.current = true
	call_deferred("run")

func check(ok: bool,note: String) -> void:
	if not ok:
		print("FAIL ",note)
		failures += 1

func snap(label: String,from: Vector3,at: Vector3) -> void:
	if DisplayServer.get_name()=="headless":
		return
	eye.look_at_from_position(from,at)
	for i in 5:
		await RenderingServer.frame_post_draw
	var frame := get_viewport().get_texture().get_image()
	check(frame.save_png(folder+"lab_"+label+".png")==OK,"image "+label)
	print("SHOT lab_",label," size=",frame.get_size()," draws=",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func fits(point: Vector3,radius: float,height: float) -> bool:
	var volume := CylinderShape3D.new()
	volume.radius = radius
	volume.height = height
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = volume
	params.collision_mask = 1
	params.transform = Transform3D(Basis.IDENTITY,Vector3(point.x,.023+height*.5,point.z))
	return world.intersect_shape(params).is_empty()

func _cover() -> void:
	for row in Lab.LAB_COVER:
		var center := Vector3(row[0],.73,row[1])
		for axis in [Vector3.RIGHT,Vector3.BACK]:
			var edge := Vector3(axis)*(.5*float(row[2] if axis==Vector3.RIGHT else row[3]))
			var ray := PhysicsRayQueryParameters3D.create(center+edge+axis*.455,center,1)
			var hit := world.intersect_ray(ray)
			check(not hit.is_empty() and hit.position.distance_to(center+edge)<.01,"cover "+str(row))
		check(level.nav.grid.is_point_solid(Vector2i((Vector2(center.x,center.z)/level.nav.CELL).round())),"navigation "+str(row))

func _sites() -> void:
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.028,.914,.808)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = hull
	params.collision_mask = 1
	var count := 0
	check(Lab.LAB_SECTORS.size()==8 and field.spots.size()==8,"cache count")
	for i in Lab.LAB_SECTORS.size():
		var found := false
		for site: Vector3 in Lab.LAB_SECTORS[i]:
			var at := Vector3(site.x,.48,site.y)
			var local := Basis(Vector3.UP,deg_to_rad(site.z))
			found = found or at.distance_to(field.spots[i])<.25
			params.transform = Transform3D(local,at+local*Vector3(0,0,-.05))
			check(world.intersect_shape(params).is_empty(),"case clearance "+str(site))
			var stand := at+local*Vector3(0,.31,1.31)
			var line := PhysicsRayQueryParameters3D.create(stand,at-Vector3.UP*.23,1)
			check(fits(stand,.355,1.82) and world.intersect_ray(line).is_empty(),"case interaction "+str(site))
			check(not level.nav.path(Arena.SPAWN,stand).is_empty() and not level.nav.path(stand,Field.EXIT).is_empty(),"route "+str(site))
			count += 1
		check(found,"spawned case outside its sector "+str(i))
	print("LAB sites=",count," cover=",Lab.LAB_COVER.size())

func _routes() -> void:
	check(fits(Arena.SPAWN,.9,2.8),"spawn")
	check(fits(Field.EXIT,Field.RADIUS,3.0),"full extraction pad")
	for entry in Arena.ENTRIES:
		check(fits(entry,.35,2.8) and not level.nav.path(entry,Arena.SPAWN).is_empty(),"entry "+str(entry))
	for at in [Vector3(0,0,-8.9),Vector3(-2.35,0,-17.6),Vector3(0,0,18)]:
		check(fits(at,1.47,3.0),"elite deployment "+str(at))
	# Independent perimeter routes stay open end to end.
	for s in [-1,1]:
		var start := Vector3(15.92*s,.09,19.7)
		var end := Vector3(start.x,.09,-19.7)
		check(level.nav.clear_line(start,end),"perimeter corridor "+str(s))
	for second in Lab.LAB_SECTORS[1]:
		for third in Lab.LAB_SECTORS[5]:
			var last := Arena.SPAWN
			for site in [Lab.LAB_SECTORS[0][0],second,third,Vector3(1.8,-10,0),Vector3(Field.EXIT.x,Field.EXIT.z,0)]:
				var p := Vector3(site.x,.04,site.y)
				check(level.nav.clear_line(last,p),"short route "+str(last)+" to "+str(p))
				last = p

func run() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	world = level.get_world_3d().direct_space_state
	_cover()
	_sites()
	_routes()
	var opening := Arena.SPAWN+Vector3.UP*1.59
	await snap("opening",opening,Vector3(0,1.62,0))
	await snap("reactor",Vector3(-.894,1.62,6.73),Vector3(-6,2.62,2.8))
	await snap("ward",Vector3(-.3,1.62,2.33),Vector3(6.36,2.13,-1.93))
	field.set_status(true,true)
	await snap("gate",Vector3(1.79,1.6,-11.2),Field.EXIT+Vector3.UP*1.1)
	var normal := level.environment.ambient_light_energy
	var power := level._power[0].light_energy
	level.set_night(.5)
	check(level.dusk==.5 and level.sun.light_energy<level.daylight,"half power")
	level.set_night(1)
	check(level._power[0].light_energy<power and level._faults[0].light_energy>4 and level.environment.ambient_light_energy>.4,"emergency power with visible ambient fill")
	await snap("emergency",opening,Vector3(0,1.62,0))
	level.set_night(0)
	check(level.dusk==0 and is_equal_approx(level.sun.light_energy,level.daylight) and level._power[0].light_energy==power and level.environment.ambient_light_energy==normal,"power restored")
	print("LAB_CHECK complete failures=",failures)
	get_tree().quit(int(failures>0))
