@tool
extends Node3D
## One camera rig for the landing shot, game, orbit and analysis view.
signal frame_changed
const Armory = preload("res://scripts/armory.gd")
var armory := Armory.new()
var skin := 0
var tactical := false
@onready var classic_table := Node3D.new()
const Workshop = preload("res://scripts/workshop.gd")
const PIECE_SCENES = [
	null,
	preload("res://assets/pieces/pawn.glb"),
	preload("res://assets/pieces/knight.glb"),
	preload("res://assets/pieces/bishop.glb"),
	preload("res://assets/pieces/rook.glb"),
	preload("res://assets/pieces/queen.glb"),
	preload("res://assets/pieces/king.glb")
]
const CODES = preload("res://assets/type/Cinzel.woff")
const STONE = preload("res://shaders/inlay.gdshader")
const CONTACT = preload("res://shaders/shadow.gdshader")
const HEIGHTS = [0., .93, 1.41, 1.46, 1.13, 1.67, 1.87]
const RADII = [0., .30, .368, .359, .372, .392, .414]
const PIECE_MASK = 2
const Salon = preload("res://scripts/salon.gd")
const LENS_SHADER = preload("res://shaders/lens.gdshader")
@onready var room := Salon.new()
var lens := ShaderMaterial.new()
@onready var optical := MeshInstance3D.new()
var w := Workshop.new()
@onready var cam := Camera3D.new()
@onready var key := DirectionalLight3D.new()
@onready var reflected := Camera3D.new()
@onready var pool := SubViewport.new()
var pieces := {}
var shades := {}
var meshes := {}
var tiles: Array[MeshInstance3D] = []
var face := ShaderMaterial.new()
var cam_yaw := 0.0
var cam_pitch := 49.0
var cam_distance := 16.0
var cam_target := Vector3.ZERO
var env := Environment.new()
var show_reflections := true
var unit_size := 1.
@onready var root_board := Node3D.new()

# The editor and game use the very same meshes and materials. The room
# walls and post-process pass would obstruct the editor camera, so omit
# them there. Dynamic preview children are deliberately not serialized.
@export_group("Editor preview")
@export_enum("Moonlit Study", "Walnut", "Amethyst") var preview_finish := 0:
	set(value):
		preview_finish = value
		if Engine.is_editor_hint() and not tiles.is_empty():
			change_finish(value)


func _ready():
	if not Engine.is_editor_hint():
		return
	show_reflections = false
	assemble()
	room.set_process(false)
	optical.visible = false
	pool.render_target_update_mode = SubViewport.UPDATE_DISABLED
	face.set_shader_parameter("reflectivity", 0.)
	board_shot()
	populate(preload("res://rules.gd").new().b)
	change_finish(preview_finish)
	pose(deg_to_rad(16.5), 47.5, 20., Vector3(0, .06, .73), 31.)


func assemble():
	add_child(markers)
	_lighting()
	_mirror()
	_load_meshes()
	add_child(root_board)
	_board()
	add_child(classic_table)
	_table()
	add_child(room)
	room.build(w)
	_optics()
	pose(0., 49., 16., Vector3(0, .12, .7))


