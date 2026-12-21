@tool
extends RefCounted
## Build turned or milled profiles. All dimensions in board squares.
const STUDIO = preload("res://assets/grain/atelier.png")
const CHANNELS = preload("res://assets/grain/surfaces.png")
const FINISH = preload("res://shaders/finish.gdshader")
var cache: Dictionary = {}
var warmth := 0.0


func surface(color: String, metal := 0.0, roughness := .35, mode := 3) -> ShaderMaterial:
	var id := str(color, metal, roughness, mode)
	if cache.has(id):
		return cache[id]
	var mat := ShaderMaterial.new()
	mat.shader = FINISH
	mat.set_shader_parameter("pigment", Color(color))
	mat.set_shader_parameter("metal", metal)
	mat.set_shader_parameter("gloss", roughness)
	mat.set_shader_parameter("finish", mode)
	mat.set_shader_parameter("atelier", STUDIO)
	mat.set_shader_parameter("surfaces", CHANNELS)
	mat.set_shader_parameter("warmth", warmth)
	cache[id] = mat
	return mat


func set_warmth(value: float):
	warmth = value
	for mat in cache.values():
		mat.set_shader_parameter("warmth", warmth)


func brass() -> ShaderMaterial:
	return surface("f2b85b", .96, .165)


func bronze() -> ShaderMaterial:
	return surface("a96c36", .87, .34)


func walnut() -> ShaderMaterial:
	return surface("582f20", .09, .28, 1)


func solid(parent: Node, shape: Mesh, mat: Material, pos := Vector3.ZERO, shadow := false) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = mat
	instance.position = pos
	instance.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	parent.add_child(instance)
	return instance


func box(parent: Node, pos: Vector3, size: Vector3, mat: Material, shadow := false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return solid(parent, shape, mat, pos, shadow)


func plane(parent: Node, pos: Vector3, size: Vector2, mat: Material) -> MeshInstance3D:
	var shape := PlaneMesh.new()
	shape.size = size
	return solid(parent, shape, mat, pos)


func sphere(parent: Node, pos: Vector3, radii: Vector3, mat: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 1.
	shape.height = 2.
	shape.radial_segments = 24
	shape.rings = 12
	var result := solid(parent, shape, mat, pos)
	result.scale = radii
	return result


func _connect(st: SurfaceTool, ring: PackedVector3Array, next: PackedVector3Array):
	for i in ring.size():
		var j := (i + 1) % ring.size()
		for point in [ring[i], ring[j], next[i], next[i], ring[j], next[j]]:
			st.add_vertex(point)


func _build(st: SurfaceTool) -> Mesh:
	st.index()
	st.generate_normals()
	return st.commit()


## Cross section pairs [radius, elevation], tracing upwards along the outside.
func turned(parent: Node, pos: Vector3, profile: Array, mat: Material, sides := 64) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for k in range(0, profile.size(), 2):
		var ring := PackedVector3Array()
		for j in sides:
			var a := j * TAU / sides
			ring.append(Vector3(cos(a) * profile[k], profile[k + 1], sin(a) * profile[k]))
		if not previous.is_empty():
			_connect(st, previous, ring)
		previous = ring
	return solid(parent, _build(st), mat, pos)


func ring(
	parent: Node, pos: Vector3, radius: float, thickness: float, mat: Material, sides := 96
) -> MeshInstance3D:
	var points := []
	for i in 9:
		points.append(radius + thickness * cos(i * PI / 4.))
		points.append(thickness * sin(i * PI / 4.))
	return turned(parent, pos, points, mat, sides)


## Horizontal square moulding, mitered on all corners.
func border(parent: Node, profile: Array, mat: Material):
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0, profile.size() - 2, 2):
		var rings := []
		for k in [i, i + 2]:
			var r: float = profile[k]
			var h: float = profile[k + 1]
			var points := PackedVector3Array()
			for j in 4:
				var a := j * PI / 2.
				for n in 6:
					var b := a + float(n) * PI / 10.
					var corner := Vector3(sign(cos(a + .77)), 0, sign(sin(a + .77)))
					points.append(corner * (r - .064) + Vector3(cos(b) * .064, h, sin(b) * .064))
			rings.append(points)
		st.set_smooth_group(i)
		_connect(st, rings[0], rings[1])
	return solid(parent, _build(st), mat)


func bar(parent: Node, start: Vector3, end: Vector3, thickness: float, mat: Material):
	var center := (start + end) * .5
	var bar_mesh := box(parent, center, Vector3(thickness, thickness, start.distance_to(end)), mat)
	bar_mesh.quaternion = Quaternion(Vector3.BACK, (end - start).normalized())
	return bar_mesh
