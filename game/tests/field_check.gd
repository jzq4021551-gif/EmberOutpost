extends SceneTree

## Validate the whole set of candidate positions, not only a single map roll.
const Arena := preload("res://world/block.gd")
const Field := preload("res://survival/field.gd")
var failures := 0
var level: Arena
var eye: Camera3D
var field: Field
var folder := ProjectSettings.globalize_path("res://../.local/shots/")

func _initialize() -> void:
	call_deferred("run")

func verify(pass_condition: bool, text: String) -> void:
	if not pass_condition:
		print("FAIL ", text)
		failures += 1

func snap(label: String, from: Vector3, to: Vector3, angle := 74.0) -> void:
	eye.position = from
	eye.look_at(to)
	eye.fov = angle
	for i in 6:
		await RenderingServer.frame_post_draw
	var path := folder+"field_"+label+".png"
	verify(root.get_texture().get_image().save_png(path)==OK,"screenshot "+path)

func run() -> void:
	root.unfocusable = true
	level = Arena.new()
	root.add_child(level)
	field = Field.new()
	root.add_child(field)
	field.setup(307)
	eye = Camera3D.new()
	eye.current = true
	root.add_child(eye)
	await physics_frame
	await physics_frame
	var space := field.get_world_3d().direct_space_state
	var box := BoxShape3D.new()
	box.size = Vector3(1.01,.919,.81)
	var test := PhysicsShapeQueryParameters3D.new()
	test.shape = box
	test.collision_mask = 1
	var n := 0
	for sector in Field.SECTORS:
		for site in sector:
			var local := Basis(Vector3.UP,deg_to_rad(site.z))
			var p := Vector3(site.x,.48,site.y)
			test.transform = Transform3D(local,p+local*Vector3(0,0,-.05))
			verify(space.intersect_shape(test).is_empty(),"blocked site "+str(site))
			var hit := PhysicsRayQueryParameters3D.create(p+local*Vector3(0,.31,1.77),p-Vector3.UP*.23,1)
			verify(space.intersect_ray(hit).is_empty(),"blocked ray "+str(site))
			verify(not level.nav.path(Arena.SPAWN,p).is_empty(),"missing path "+str(site))
			verify(p.distance_to(Field.EXIT)>Field.RADIUS+1,"exit zone"+str(site))
			n += 1
	test.shape = CylinderShape3D.new()
	test.shape.radius = Field.RADIUS
	test.shape.height = 1.8
	test.transform = Transform3D(Basis.IDENTITY,Field.EXIT+Vector3.UP*.93)
	verify(space.intersect_shape(test).is_empty(),"blocked exit")
	verify(not level.nav.path(Arena.SPAWN,Field.EXIT).is_empty(),"missing path to exit")
	verify(field.spots.size()==Field.SECTORS.size() and n>=12,"cache count")
	verify(field.spots[0].distance_to(Arena.SPAWN)<5,"tutorial cache")
	for seed_value in [307,78]:
		var trial := Field.new()
		root.add_child(trial)
		trial.setup(seed_value)
		verify(trial.spots[0]==field.spots[0],"tutorial stability")
		verify((trial.spots==field.spots)==(seed_value==307),"seeded case sites")
		trial.free()
	print("candidates=",n," caches=",field.spots.size())
	if DisplayServer.get_name()!="headless":
		DirAccess.make_dir_recursive_absolute(folder)
		await snap("start",Vector3(0,1.6,13.3),Vector3(0,1.6,0))
		await snap("box",Vector3(-1.51,1.6,10.85),field.spots[0],63)
		await snap("gate_locked",Vector3(1.23,1.6,-11.7),Field.EXIT+Vector3.UP*1.21)
	field.set_status(true,false)
	if DisplayServer.get_name()!="headless":
		await snap("gate_ready",Vector3(1.23,1.6,-11.7),Field.EXIT+Vector3.UP*1.21)
	field.set_status(true,true)
	for i in field.spots.size():
		field.open_box(i)
		field.open_box(i)
	for i in 30:
		await physics_frame
	if DisplayServer.get_name()!="headless":
		await snap("open",Vector3(-1.51,1.6,10.85),field.spots[0],63)
		await snap("gate_active",Vector3(3.81,1.60,-13.8),Field.EXIT+Vector3.UP*.71,72)
		await snap("map",Vector3(0,28,.1),Vector3.ZERO,81)
	for i in field.spots.size():
		verify(not field._strips[i].visible and field._lids[i].rotation.x< -1.55,"failed lid "+str(i))
	verify(field._sweep.rotation.y>0,"failed extraction cue")
	field.set_status(false,false)
	verify(not field._sweep.visible and not field._ring.visible,"failed offline reset")
	print("FIELD_CHECK failures=",failures)
	quit(int(failures>0))
