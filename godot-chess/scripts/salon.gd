@tool
extends Node3D
## Circular reading room, the brass instruments, candlesticks and leather bindings.
const Workshop = preload("res://scripts/workshop.gd")
const Glow = preload("res://shaders/aura.gdshader")
const Glass = preload("res://shaders/window.gdshader")
const Shade = preload("res://shaders/shadow.gdshader")
const Scenery = preload("res://scripts/scenery.gd")
var gallery: Node3D
var scenery := Scenery.new()
var w: Workshop
var backdrop := ShaderMaterial.new()
var flames := []
var clock: Node3D
var lamp: Node3D
var light_level := 1.
var mood := 0.
var brass: Material
var old: Material
var ebony: Material
var soot: Material
var illuminated: Material
var rnd := RandomNumberGenerator.new()


func build(workshop: Workshop):
	w = workshop
	rnd.seed = 77
	brass = w.brass()
	old = w.bronze()
	ebony = w.surface("30211e", .1, .41, 1)
	soot = w.surface("0e151b", .25, .39)
	illuminated = _emitter("ffcf79")
	_dial()
	_candelabrum()
	_hourglass()


func _emitter(color: String):
	var m = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color)
	return m


func _aura(parent: Node3D, where: Vector3, size: float, power: float):
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat = ShaderMaterial.new()
	mat.shader = Glow
	mat.render_priority = 5
	mat.set_shader_parameter("strength", power)
	mat.set_shader_parameter("seed", rnd.randf() * 34.)
	var flare := w.solid(parent, quad, mat, where)
	flare.extra_cull_margin = size
	return flare