func _lighting():
	add_child(cam)
	cam.near = .055
	cam.far = 100.
	cam.current = not Engine.is_editor_hint()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("15242e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	cam.environment = env
	add_child(key)
	key.rotation_degrees = Vector3(-48., -117., 0.)
	key.light_color = Color("fff1d9")
	key.light_energy = .42
	key.shadow_enabled = true
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance = 28.
	key.shadow_normal_bias = 1.3
	key.shadow_bias = .05
	key.shadow_blur = 3.5
	key.light_cull_mask = 1 | PIECE_MASK


func _mirror():
	# Correct off-axis reflections. Invert the eye across the board and flip
	# its vertical basis to keep the reflected camera right handed.
	pool.name = "PolishedStone"
	pool.transparent_bg = true
	pool.handle_input_locally = false
	pool.render_target_update_mode = (
		SubViewport.UPDATE_DISABLED if Engine.is_editor_hint() else SubViewport.UPDATE_ONCE
	)
	pool.size = Vector2i(680, 384)
	pool.world_3d = get_viewport().world_3d
	pool.canvas_cull_mask = 0
	add_child(pool)
	pool.add_child(reflected)
	reflected.cull_mask = PIECE_MASK
	reflected.environment = env
	reflected.current = true
	reflected.near = .055
	reflected.far = 55.
	get_viewport().size_changed.connect(_resize_mirror)
	_resize_mirror()


func _resize_mirror():
	var s := get_viewport().get_visible_rect().size
	pool.size = Vector2i(720, maxi(220, roundi(720. * s.y / s.x)))
	reflect()


func reflect():
	frame_changed.emit()
	if not show_reflections:
		return
	var t := cam.global_transform
	var plane_flip := Vector3(1, -1, 1)
	reflected.global_transform = Transform3D(
		Basis(t.basis.x * plane_flip, -t.basis.y * plane_flip, t.basis.z * plane_flip), t.origin * plane_flip
	)
	reflected.fov = cam.fov
	pool.render_target_update_mode = SubViewport.UPDATE_ONCE


func pose(yaw: float, pitch: float, dist: float, target: Vector3, fov := 34.):
	cam_yaw = yaw
	cam_pitch = pitch
	cam_distance = dist
	cam_target = target
	var rad := deg_to_rad(pitch)
	cam.fov = fov
	cam.position = target + dist * Vector3(sin(yaw) * cos(rad), sin(rad), cos(yaw) * cos(rad))
	cam.look_at(target)
	room.sightline(cam.position)
	lens.set_shader_parameter("distance_to_plane", dist)
	lens.set_shader_parameter("aperture", (1. - smoothstep(4., 11., dist)) * .87)
	reflect()


func _load_meshes():
	for code in range(1, 7):
		var scene: Node = PIECE_SCENES[code].instantiate()
		var instance: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
		meshes[code] = instance.mesh
		scene.free()


func _board():
	var gold := w.brass()
	var wood := w.walnut()
	var ox := w.surface("1d1313", .24, .35, 1)
	var dark := w.surface("170f0d", .33, .31)
	var rail := w.surface("3b2017", .18, .2, 1)
	w.border(
		root_board,
		[
			4.60,
			-.48,
			4.64,
			-.43,
			4.64,
			-.375,
			4.59,
			-.343,
			4.547,
			-.319,
			4.534,
			-.284,
			4.534,
			-.212,
			4.55,
			-.188,
			4.60,
			-.154,
			4.604,
			-.134,
			4.604,
			-.07,
			4.563,
			-.028,
			4.537,
			-.012,
			4.,
			-.012
		],
		wood
	)
	w.border(root_board, [4.617, -.398, 4.647, -.391, 4.647, -.367, 4.637, -.36, 4.605, -.353], gold)
	w.border(root_board, [4.536, -.297, 4.543, -.289, 4.543, -.218, 4.54, -.205], ox)
	w.border(root_board, [4.60, -.142, 4.61, -.139, 4.61, -.105, 4.6, -.101], gold)
	w.border(root_board, [4.55, -.019, 4.532, -.004, 4.491, -.004, 4.482, -.012], gold)
	w.border(root_board, [4.483, -.012, 4.444, .002, 4.099, .002, 4.08, -.006], rail)
	w.border(root_board, [4.453, .002, 4.437, .007, 4.417, .007, 4.414, .0], gold)
	w.border(root_board, [4.38, .003, 4.373, .003], w.bronze())
	w.border(root_board, [4.145, .003, 4.138, .003], w.bronze())
	w.border(root_board, [4.095, -.003, 4.084, .003, 4.04, .003, 4.031, -.006], gold)
	w.border(root_board, [4.037, -.01, 4.031, .001, 4.002, .001, 3.999, -.026], dark)
	w.box(root_board, Vector3(0, -.196, 0), Vector3(8.55, .366, 8.55), dark)
	for side in [-1, 1]:
		for k in 8:
			for by_file in [true, false]:
				var mark := Label3D.new()
				mark.text = "ABCDEFGH"[k] if by_file else str(k + 1)
				mark.position = (
					Vector3(k - 3.5, .009, 4.254 * side) if by_file else Vector3(-4.254 * side, .009, 3.5 - k)
				)
				mark.rotation = Vector3(-PI / 2, 0, 0 if side == 1 else PI)
				mark.font = CODES
				mark.font_size = 64
				mark.pixel_size = .0042
				mark.outline_size = 0
				mark.modulate = Color("f1cf8a")
				mark.shaded = false
				mark.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				root_board.add_child(mark)
		for k in range(-3, 4):
			for p in [Vector3(k, .006, 4.254 * side), Vector3(4.254 * side, .006, k)]:
				w.box(root_board, p, Vector3(.038, .01, .038), w.bronze()).rotation.y = PI / 4
		for other in [-1, 1]:
			var corner := Vector3(4.259 * side, .01, 4.259 * other)
			w.box(root_board, corner, Vector3(.286, .016, .286), gold).rotation.y = PI / 4
			w.box(root_board, corner + Vector3.UP * .01, Vector3(.251, .016, .251), dark).rotation.y = PI / 4
			w.box(root_board, corner + Vector3.UP * .02, Vector3(.179, .008, .179), gold)
			w.box(root_board, corner + Vector3.UP * .025, Vector3(.124, .01, .124), dark).rotation.y = PI / 4
			w.sphere(root_board, corner + Vector3.UP * .033, Vector3(.052, .02, .052), gold)
	face.shader = STONE
	face.set_shader_parameter("surfaces", w.CHANNELS)
	face.set_shader_parameter("mirror", pool.get_texture())
	for i in 64:
		var tile := w.box(root_board, square(i) - Vector3.UP * .026, Vector3(.998, .052, .998), face)
		tiles.append(tile)


func _table():
	var leather := w.surface("18282c", .03, .84, 2)
	w.turned(classic_table, Vector3.ZERO, [9.8, -.99, 9.8, -.56, 9.71, -.47, 0., -.47], leather, 128)
	for r in [6.58, 6.63, 7.05, 7.09, 9.22, 9.34]:
		w.ring(
			classic_table, Vector3(0, -.469, 0), r, .012 if r == 6.58 or r == 7.09 else .005, w.bronze(), 192
		)
	w.turned(
		classic_table,
		Vector3.ZERO,
		[9.78, -1., 9.93, -.88, 9.93, -.67, 9.86, -.53, 9.72, -.465, 9.39, -.465, 9.376, -.48],
		w.walnut(),
		144
	)
	w.ring(classic_table, Vector3(0, -.461, 0), 9.39, .031, w.brass(), 144)


func uniform_set(index: int, rebuild := true):
	if index == skin:
		return
	finish_motion()
	skin = clampi(index, 0, 4)
	hits.clear()
	if rebuild and not pieces.is_empty():
		var layout := []
		layout.resize(81 if tactical else 64)
		layout.fill(0)
		for i in pieces:
			if i < layout.size():
				layout[i] = pieces[i].get_meta("code")
		populate(layout)
	reflect()


func battlefield(enabled: bool):
	tactical = enabled
	lens.set_shader_parameter("aerial", 1. if enabled else 0.)
	root_board.visible = not enabled
	classic_table.visible = not enabled
	room.visible = not enabled
	room.set_process(not enabled and not fast)
	cam.far = 170. if enabled else 100.
	key.directional_shadow_max_distance = 34. if enabled else 28.
	reflect()


func square(i: int) -> Vector3:
	if tactical:
		return Vector3(i % 9 - 4., 0., 4. - i / 9)
	return Vector3(i % 8 - 3.5, 0., 3.5 - i / 8)


func spawn_piece(code: int, index: int) -> MeshInstance3D:
	var kind := absi(code)
	var m := MeshInstance3D.new()
	m.name = "Man_%d" % index
	m.mesh = armory.mesh(kind) if skin == 4 else meshes[kind]
	m.position = square(index)
	m.scale = Vector3.ONE * unit_size
	m.layers = PIECE_MASK
	m.set_meta("code", code)
	for surface in m.mesh.get_surface_count():
		var type: String = m.mesh.surface_get_material(surface).resource_name
		m.set_surface_override_material(surface, armory.material(w, type, code > 0, skin, tactical))
	if skin == 4 and kind != 2:
		m.rotation.y = PI if code > 0 else 0.
	if kind == 2:
		m.rotation.y = (.31 if index % 8 < 4 else PI - .31) * sign(code)
	if kind == 3 and skin != 4:
		m.rotation.y = .15 if code > 0 else PI + .15
	add_child(m)
	var shade := ShaderMaterial.new()
	shade.shader = CONTACT
	shade.set_shader_parameter("radius", unit_size * RADII[kind])
	shade.render_priority = -5
	shades[index] = w.plane(self, square(index) + Vector3.UP * .003, Vector2(2, 2), shade)
	pieces[index] = m
	return m


func populate(board: Array):
	finish_motion()
	mark(-1, [], [], -1)
	for n in pieces.values() + shades.values():
		n.queue_free()
	pieces.clear()
	shades.clear()
	for i in board.size():
		if board[i]:
			spawn_piece(board[i], i)
	reflect()


func _optics():
	var shape := QuadMesh.new()
	shape.size = Vector2(2., 2.)
	lens.shader = LENS_SHADER
	lens.render_priority = -100
	optical.mesh = shape
	optical.material_override = lens
	optical.extra_cull_margin = 128.
	optical.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cam.add_child(optical)
	optical.position.z = -1.


const MARK = preload("res://shaders/mark.gdshader")
const MENU_LAYOUT = {
	2: -1,
	7: -1,
	9: 1,
	13: 2,
	19: -6,
	22: 1,
	25: -1,
	30: 4,
	32: -3,
	34: 5,
	37: -4,
	40: 6,
	41: 1,
	43: 1,
	46: -1,
	48: -1,
	50: -1,
	52: -1,
	55: -2
}
@onready var markers := Node3D.new()
var marker_hover: MeshInstance3D
var route: MeshInstance3D
var lit_unit: MeshInstance3D
var lit_original: Array = []
var hits := {}
var fast := false
var animations := {}
var owner_of_lift := -1
var page := 0


func menu_layout():
	unit_size = 1.
	var board := []
	for i in 64:
		board.append(MENU_LAYOUT.get(i, 0))
	populate(board)
	pieces[13].rotation.y = PI + .3
	menu_shot(0.)


func menu_shot(phase: float):
	var ratio: Vector2 = get_viewport().get_visible_rect().size
	var aspect := ratio.aspect()
	var yaw := .66 + .045 * sin(phase * .37)
	var focus := Vector3(.774, .811, 3.04)
	var displacement := clampf((aspect - 1.777) * .96, -.61, 1.4)
	focus -= Vector3(cos(yaw), 0, -sin(yaw)) * displacement
	pose(yaw, 8.55 + .66 * sin(phase * .5), 5.12 + .07 * sin(phase * .32), focus, 25.2)
	lens.set_shader_parameter("cinematic", 1.)
	lens.set_shader_parameter("distance_to_plane", cam.global_position.distance_to(Vector3(1.5, .87, 2.5)))
	lens.set_shader_parameter("vignette", .49)
	lens.set_shader_parameter("aperture", 1.)


func board_shot():
	unit_size = .92
	lens.set_shader_parameter("cinematic", 0.)
	lens.set_shader_parameter("vignette", .29)


func change_finish(choice: int):
	frame_changed.emit()
	page = choice
	var heat := [0., .87, .26][choice] as float
	w.set_warmth(heat)
	room.daylight(heat)
	key.light_color = [Color("fff1d9"), Color("ffdeaf"), Color("f1eafb")][choice]
	face.set_shader_parameter("warmth", heat)
	face.set_shader_parameter("alt_board", 1. if choice == 1 else 0.)
	face.set_shader_parameter("jade", Color("3d354b") if choice == 2 else Color("1e4045"))
	face.set_shader_parameter("ash", Color("c6c3bb") if choice == 2 else Color("c3b28f"))


func quality(high: bool):
	key.shadow_enabled = true
	show_reflections = high
	face.set_shader_parameter("reflectivity", 1. if high else 0.)
	lens.set_shader_parameter("samples", 68 if high else 12)
	get_viewport().msaa_3d = Viewport.MSAA_4X if high else Viewport.MSAA_DISABLED
	if high:
		reflect()


func _mark(i: int, tint: Color, alpha: float, which: int):
	if not markers.is_inside_tree():
		add_child(markers)
	var mat := ShaderMaterial.new()
	mat.shader = MARK
	mat.render_priority = 3 if which == 5 else 1
	mat.set_shader_parameter("mode", which)
	mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))
	mat.set_shader_parameter("tint_alpha", alpha)
	mat.set_shader_parameter("drift", 0. if fast else 1.)
	return w.plane(markers, square(i) + Vector3.UP * .008, Vector2(.995, .995), mat)


