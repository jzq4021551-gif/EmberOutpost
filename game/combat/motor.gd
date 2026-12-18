extends CharacterBody3D

const STANDING := 1.82
const CROUCHED := 1.19
const EYE := 1.60
const RADIUS := 0.355
const GRAVITY := 21.0
var camera: Camera3D
var capsule: CapsuleShape3D
var body_shape: CollisionShape3D
var pitch := 0.0
var crouching := false
var sprinting := false
var gait := 0.0
var pace := 0.0
var last_step := 0
var aim := 0.0
var sensitivity := 1.0
var motion_scale := 0.7
var kick := Vector2.ZERO
var sway := Vector2.ZERO
var hurt_roll := 0.0
var interval := 0.0
signal footstep(fast: bool)

func _ready() -> void:
	name = "Survivor"
	collision_layer = 2
	collision_mask = 1 | 4
	floor_snap_length = 0.22
	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = STANDING
	body_shape = CollisionShape3D.new()
	body_shape.shape = capsule
	body_shape.position.y = STANDING/2
	add_child(body_shape)
	camera = Camera3D.new()
	camera.name = "Eyes"
	camera.position.y = EYE
	camera.near = 0.045
	camera.far = 210
	camera.fov = 74
	add_child(camera)
	camera.current = true

func look(delta: Vector2) -> void:
	var d := delta * 0.0022 * sensitivity * lerpf(1.0,0.62,aim)
	rotation.y = wrapf(rotation.y - d.x,-PI,PI)
	pitch = clampf(pitch-d.y,-1.48,1.48)
	sway = (sway + d*0.27).limit_length(0.066)
	pose()

func pose() -> void:
	camera.rotation = Vector3(clampf(pitch+kick.y,-1.51,1.51),kick.x,hurt_roll*motion_scale)

func stand_clear() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var check := SphereShape3D.new()
	check.radius = RADIUS
	q.shape = check
	q.transform = Transform3D(Basis.IDENTITY,global_position+Vector3.UP*(STANDING-RADIUS))
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()

func drive(dt: float, can_aim: bool, target_fov := 54.0) -> void:
	var duck := Input.is_action_pressed("crouch")
	if crouching != duck and (duck or stand_clear()):
		crouching = duck
		capsule.height = CROUCHED if duck else STANDING
		body_shape.position.y = capsule.height/2
	var axis := Input.get_vector("walk_left","walk_right","walk_forward","walk_back")
	var ads := can_aim and Input.is_action_pressed("aim")
	sprinting = Input.is_action_pressed("sprint") and axis.y < -0.3 and not crouching and not ads
	aim = move_toward(aim,float(ads),dt*6.5)
	var speed := 6.35 if sprinting else (2.1 if crouching else 4.05)
	speed *= lerpf(1.0,0.61,aim)
	var target := transform.basis * Vector3(axis.x,0,axis.y)*speed
	var accel := 28.0 if is_on_floor() else 8.0
	var planar := Vector2(velocity.x,velocity.z).move_toward(Vector2(target.x,target.z),accel*dt)
	velocity.x = planar.x
	velocity.z = planar.y
	if is_on_floor():
		velocity.y = 5.7 if Input.is_action_just_pressed("jump") and not crouching else -0.4
	else:
		velocity.y -= GRAVITY*dt
	move_and_slide()
	pace = lerpf(pace,planar.length()/4.05 if is_on_floor() else 0.0,1-exp(-12*dt))
	gait += pace*dt*10.0
	if int(gait/PI) != last_step:
		last_step = int(gait/PI)
		if pace > 0.26 and is_on_floor():
			footstep.emit(sprinting)
	var bob := motion_scale*(1.0-aim*0.85)*pace
	camera.position.x = sin(gait)*0.019*bob
	camera.position.y = lerpf(camera.position.y, (1.005 if crouching else EYE)+cos(gait*2)*0.027*bob,1-exp(-17*dt))
	camera.fov = lerpf(74.0,target_fov,smoothstep(0.0,1.0,aim)) + maxf(0.0,pace-1.0)*3.3
	kick *= exp(-8.0*dt)
	hurt_roll *= exp(-9*dt)
	sway *= exp(-10*dt)
	interval += dt
	pose()
