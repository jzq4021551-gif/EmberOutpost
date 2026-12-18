extends CanvasLayer

## A transparent, independent world keeps the arms in front of nearby walls.
const WeaponArt := preload("res://combat/weapon_art.gd")
const Survivor := preload("res://combat/survivor.gd")
const Geo := preload("res://art/geometry.gd")
var owner_player: Survivor
var stage: SubViewport
var space: Node3D
var window: TextureRect
var models: Array[Dictionary] = []
var flash: OmniLight3D
var brass_mesh: ArrayMesh
var shell_pool: Array[MeshInstance3D] = []
var burst := 0.0
var shot_jitter := 0.0
var rng := RandomNumberGenerator.new()
var weapon_time := 0.0

func _ready() -> void:
	name = "FirstPerson"
	layer = 2
	process_mode = Node.PROCESS_MODE_PAUSABLE
	stage = SubViewport.new()
	stage.transparent_bg = true
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_4X
	stage.handle_input_locally = false
	add_child(stage)
	window = TextureRect.new()
	window.texture = stage.get_texture()
	window.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	window.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	get_viewport().size_changed.connect(_resize)
	_resize()
	space = Node3D.new()
	stage.add_child(space)
	var camera := Camera3D.new()
	camera.near = .012
	camera.far = 3.0
	camera.fov = 61.0
	space.add_child(camera)
	var ambient := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0,0,0,0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a8cbdf")
	env.ambient_light_energy = .83
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	ambient.environment = env
	space.add_child(ambient)
	_key_light(Vector3(-39,39,0),Color("b3d7f3"),1.024)
	_key_light(Vector3(-14,-129,0),Color("ffb16a"),2.07)
	flash = OmniLight3D.new()
	flash.light_color = Color("ffac48")
	flash.omni_range = 1.5
	flash.omni_attenuation = 1.3
	flash.visible = false
	space.add_child(flash)
	var art := WeaponArt.new()
	for i in 2:
		var m := art.assemble(i)
		space.add_child(m.root)
		models.append(m)
		m.root.visible = false
	var g := Geo.new()
	g.rod(Vector3(0,-.016,0),Vector3(0,.016,0),.006,Color("e3a843"),9)
	g.rod(Vector3(0,-.017,0),Vector3(0,-.015,0),.007,Color("a6672d"),9)
	g.rod(Vector3(0,.016,0),Vector3(0,.0165,0),.005,Color("493523"),9)
	brass_mesh = g.bake()
	for i in 8:
		var shell := MeshInstance3D.new()
		shell.mesh = brass_mesh
		shell.visible = false
		space.add_child(shell)
		shell_pool.append(shell)
	set_enabled(false)

func _key_light(degrees: Vector3, color: Color, energy: float) -> void:
	var node := DirectionalLight3D.new()
	node.rotation_degrees = degrees
	node.light_energy = energy
	node.light_color = color
	space.add_child(node)

func _resize() -> void:
	var screen := get_viewport().get_window().size
	var fraction := minf(1.0,1800.0/maxi(1,screen.x))
	stage.size = Vector2i(maxi(8,int(screen.x*fraction)),maxi(8,int(screen.y*fraction)))

func bind(player: Survivor) -> void:
	owner_player = player
	if player:
		player.shot.connect(_on_shot)
		for slot in models.size():
			var m := models[slot]
			m.flash.position = m.tip
			for id: String in m.devices:
				var device: MeshInstance3D = m.devices[id]
				device.visible = id==player.mods[slot]
				if device.visible:
					m.flash.position.z += device.get_aabb().position.z*device.scale.z
		weapon_time = 0
		burst = 0
		for shell in shell_pool:
			shell.visible = false
	set_enabled(player!=null)
	if player:
		_update_pose(0)

func set_enabled(active: bool) -> void:
	visible = active
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_DISABLED
	set_process(active)

func _on_shot(slot: int) -> void:
	burst = .049
	shot_jitter = rng.randf_range(-1.0,1.0)
	models[slot].flash.rotation.z = rng.randf_range(-PI,PI)
	for shell in shell_pool:
		if not shell.visible:
			shell.visible = true
			shell.position = models[slot].root.position+Vector3(.054,.026,-.053)
			shell.rotation = Vector3(.4,-2.7,shot_jitter+.793)
			shell.set_meta("velocity",Vector3(rng.randf_range(1.6,2.32),rng.randf_range(1.02,1.46),rng.randf_range(.04,.379)))
			break

