extends RefCounted

## Small meshes are packed together per rigid part. All points are in meters.
## Outward faces are specified counterclockwise and emitted in Godot winding.
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var frame := Transform3D.IDENTITY
static var solid: StandardMaterial3D
static var lit: StandardMaterial3D

static func material(bright: bool) -> StandardMaterial3D:
	if not solid:
		solid = StandardMaterial3D.new()
		solid.vertex_color_use_as_albedo = true
		solid.vertex_color_is_srgb = true
		solid.roughness = 0.78
		solid.metallic_specular = 0.32
		lit = solid.duplicate()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.emission_enabled = true
		lit.emission = Color.WHITE
		lit.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		lit.emission_energy_multiplier = 1.85
	return lit if bright else solid

func place(pos: Vector3, yaw := 0.0) -> void:
	frame = Transform3D(Basis(Vector3.UP, yaw), pos)

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	var n := vertices.size()
	var normal := frame.basis * ((b-a).cross(c-a)).normalized()
	vertices.append(frame * a)
	vertices.append(frame * b)
	vertices.append(frame * c)
	vertices.append(frame * d)
	for k in 4:
		normals.append(normal)
		colors.append(color)
	indices.append_array(PackedInt32Array([n,n+2,n+1,n,n+3,n+2]))

func tri(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	var n := vertices.size()
	var normal := frame.basis * ((b-a).cross(c-a)).normalized()
	for p: Vector3 in [a, b, c]:
		vertices.append(frame * p)
		normals.append(normal)
		colors.append(color)
	indices.append_array(PackedInt32Array([n,n+2,n+1]))

func box(center: Vector3, size: Vector3, color: Color, axes := Basis.IDENTITY) -> void:
	var x := axes.x * size.x * 0.5
	var y := axes.y * size.y * 0.5
	var z := axes.z * size.z * 0.5
	var p := center-x-y-z
	var a := p+2*x
	var b := a+2*z
	var c := p+2*z
	var h := y*2
	quad(c,b,b+h,c+h,color)
	quad(a,p,p+h,a+h,color)
	quad(b,a,a+h,b+h,color)
	quad(p,c,c+h,p+h,color)
	quad(c+h,b+h,a+h,p+h,color)
	quad(p,a,b,c,color)

static func along(axis: Vector3) -> Basis:
	var y := axis.normalized()
	var x := (Vector3.RIGHT if absf(y.z) > 0.98 else Vector3.BACK).cross(y).normalized()
	return Basis(x, y, x.cross(y))

func beam(a: Vector3, b: Vector3, w: float, d: float, color: Color) -> void:
	if a.is_equal_approx(b):
		return
	box((a+b)*0.5, Vector3(w,a.distance_to(b),d),color,along(b-a))

func rod(a: Vector3, b: Vector3, radius: float, color: Color, sides := 8, end_radius := -1.0) -> void:
	if a.is_equal_approx(b):
		return
	var axes := along(b-a)
	if end_radius < 0:
		end_radius = radius
	for i in sides:
		var t := TAU*i/sides
		var u := TAU*(i+1)/sides
		var v := axes.x*cos(t)+axes.z*sin(t)
		var w := axes.x*cos(u)+axes.z*sin(u)
		quad(a+w*radius,a+v*radius,b+v*end_radius,b+w*end_radius,color)
		tri(b,b+w*end_radius,b+v*end_radius,color)
		tri(a,a+v*radius,a+w*radius,color)

## Two elliptical rings form a faceted tapered volume (coats, gloves, car roofs).
func taper(a: Vector3, b: Vector3, lower: Vector2, upper: Vector2, color: Color, sides := 8, phase := PI/8.0) -> void:
	for i in sides:
		var t := TAU*i/sides+phase
		var u := TAU*(i+1)/sides+phase
		var v := Vector3(cos(t),0,sin(t))
		var w := Vector3(cos(u),0,sin(u))
		var r1 := Vector3(lower.x,0,lower.y)
		var r2 := Vector3(upper.x,0,upper.y)
		quad(a+w*r1,a+v*r1,b+v*r2,b+w*r2,color)
		tri(b,b+w*r2,b+v*r2,color)
		tri(a,a+v*r1,a+w*r1,color)

func ellipsoid(pos: Vector3, radius: Vector3, color: Color, sides := 8, stacks := 5) -> void:
	for j in stacks:
		var t := (float(j)/stacks - 0.5)*PI
		var u := (float(j+1)/stacks - 0.5)*PI
		var r := Vector2(radius.x,radius.z)
		taper(pos+Vector3.UP*radius.y*sin(t),pos+Vector3.UP*radius.y*sin(u), r*maxf(0.002,cos(t)),r*maxf(0.002,cos(u)),color,sides)

func bake(bright := false, override_material: Material = null) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if vertices.is_empty():
		return mesh
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0, override_material if override_material else material(bright))
	return mesh

func build(parent: Node3D, title := "Geometry", bright := false, override_material: Material = null) -> MeshInstance3D:
	if vertices.is_empty():
		return null
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = bake(bright, override_material)
	if bright:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node