func hover(i: int):
	frame_changed.emit()
	if is_instance_valid(marker_hover):
		marker_hover.queue_free()
	marker_hover = null
	if i >= 0:
		marker_hover = _mark(i, Color("ffe4a0"), .116, 5)


func mark(selected: int, legal: Array, last: Array, checked: int):
	frame_changed.emit()
	route = null
	_light_selection(selected)
	for n in markers.get_children():
		n.queue_free()
	marker_hover = null
	for i in last:
		if i != selected and i != checked:
			_mark(i, Color("dfad47"), .30, 0)
	if selected >= 0:
		_mark(selected, Color("ffce5a"), .39, 3)
	for i in legal:
		if pieces.has(i):
			_mark(i, Color("ff7151"), .26, 2)
		else:
			_mark(i, Color("6bf7c7"), .10, 1)
	if checked >= 0:
		_mark(checked, Color("ff4939"), .34, 4)
	if owner_of_lift != selected:
		if pieces.has(owner_of_lift) and not animations.has(owner_of_lift):
			pieces[owner_of_lift].position = square(owner_of_lift)
		owner_of_lift = selected
		if selected >= 0 and not animations.has(selected):
			pieces[selected].position = square(selected) + Vector3.UP * .092
		reflect()


func floor_at(screen_position: Vector2):
	return Plane(Vector3.UP, 0.).intersects_ray(
		cam.project_ray_origin(screen_position), cam.project_ray_normal(screen_position)
	)