func _process(dt: float) -> void:
	if not is_instance_valid(owner_player):
		return
	_update_pose(dt)
	for shell in shell_pool:
		if shell.visible:
			var v: Vector3 = shell.get_meta("velocity")
			v.y -= dt*9.1
			shell.position += v*dt
			shell.rotation += Vector3(19,5,29)*dt
			shell.set_meta("velocity",v)
			if shell.position.x>1.244 or shell.position.y<-.51:
				shell.visible = false
	burst = maxf(0,burst-dt)

func _update_pose(dt: float) -> void:
	var p := owner_player
	weapon_time += dt
	var slot := p.equipped
	var m := models[slot]
	var rifle := slot==1
	models[1-slot].root.visible = false
	m.root.visible = true
	var ads := smoothstep(0,1,p.aim)
	var idle := (1.0-ads)*p.motion_scale
	var rise := smoothstep(0,.41,weapon_time)
	var lower := sin(p.swap_left/p.SWAP_TIME*PI) + (1-rise)
	var progress := p.reload_progress
	var load_anim := smoothstep(0,.22,progress)*(1-smoothstep(.67,1,progress))
	var out := smoothstep(.18,.42,progress)*(1-smoothstep(.49,.742,progress))
	var support := smoothstep(.01,.32,progress)*(1-smoothstep(.694,.961,progress))
	var kick := exp(-p.last_shot*(20.0 if rifle else 16.0))
	var recoil := (1.0-.73*ads)*kick*p.recoil_scale
	var sprint := clampf((p.pace-1.05)*2.0,0,1)*idle
	var thrust := 1.0-p.bash_left/p.BASH_TIME
	var swing := smoothstep(.04,.32,thrust)*(1-smoothstep(.32,.938,thrust))
	var wind := sin(smoothstep(0,.287,thrust)*PI)
	var center := Vector3(.176,-.156,-.396) if rifle else Vector3(.129,-.132,-.36)
	var sight := Vector3(0,-.118,-.282) if rifle else Vector3(0,-.060,-.382)
	center = center.lerp(sight,ads)
	var angle := Vector3(.077,.159,-.047) if rifle else Vector3(.082,.19,-.09)
	angle = angle.lerp(Vector3.ZERO,ads)
	var shift := Vector3(sin(p.gait)*.012*p.pace,cos(p.gait*2)*.008*p.pace+sin(p.interval*2.33)*.0031,0)
	center += (shift+Vector3(-p.sway.x,-p.sway.y,0)*.478)*idle
	angle += Vector3(-p.sway.y,p.sway.x,-p.sway.x*1.56+sin(p.gait)*p.pace*.019)*idle
	center += Vector3(-.07,-.292,.063)*lower
	angle += Vector3(-.636,-.184,.361)*lower
	center += Vector3(-.066,-.057,.007)*load_anim + Vector3(.004,.017,0)*sin(progress*TAU)*load_anim
	angle += Vector3(.338,.265,-.652)*load_anim
	m.magazine.position = Vector3(-.023,-.299,.068)*out
	m.left.position = Vector3(-.031,-.045,.186 if rifle else .037)*support + Vector3(-.008,-.236,.007)*out
	m.left.rotation.x = -.147*support
	center += Vector3(-.018,-.055,.017)*sprint
	angle += Vector3(-.112,.407,.19)*sprint
	center += Vector3(.041,-.027,.026)*wind+Vector3(-.166,.1,-.136)*swing
	angle += Vector3(-.19,-.35,.14)*wind+Vector3(-.124,.89,1.23)*swing
	center += Vector3(.004*shot_jitter,.008,.045)*recoil
	angle += Vector3(.063 if rifle else .159,.018*shot_jitter,.02*shot_jitter)*recoil
	m.action.position.z = .038*maxf(0,1-p.last_shot/.087)
	if not rifle and p.ammo[0]==0:
		m.action.position.z = .032
	m.root.position = center
	m.root.rotation = angle
	var suppressed := p.mods[slot]=="suppressor"
	m.flash.visible = burst>0
	var plume := Vector3.ONE
	if suppressed:
		plume *= .37
	elif p.mods[slot]=="brake":
		# Send the flash sideways through the slots instead of across the sight.
		m.flash.rotation.z = shot_jitter*.12
		plume = Vector3(1.67,.83,.9)
	m.flash.scale = plume*(.29 if ads>.6 else .66)*(.52+burst*10)
	flash.visible = burst>0
	flash.light_energy = (5.0 if suppressed else 25.0)*burst
	flash.position = center+Vector3(-.089,.108,-.471) if p.mods[slot]=="standard" else m.root.transform*m.flash.position