func _node(parent: Node3D, pos: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	return n


func _shade(parent: Node3D, pos: Vector3, size: Vector2, radius: float):
	var shade := ShaderMaterial.new()
	shade.shader = Shade
	shade.set_shader_parameter("radius", radius)
	shade.render_priority = -6
	return w.plane(parent, pos + Vector3.UP * .007, size, shade)


func surroundings(id: int, high: bool, motion: bool):
	if not gallery:
		_gallery()
	scenery.choose(self, id, high, motion)
	set_process(motion)


func _gallery():
	var storey = _node(self, Vector3.ZERO)
	gallery = storey
	var wall = w.surface("1b2e3b", .03, .54, 4)
	var oak = w.surface("3a241c", .08, .43, 1)
	var mullion = w.surface("18242c", .36, .36)
	backdrop.shader = Glass
	backdrop.set_shader_parameter("fields", w.CHANNELS)
	w.turned(storey, Vector3.ZERO, [29., 18., 29., -13.], backdrop, 64)
	w.turned(storey, Vector3.ZERO, [20., -4.7, .01, -4.7], wall, 96)
	w.turned(storey, Vector3.ZERO, [18., -2., 18., -5.], oak, 96)
	w.ring(storey, Vector3(0, -2., 0), 17.95, .12, old)
	var ledgers = []
	for color in ["752f28", "3a3633", "162a32", "2d292c", "563823", "321d1f", "252522"]:
		ledgers.append(w.surface(color, 0., .64, 4))
	# Repeated bays in a ring, each with full 3D trim and angular wall returns.
	for i in 16:
		var angle := TAU * i / 16.
		var side := _node(storey, Vector3(sin(angle), 0, cos(angle)) * 17.8, angle)
		var column := Vector3(-3.525, 0., 0.)
		w.turned(
			side,
			column,
			[
				.73,
				-4.,
				.73,
				-2.83,
				.6,
				-2.61,
				.49,
				-2.6,
				.42,
				-2.34,
				.41,
				5.22,
				.5,
				5.32,
				.58,
				5.47,
				.69,
				5.5,
				.69,
				5.92
			],
			wall,
			32
		)
		for h in [-2.64, 1.04, 5.35, 5.53]:
			w.ring(side, column + Vector3.UP * h, .6 if h != 1.04 else .43, .063, old, 32)
		w.box(side, Vector3(0, 7., 0), Vector3(7.07, 3.15, .8), wall)
		w.box(side, Vector3(0, -3.18, 0), Vector3(7.07, 2.03, .8), oak)
		for h in [-2.17, 5.77]:
			w.box(side, Vector3(0, h, -.34), Vector3(7.12, .24, .36), ebony)
			w.box(side, Vector3(0, h + .126, -.34), Vector3(7.12, .048, .39), old)
		if i % 4 == 1:
			w.box(side, Vector3(0, 1.6, 0), Vector3(6.64, 7.66, .34), soot)
			for row in 6:
				var y = -2. + 1.2 * row
				w.box(side, Vector3(0, y, -.41), Vector3(6.43, .12, .74), ebony)
				var x = -2.95
				while x < 2.94:
					var dx = rnd.randf_range(.14, .29)
					var height = rnd.randf_range(.64, 1.1)
					var book = ledgers[rnd.randi_range(0, ledgers.size() - 1)]
					w.box(side, Vector3(x, y + height * .5, -.47), Vector3(dx - .014, height, .34), book)
					if rnd.randf() > .5:
						w.box(side, Vector3(x, y + height * .78, -.65), Vector3(dx - .012, .023, .03), old)
					x += dx
		else:
			for x in range(-2, 3):
				w.box(side, Vector3(x, 1.7, .19), Vector3(.048 if x else .108, 7.73, .105), mullion)
			for h in [-.8, 1.4, 3.3, 4.7]:
				w.box(side, Vector3(0, h, .17), Vector3(6.43, .044, .112), mullion)
			var arch := Vector3(3.13, 2.57, 0)
			for j in range(1, 25):
				var next := Vector3(cos(PI * j / 24.) * 3.13, 2.57 + sin(PI * j / 24.) * 2.82, 0)
				w.bar(side, arch, next, .16, ebony)
				w.bar(side, arch + Vector3(0, -.16, 0), next + Vector3(0, -.16, 0), .035, old)
				arch = next
		# Bracket sconces.
		w.bar(side, column + Vector3(0, -.38, -.44), column + Vector3(0, .26, -.96), .092, old)
		w.turned(side, column + Vector3(0, 0, -.96), [.079, .05, .31, .28, .306, .35, .24, .36], brass, 20)
		w.turned(
			side, column + Vector3(0, 0, -.96), [.184, .34, .25, 1.07, .18, 1.16, .04, 1.21], illuminated, 16
		)
		w.turned(side, column + Vector3(0, 0, -.96), [.287, 1.06, .287, 1.15, .074, 1.26, .02, 1.34], old, 16)
		_aura(side, column + Vector3(0, .68, -1.3), 4., .69)
	_batch(storey)


func _dial():
	var disc := _node(self, Vector3.UP * (-.465))
	var ink = w.surface("79603d", .38, .457)
	for i in 192:
		var a := TAU * i / 192.
		var axis := Vector3(sin(a), 0, cos(a))
		var length := .135 if i % 4 == 0 else .056
		w.box(disc, axis * (6.656 + length * .5), Vector3(.014, .009, length), ink).rotation.y = a
		if i % 4 == 0:
			var offset = axis * 6.904
			w.box(disc, offset, Vector3(.026, .011, .071), ink).rotation.y = a
			if i % 12 == 0:
				w.ring(disc, offset, .098, .007, ink, 24)
	_batch(disc)


func _candelabrum():
	lamp = _node(self, Vector3(-6.46, -.462, -2.39), .28)
	var tray = _node(lamp, Vector3.ZERO)
	var wax = w.surface("f6dab2", 0., .37)
	_shade(lamp, Vector3.ZERO, Vector2.ONE * 3.72, .57)
	w.turned(tray, Vector3.ZERO, [.97, 0., 1.027, .04, 1.066, .131, 1.01, .146, .963, .076, .01, .076], old)
	w.ring(tray, Vector3(0, .141, 0), 1.042, .024, brass)
	for entry in [[-.404, -.23, 1.13, .951], [.35, -.322, .78, .704], [.076, .446, .415, .516]]:
		var holder = _node(tray, Vector3(entry[0], .084, entry[1]))
		var h = entry[2]
		w.turned(
			holder,
			Vector3.ZERO,
			[
				.348,
				.0,
				.359,
				.052,
				.323,
				.086,
				.193,
				.116,
				.145,
				.172,
				.084,
				.20,
				.093,
				h - .17,
				.195,
				h - .087,
				.331,
				h - .022,
				.329,
				h,
				.073,
				h + .008
			],
			old,
			36
		)
		for t in [.052, h - .016]:
			w.ring(holder, Vector3.UP * t, .347, .013, brass, 36)
		w.sphere(holder, Vector3.UP * h * .53, Vector3(.161, .152, .161), brass)
		w.turned(
			holder,
			Vector3.ZERO,
			[.16, h, .189, h + .038, .192, h + .096, .23, h + .147, .212, h + .175, .12, h + .155],
			brass,
			36
		)
		var top = h + entry[3]
		w.turned(
			holder,
			Vector3.ZERO,
			[.154, h + .149, .152, top - .023, .146, top, .119, top - .009, .022, top - .06],
			wax,
			32
		)
		for j in 6:
			var phi = j * TAU / 6.
			var height = rnd.randf_range(.047, .199)
			w.sphere(
				holder,
				Vector3(sin(phi) * .148, top - height, cos(phi) * .148),
				Vector3(.017, height, .018),
				wax
			)
		w.box(holder, Vector3.UP * top, Vector3(.024, .136, .024), soot)
		var pt = holder.position + Vector3.UP * (top + .029)
		var light = _node(lamp, pt)
		w.turned(
			light,
			Vector3.ZERO,
			[.026, 0., .066, .055, .071, .11, .059, .16, .017, .259, .003, .356],
			_emitter("fff3be"),
			16
		)
		_aura(lamp, pt + Vector3.UP * .132, 1.97, 1.045)
		flames.append(light)
	_batch(tray)


func _hourglass():
	clock = _node(self, Vector3(6.478, -.462, -2.82), -.372)
	var assembly = _node(clock, Vector3.ZERO)
	var pages = w.surface("baa37b", 0., .57, 1)
	_shade(clock, Vector3.ZERO, Vector2(4.2, 3.84), .626)
	for i in 2:
		var book = _node(assembly, Vector3(0., i * .31, 0.), .28 * i)
		var cover = w.surface("501f17" if i else "193034", .09, .51, 2)
		var dx = 2.29 - .18 * i
		var dz = 1.72 - .12 * i
		w.box(book, Vector3(0, .162, 0), Vector3(dx - .101, .239, dz - .089), pages)
		for h in [.035, .28]:
			w.box(book, Vector3(0, h, 0), Vector3(dx, .054, dz), cover)
		w.box(book, Vector3(-dx * .5, .157, 0), Vector3(.118, .287, dz), cover)
		for signum in [-1, 1]:
			w.box(book, Vector3(0, .311, signum * (dz / 2. - .142)), Vector3(dx - .26, .012, .017), old)
			w.box(book, Vector3(signum * (dx / 2. - .136), .311, 0), Vector3(.016, .012, dz - .265), old)
			for t in [-1, 1]:
				w.box(
					book,
					Vector3(signum * (dx / 2. - .081), .311, t * (dz / 2. - .079)),
					Vector3(.162, .028, .159),
					brass
				)
		w.ring(book, Vector3.UP * .306, .617, .009, old)
	var center = Vector3(0, .626, 0.)
	for h in [0., 1.355]:
		w.turned(
			assembly, center + Vector3.UP * h, [.46, 0., .493, .035, .493, .082, .472, .103, .01, .103], old
		)
		w.ring(assembly, center + Vector3.UP * (h + .05), .493, .019, brass)
	for i in 4:
		var a = TAU * (i + .42) / 4
		w.turned(
			assembly,
			center + Vector3(sin(a) * .395, 0, cos(a) * .395),
			[.063, .096, .063, .202, .034, .244, .032, 1.217, .068, 1.269, .068, 1.37],
			brass,
			16
		)
	var crystal = StandardMaterial3D.new()
	crystal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	crystal.albedo_color = Color(.54, .78, .93, .27)
	crystal.roughness = .15
	crystal.render_priority = 2
	var sand = w.surface("fbc476", .14, .514)
	w.turned(
		clock,
		center,
		[
			.204,
			.104,
			.309,
			.184,
			.318,
			.372,
			.264,
			.484,
			.055,
			.691,
			.044,
			.74,
			.064,
			.789,
			.295,
			1.073,
			.319,
			1.184,
			.227,
			1.366
		],
		crystal,
		40
	)
	w.turned(
		assembly,
		center,
		[.176, .09, .283, .193, .288, .278, .03, .389, .01, .487, .009, .762, .201, .966, .011, .966],
		sand,
		40
	)
	_batch(assembly)


var time := 0.


func _process(dt: float):
	time += dt
	for i in flames.size():
		flames[i].rotation.z = .095 * sin(time * 3.1 + i * 2.) + .034 * cos(time * 7.4 + i)
		flames[i].scale.y = .88 + .12 * sin(time * 6.26 + i * 1.41)


func sightline(eye: Vector3):
	# Allow users to orbit behind the furniture without looking through it.
	for prop in [clock, lamp]:
		var v = Vector2(prop.position.x, prop.position.z)
		var c = Vector2(eye.x, eye.z)
		prop.visible = eye.y > 5.5 or c.length() < v.length() - .46 or c.normalized().dot(v.normalized()) < .776


func daylight(value: float):
	mood = value
	if backdrop.shader:
		backdrop.set_shader_parameter("warmth", value)


# Coalesce the numerous static brass/wood details by material. Keep transforms
# in the local space of their owner, so props can be moved as a unit.
func _batch(owner_node: Node3D):
	var groups := {}
	for obj in owner_node.find_children("*", "MeshInstance3D", true, false):
		var mat: Material = obj.material_override
		if not mat is ShaderMaterial or mat.shader != w.FINISH:
			continue
		var src: Array = obj.mesh.surface_get_arrays(0)
		var tr: Transform3D = owner_node.global_transform.affine_inverse() * obj.global_transform
		var norm: Basis = tr.basis.inverse().transposed()
		if not groups.has(mat):
			groups[mat] = [PackedVector3Array(), PackedVector3Array(), PackedInt32Array()]
		var pack: Array = groups[mat]
		var offset: int = pack[0].size()
		pack[0].append_array(tr * src[Mesh.ARRAY_VERTEX])
		for n in src[Mesh.ARRAY_NORMAL]:
			pack[1].append((norm * n).normalized())
		if src[Mesh.ARRAY_INDEX] != null:
			for index in src[Mesh.ARRAY_INDEX]:
				pack[2].append(offset + index)
		else:
			for index in src[Mesh.ARRAY_VERTEX].size():
				pack[2].append(offset + index)
		obj.free()
	var shape := ArrayMesh.new()
	for mat in groups:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = groups[mat][0]
		arrays[Mesh.ARRAY_NORMAL] = groups[mat][1]
		arrays[Mesh.ARRAY_INDEX] = groups[mat][2]
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		shape.surface_set_material(shape.get_surface_count() - 1, mat)
	w.solid(owner_node, shape, null)