func square_at(screen_position: Vector2) -> int:
	var p = floor_at(screen_position)
	if tactical:
		if p == null or absf(p.x) >= 4.5 or absf(p.z) >= 4.5:
			return -1
		return floori(p.x + 4.5) + 9 * floori(4.5 - p.z)
	if p == null or absf(p.x) >= 4. or absf(p.z) >= 4.:
		return -1
	return clampi(floori(p.x + 4.), 0, 7) + 8 * clampi(floori(4. - p.z), 0, 7)


func pick(screen_position: Vector2, omit := -1) -> int:
	# Use the actual solid triangles in object-local space. In particular,
	# clicking through the gap in a crown shouldn't hit its bounding box.
	var origin := cam.project_ray_origin(screen_position)
	var ray := cam.project_ray_normal(screen_position)
	var nearest := INF
	var found := -1
	for i in pieces:
		if i == omit:
			continue
		var piece: MeshInstance3D = pieces[i]
		if piece.scale.x < .02:
			continue
		var inv := piece.global_transform.affine_inverse()
		var start: Vector3 = inv * origin
		var dir: Vector3 = inv.basis * ray
		if not piece.get_aabb().intersects_ray(start, dir):
			continue
		var kind := absi(piece.get_meta("code"))
		if not hits.has(kind):
			hits[kind] = piece.mesh.generate_triangle_mesh()
		var result: Dictionary = hits[kind].intersect_ray(start, dir)
		if result.is_empty():
			continue
		var d := origin.distance_squared_to(piece.global_transform * result.position)
		if d < nearest:
			nearest = d
			found = i
	return found if found >= 0 else square_at(screen_position)


func drag_piece(i: int, pos: Vector2):
	if not pieces.has(i):
		return
	var floor_point = floor_at(pos)
	if floor_point == null:
		return
	var edge := 4.3 if tactical else 3.8
	floor_point.x = clampf(floor_point.x, -edge, edge)
	floor_point.z = clampf(floor_point.z, -edge, edge)
	pieces[i].position = floor_point + Vector3.UP * .13
	shades[i].position = floor_point + Vector3.UP * .003
	reflect()


func snap(i: int):
	if not pieces.has(i):
		return
	pieces[i].position = square(i) + Vector3.UP * (.092 if i == owner_of_lift else 0.)
	shades[i].position = square(i) + Vector3.UP * .003
	reflect()


func _topple(t: float, node: Node3D, shade: Node3D, start: Transform3D, direction: Vector3):
	# Rotate around the rim of the foot as it tips, then slide out of the
	# capture square. The contact shadow follows until the final dissolve.
	var a := minf(1., t / .76)
	var angle := 1.42 * a * a - .11 * sin(maxf(t - .76, 0.) * 13.)
	var axis := Vector3.UP.cross(direction).normalized()
	var pivot := direction * .29
	var tumble := Basis(axis, angle)
	var factor := 1. - .997 * smoothstep(.38, 1., t)
	var origin := start.origin + direction * (.46 * sin(t * PI * .5)) + (pivot - tumble * pivot) * factor
	node.transform = Transform3D((tumble * start.basis).scaled(Vector3.ONE * factor), origin)
	shade.position = Vector3(origin.x, .004, origin.z)
	shade.scale = Vector3.ONE * factor
	frame_changed.emit()


func _remove(i: int, animated: bool, direction := Vector3.RIGHT):
	if not pieces.has(i):
		return
	var victim: Node3D = pieces[i]
	var shade: Node3D = shades[i]
	pieces.erase(i)
	shades.erase(i)
	if animated:
		var tween := victim.create_tween()
		tween.tween_method(_topple.bind(victim, shade, victim.transform, direction), 0., 1., .34)
		tween.chain().tween_callback(victim.queue_free)
		tween.tween_callback(shade.queue_free)
	else:
		victim.queue_free()
		shade.queue_free()


func finish_motion():
	# A quick reply from the other peer can arrive before the tween ends.
	for i in animations.keys():
		var info: Array = animations[i]
		info[0].kill()
		_land(i, info[1])
	reflect()


func _land(i: int, new_code: int):
	animations.erase(i)
	if not pieces.has(i):
		return
	if pieces[i].get_meta("code") != new_code:
		_remove(i, false)
		spawn_piece(new_code, i)
	snap(i)


func _step(t: float, index: int, start: Vector3, lift: float):
	if not pieces.has(index):
		return
	var pos = start.lerp(square(index), t)
	pos.y += lift * sin(t * PI)
	pieces[index].position = pos
	shades[index].position = Vector3(pos.x, .003, pos.z)
	reflect()


func _relocate(i: int, j: int, new_code: int, dragging: bool):
	var traveler: MeshInstance3D = pieces[i]
	var origin := traveler.position
	var knight := absi(traveler.get_meta("code")) == 2
	pieces[j] = traveler
	shades[j] = shades[i]
	pieces.erase(i)
	shades.erase(i)
	if fast:
		_land(j, new_code)
		return
	var tween := traveler.create_tween()
	animations[j] = [tween, new_code]
	var height := .045 if dragging else (1.12 if knight else .23)
	var duration := .13 if dragging else (.39 if knight else .25)
	tween.tween_method(_step.bind(j, origin, height), 0., 1., duration).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)
	tween.tween_callback(_land.bind(j, new_code))


func execute(i: int, j: int, board: Array, dragging := false):
	finish_motion()
	owner_of_lift = -1
	var kind := absi(pieces[i].get_meta("code"))
	if kind == 6 and absi(j - i) == 2:
		var r := i + 3 if j > i else i - 4
		var target := i + signi(j - i)
		_relocate(r, target, board[target], false)
	if pieces.has(j):
		_remove(j, not fast, (square(j) - square(i)).normalized())
	elif kind == 1 and i % 8 != j % 8:
		_remove((i / 8) * 8 + j % 8, not fast, (square(j) - square(i)).normalized())
	_relocate(i, j, board[j], dragging)
	reflect()


func _light_selection(index: int):
	if is_instance_valid(lit_unit):
		for i in lit_original.size():
			lit_unit.set_surface_override_material(i, lit_original[i])
	lit_original.clear()
	lit_unit = null
	if not pieces.has(index):
		return
	lit_unit = pieces[index]
	for n in lit_unit.mesh.get_surface_count():
		var source: ShaderMaterial = lit_unit.get_surface_override_material(n)
		lit_original.append(source)
		var warm = source.duplicate()
		warm.set_shader_parameter("selected", .68)
		lit_unit.set_surface_override_material(n, warm)


# Tapered ribbon in board space so an indicated move remains attached to
# the correct square through every orbit, flip, zoom, and window resize.
func trace(a: int, b: int, suggested := false):
	if is_instance_valid(route):
		route.queue_free()
	route = null
	frame_changed.emit()
	if a < 0 or b < 0 or a == b:
		return
	var start = square(a)
	var dir: Vector3 = square(b) - start
	var len := dir.length()
	dir = dir.normalized()
	var cross := dir.cross(Vector3.UP)
	var end := len - (.33 if pieces.has(b) else .115)
	var head := minf(.24, (end - .27) * .6)
	var path = ImmediateMesh.new()
	var mat = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.render_priority = 6
	mat.albedo_color = Color("ffd774ed") if suggested else Color("79f1d0d8")
	path.surface_begin(Mesh.PRIMITIVE_TRIANGLES, mat)
	var stem := .045 if suggested else .032
	var border := head * .62
	var cut := end - head
	for point in [
		Vector2(.26, -stem),
		Vector2(cut, -stem),
		Vector2(cut, stem),
		Vector2(.26, -stem),
		Vector2(cut, stem),
		Vector2(.26, stem),
		Vector2(cut, -border),
		Vector2(cut, border),
		Vector2(end, 0)
	]:
		path.surface_add_vertex(start + dir * point.x + cross * point.y + Vector3.UP * .021)
	path.surface_end()
	route = MeshInstance3D.new()
	route.mesh = path
	route.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	markers.add_child(route)
