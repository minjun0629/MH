extends Node3D
## A floating citadel modelled in board-square units. Everything from the
## back rows to the distant spires is visible from either side of the field.
const Board = preload("res://battle/board.gd")
const Workshop = preload("res://scripts/workshop.gd")
const Motes = preload("res://scripts/motes.gd")
const FLOOR = preload("res://shaders/flagstone.gdshader")
const HEAVEN = preload("res://shaders/firmament.gdshader")
const SIGIL = preload("res://shaders/sanctum.gdshader")
const AURA = preload("res://shaders/aura.gdshader")
const PALETTE = [
	["101945", "ffc281", "071e3a", "366590", "ffc566", "1c354b", "667f89", "5df1ff", "eed292", "433137"],
	["071e47", "92f0ff", "052445", "4983bb", "dbffff", "28435e", "779da7", "75dfff", "e2d4b0", "253855"],
	["251334", "ff7d42", "210e1b", "813124", "ff7840", "412634", "956359", "fe9044", "eb9451", "48191a"]
]
const SEAL = {1: Color("51f7ff"), 0: Color("ffbf45"), -1: Color("ff5142")}
var w: Workshop
var studio
var stage := -1
var colors: Array = []
var stone: ShaderMaterial
var heaven: ShaderMaterial
var field: Node3D
var amber: Material
var flame: ShaderMaterial
var pennant: ShaderMaterial
var snow: Material
var pine: Material
var rim: Material
var rock: Material
var bronze: Material
var trim: Material
var shine: Material
var glow: Material
var support: Material
var floating := []
var seals := {}
var dust: Motes
var weather: Motes
var rng := RandomNumberGenerator.new()
var age := 0.
var ornaments := true
var animated := true
var quality := true
var material_time: Array = []
var tile_count := 0


func setup(artist):
	studio = artist
	w = artist.w
	studio.add_child(self)


func build(id: int):
	if id == stage:
		return
	if is_instance_valid(field):
		remove_child(field)
		field.queue_free()
	age = 0.
	stage = id
	rng.seed = 7359 + id
	tile_count = 0
	floating.clear()
	material_time.clear()
	seals.clear()
	field = _node(self, Vector3.ZERO)
	colors = PALETTE[stage]
	studio.lens.set_shader_parameter("mist", Color(["7496ac", "95d4e4", "b6524b"][stage]))
	studio.lens.set_shader_parameter("underlight", Color(["1b3956", "244975", "852322"][stage]))
	bronze = w.bronze()
	trim = w.surface(colors[8], .85, .215)
	rim = w.surface("17222b" if stage != 2 else "321820", .44, .38, 4)
	rock = w.surface(["233041", "384966", "271523"][stage], .05, .67, 4)
	support = w.surface(["6c7d8a", "8aa6c2", "54303c"][stage], .15, .36, 4)
	glow = _lit(Color(colors[7]))
	amber = _lit(Color("ffc660"))
	flame = ShaderMaterial.new()
	flame.shader = preload("res://shaders/flame.gdshader")
	material_time.append(flame)
	pennant = ShaderMaterial.new()
	pennant.shader = preload("res://shaders/banner.gdshader")
	material_time.append(pennant)
	snow = w.surface("d4ebf5", .04, .58, 4)
	pine = w.surface("123744", .026, .59, 4)
	shine = w.surface(["405867", "72c1d6", "893b35"][stage], .32, .124, 5)
	_sky()
	_platform()
	_rim_world()
	_particles()
	configure(quality, animated)


func _node(parent: Node3D, pos: Vector3, yaw := 0.) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = pos
	n.rotation.y = yaw
	return n


func _lit(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m


func aura(parent: Node3D, where: Vector3, hue: Color, size: float, strength: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var mat := ShaderMaterial.new()
	mat.shader = AURA
	mat.render_priority = 4
	mat.set_shader_parameter("amber", hue)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("seed", rng.randf() * 37.)
	material_time.append(mat)
	return w.solid(parent, quad, mat, where)


func _sky():
	heaven = ShaderMaterial.new()
	heaven.shader = HEAVEN
	heaven.set_shader_parameter("grain", w.CHANNELS)
	heaven.set_shader_parameter("season", stage)
	for k in 5:
		heaven.set_shader_parameter(["zenith", "dawn", "deep", "haze", "sun_tint"][k], Color(colors[k]))
	material_time.append(heaven)
	var dome := SphereMesh.new()
	dome.radius = 103.
	dome.height = 206.
	dome.radial_segments = 64
	dome.rings = 32
	w.solid(field, dome, heaven)


func _flagstone() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	var profile = [
		[.448, -.324], [.479, -.301], [.479, -.118], [.498, -.085], [.498, -.036], [.469, .0], [.003, .0]
	]
	for k in profile.size():
		var radius: float = profile[k][0]
		var y: float = profile[k][1]
		var ring := PackedVector3Array()
		for i in 4:
			var dim := radius * .83
			for v in [Vector3(radius, y, -dim), Vector3(radius, y, dim)]:
				ring.append(v.rotated(Vector3.UP, -i * PI * .5))
		if not prev.is_empty():
			st.set_smooth_group(k)
			w._connect(st, prev, ring)
		prev = ring
	return w._build(st)


func _platform():
	stone = ShaderMaterial.new()
	stone.shader = FLOOR
	stone.set_shader_parameter("granite", w.CHANNELS)
	stone.set_shader_parameter("reflection", studio.pool.get_texture())
	stone.set_shader_parameter("dark", Color(colors[5]))
	stone.set_shader_parameter("pale", Color(colors[6]))
	stone.set_shader_parameter("gild", Color(colors[8]))
	stone.set_shader_parameter("edge_tint", Color(colors[7]))
	var flagstone := _flagstone()
	var footing := _node(field, Vector3.ZERO)
	var map: Dictionary = Board.MAPS[stage]
	for i in Board.SIZE:
		if i in map.gaps:
			continue
		var p: Vector3 = studio.square(i)
		tile_count += 1
		w.solid(field, flagstone, stone, p)
		var depth := rng.randf_range(1.3, 3.95) + 1.92 * (1. - p.length() * .157)
		w.box(footing, p - Vector3.UP * .397, Vector3(.936, .23, .936), rim)
		w.box(footing, p - Vector3.UP * .333, Vector3(.97, .04, .97), trim)
		w.box(footing, p - Vector3.UP * (.46 + depth * .5), Vector3(.902, depth, .902), rock)
		if i % 9 in [0, 8] or i / 9 in [0, 8] or i in map.seals:
			w.box(footing, p - Vector3.UP * .554, Vector3(.946, .13, .946), bronze)
			w.box(footing, p - Vector3.UP * .71, Vector3(.927, .17, .927), rim)
			w.box(footing, p - Vector3.UP * .824, Vector3(.931, .034, .931), glow)
		if i in map.walls:
			_obstacle(footing, p)
		if i in map.seals:
			_shrine(i, p)
	# Inlaid brass coordinates, suspended stairs and the four bastions.
	for side in [-1, 1]:
		for n in 9:
			var a := float(n) - 4.
			var edge: Vector3 = Vector3(a, -.18, 4.59 * side)
			w.box(footing, edge, Vector3(.985, .23, .218), rim)
			w.box(footing, edge + Vector3(0, .073, .12 * side), Vector3(.985, .037, .04), trim)
			if n % 2 == 0:
				w.box(footing, edge + Vector3(0, .124, 0.), Vector3(.32, .015, .042), trim)
		for other in [-1, 1]:
			_bastion(footing, Vector3(4.982 * side, 0, 4.905 * other))
		for k in 5:
			w.box(
				footing,
				Vector3(0, -.35 - .125 * k, (4.776 + k * .207) * side),
				Vector3(3. - k * .26, .169, .241),
				support
			)
			w.box(
				footing,
				Vector3(0, -.28 - .125 * k, (4.89 + k * .207) * side),
				Vector3(3. - k * .26, .034, .048),
				trim
			)
	studio.room._batch(footing)


func _obstacle(base: Node3D, p: Vector3):
	w.box(base, p + Vector3.UP * .06, Vector3(.83, .12, .83), rim, true)
	w.box(base, p + Vector3.UP * .137, Vector3(.84, .059, .84), bronze)
	if stage == 0:
		w.box(base, p + Vector3.UP * .336, Vector3(.704, .36, .704), support, true)
		w.box(base, p + Vector3.UP * .49, Vector3(.771, .055, .77), rim)
		w.box(base, p + Vector3.UP * .541, Vector3(.786, .053, .785), trim)
		for side in [-1, 1]:
			for signum in [-1, 1]:
				w.box(base, p + Vector3(.249 * side, .637, .249 * signum), Vector3(.235, .16, .232), support)
		w.turned(base, p, [.19, .556, .18, .59, .015, .82], shine, 5)
		_aura_stone(p + Vector3.UP * .7)
	elif stage == 1:
		w.turned(base, p, [.39, .15, .416, .27, .295, .46, .192, .5, 0., .5], snow, 7)
		_pine(base, p + Vector3.UP * .29, .996)
		_pine(base, p + Vector3(-.19, .25, .139), .658)
	else:
		for i in 6:
			var a := i * TAU / 5.
			var radius = .255 if i < 5 else 0.
			var h := rng.randf_range(.33, .55) if i < 5 else .84
			var crystal = w.turned(
				base,
				p + Vector3(cos(a) * radius, .14, sin(a) * radius),
				[.14, 0., .172, h * .65, .016, h],
				shine if i % 2 == 0 else rock,
				5
			)
			crystal.rotation.z = -.46 * cos(a) if i < 5 else .04
			crystal.rotation.x = .46 * sin(a) if i < 5 else 0.
		_aura_stone(p + Vector3.UP * .47)


func _aura_stone(at: Vector3):
	w.sphere(field, at, Vector3.ONE * .091, glow)
	aura(field, at, Color(colors[7]), .965, .58)


func _sigil(hue: Color, mode: int, amount := 1.) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SIGIL
	mat.render_priority = 0
	mat.set_shader_parameter("hue", hue)
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("focus", amount)
	material_time.append(mat)
	return mat


func _shrine(i: int, p: Vector3):
	var parent := _node(field, p)
	w.turned(parent, Vector3.ZERO, [.417, .0, .4, .009, .005, .009], rim, 40)
	w.ring(parent, Vector3.UP * .009, .392, .013, trim, 54)
	w.ring(parent, Vector3.UP * .012, .267, .011, bronze, 48)
	var ink := _sigil(SEAL[0], 0)
	w.plane(parent, Vector3.UP * .016, Vector2.ONE * 1.38, ink)
	var beam := _sigil(SEAL[0], 1)
	var energy := CylinderMesh.new()
	energy.cap_bottom = false
	energy.cap_top = false
	energy.top_radius = .335
	energy.bottom_radius = .36
	energy.height = 1.43
	w.solid(parent, energy, beam, Vector3.UP * .725)
	var relic := _node(parent, Vector3.UP * .47)
	relic.rotation.x = .38
	# A tiny real crown. The scalloped rim narrows at the base, flares
	# outwards and carries a pearl on each of the five high points.
	var gold = w.surface("ffd26c", .77, .14)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var old := PackedVector3Array()
	for k in 4:
		var ring := PackedVector3Array()
		for j in 60:
			var angle := TAU * j / 60.
			var crest := pow((1. + cos(5. * angle)) * .5, 2.2)
			var r: float = [.162, .192 + .061 * crest, .166 + .061 * crest, .136][k]
			var y: float = -.107 if k in [0, 3] else .014 + .153 * crest
			ring.append(Vector3(cos(angle) * r, y, sin(angle) * r))
		if k:
			st.set_smooth_group(k)
			w._connect(st, old, ring)
		old = ring
	w.solid(relic, w._build(st), gold)
	w.ring(relic, Vector3.DOWN * .089, .169, .021, gold, 40)
	w.turned(relic, Vector3.ZERO, [.142, -.11, .144, -.066, .126, -.026, 0., -.029], rim, 24)
	for k in 5:
		var a := k * TAU / 5.
		w.sphere(relic, Vector3(.239 * cos(a), .156, .239 * sin(a)), Vector3.ONE * .037, amber)
	aura(relic, Vector3.ZERO, SEAL[0], 1.35, .45)
	seals[i] = [relic, ink, beam]


func update_goals(game):
	for i in seals:
		var side := signi(game.b[i])
		var data: Array = seals[i]
		data[0].visible = side == 0
		for k in [1, 2]:
			data[k].set_shader_parameter("hue", SEAL[side])
	studio.frame_changed.emit()


func _bastion(base: Node3D, p: Vector3):
	w.turned(
		base,
		p,
		[
			.02,
			-4.7,
			.39,
			-2.56,
			.473,
			-1.1,
			.49,
			-.69,
			.58,
			-.61,
			.58,
			-.41,
			.51,
			-.35,
			.51,
			-.06,
			.45,
			0.,
			0.,
			0.
		],
		rock,
		8
	)
	w.turned(base, p, [.51, -.22, .534, -.18, .54, -.12, .51, -.083], trim, 8)
	w.turned(base, p, [.419, .0, .405, .063, .368, .085, .261, .242, .298, .345, .096, .365], rim, 12)
	for h in [-.61, .08, .354]:
		w.ring(base, p + Vector3.UP * h, .558 if h < 0. else (.382 if h < .1 else .295), .028, trim, 16)
	for k in 5:
		var a := k * TAU / 4.
		var center := (
			p + Vector3(.124 * sin(a), .35, .124 * cos(a)) * (Vector3(0., 1., 0.) if k == 4 else Vector3.ONE)
		)
		var tongue := w.turned(
			base, center, [.142, .0, .156, .13, .119, .36, .078, .58, .044, .79, .009, 1.], flame, 9
		)
		tongue.rotation.y = a
		tongue.scale = Vector3(.81 if k != 4 else 1., .398 + .08 * sin(a) if k != 4 else .664, .81)
	aura(field, p + Vector3.UP * .6, Color("ff9231"), 2.19, .83)


func _spire(parent: Node3D, p: Vector3, h: float, r: float):
	var n := _node(parent, p)
	w.turned(
		n,
		Vector3.ZERO,
		[
			r * 1.18,
			0.,
			r * 1.14,
			h * .091,
			r,
			h * .13,
			r,
			h * .76,
			r * 1.134,
			h * .78,
			r * 1.25,
			h * .84,
			r * 1.24,
			h * .91,
			r,
			h * .94
		],
		support,
		10
	)
	for k in 8:
		var a := k * TAU / 8
		var inset := _node(n, Vector3(sin(a), 0., cos(a)) * r * .986, a)
		w.box(inset, Vector3.UP * h * .59, Vector3(r * .267, h * .257, .07), rim)
		w.box(inset, Vector3(0, h * .58, .042), Vector3(r * .108, h * .198, .04), amber)
	w.turned(
		n, Vector3.ZERO, [r * 1.33, h * .906, r * 1.37, h * .955, r * .85, h * 1.044, .046, h * 1.39], rim, 12
	)
	w.turned(n, Vector3.ZERO, [r * 1.31, h * .881, r * 1.32, h * .913], trim, 10)
	w.turned(n, Vector3.ZERO, [r * .101, h * 1.34, .008, h * 1.48], trim, 8)
	if h > 3.:
		var center := Vector3.UP * h * 1.37
		w.bar(n, center, center + Vector3.UP * 1.86, .043, trim)
		var cloth := PlaneMesh.new()
		cloth.orientation = PlaneMesh.FACE_Z
		cloth.size = Vector2(2.13, .75)
		cloth.subdivide_width = 19
		cloth.subdivide_depth = 3
		w.solid(n, cloth, pennant, center + Vector3(1.065, 1.34, 0.))


func _pine(parent: Node3D, p: Vector3, h: float):
	w.turned(parent, p, [h * .037, 0., h * .016, h * .87], rim, 6)
	for k in 5:
		var y := h * (.123 + k * .142)
		var r := h * (.27 - .037 * k)
		var bough := w.turned(
			parent, p, [.0, y - .037 * h, r, y, r * .65, y + .104 * h, .02 * r, y + .346 * h], pine, 9
		)
		var frost := w.turned(
			parent, p, [r * .87, y + .052 * h, r * .63, y + .159 * h, .011 * r, y + .348 * h], snow, 9
		)
		bough.rotation.y = k * 1.26
		frost.rotation.y = k * 1.26


func _viaduct(root: Node3D, a: Vector3, b: Vector3):
	var forward := (b - a).normalized()
	var right := Vector3.UP.cross(forward).normalized()
	var height := a.distance_to(b) * .315
	var prev := a + Vector3.DOWN * (height + .39)
	for s in [-1, 1]:
		var p: Vector3 = a + right * .42 * s
		var q: Vector3 = b + right * .42 * s
		w.bar(root, p, q, .27, support)
		w.bar(root, p + Vector3.UP * .34, q + Vector3.UP * .34, .11, trim)
	for j in 15:
		var f := j / 14.
		var pos := a.lerp(b, f)
		w.box(root, pos, Vector3(1.03, .46, a.distance_to(b) / 14. + .034), rock).rotation.y = atan2(
			forward.x, forward.z
		)
		if j % 2 == 0:
			for signum in [-1, 1]:
				w.box(root, pos + right * .414 * signum + Vector3.UP * .21, Vector3(.26, .64, .26), support)
		if j > 0:
			var arch := pos + Vector3.DOWN * (height * (1. - sin(PI * f)) + .39)
			w.bar(root, prev, arch, .698, support)
			if j % 2 == 0:
				w.bar(root, pos, arch, .37, rock)
			prev = arch


func _rim_world():
	var horizon := _node(field, Vector3.ZERO)
	for k in 45:
		var a = k * TAU / 45. + rng.randf() * .1
		var d = rng.randf_range(28., 62.)
		var p = Vector3(sin(a) * d, -23., cos(a) * d)
		var h = rng.randf_range(16., 32.)
		var r = rng.randf_range(3., 11.)
		w.turned(
			horizon, p, [r * 1.4, 0., r, h * .464, r * .439, h * .794, r * .104, h, .002, h * 1.069], rock, 6
		)
		if stage == 1:
			w.turned(horizon, p, [r * .455, h * .793, r * .115, h * 1.009, .001, h * 1.068], support, 6)
	var landings: Array[Vector3] = []
	var lava := ShaderMaterial.new()
	if stage == 2:
		lava.shader = preload("res://shaders/lava.gdshader")
		lava.set_shader_parameter("rock", w.CHANNELS)
		material_time.append(lava)
		w.plane(horizon, Vector3.DOWN * 16.42, Vector2.ONE * 94., lava)
	for k in 14:
		var angle := k * TAU / 14. + .125
		var distance := rng.randf_range(12.2, 21.1)
		var offset := Vector3(sin(angle) * distance, -rng.randf_range(2.1, 7.2), cos(angle) * distance)
		var cliff := _node(horizon, offset, angle)
		landings.append(offset)
		var h := rng.randf_range(3.3, 7.5)
		w.turned(
			cliff,
			Vector3.ZERO,
			[.07, -h * 1.8, 1.11, -h * 1.03, 2.22, -h * .54, 2.34, -1., 2.98, -.35, 2.77, -.065, 0., 0.],
			rock,
			9
		)
		if stage == 0:
			_spire(cliff, Vector3(-.84, -.25, .0), h, .77)
			_spire(cliff, Vector3(1.15, -.24, .24), h * .62, .55)
			w.box(cliff, Vector3(0., .35, 0.), Vector3(3.2, 1.01, 1.05), support)
			w.box(cliff, Vector3(0., .918, 0.), Vector3(3.32, .16, 1.12), trim)
			for j in 5:
				w.box(cliff, Vector3(-1.34 + .65 * j, .986, .434), Vector3(.46, .45, .249), support)
		elif stage == 1:
			w.turned(cliff, Vector3.ZERO, [2.84, -.34, 2.71, .017, .0, .174], snow, 9)
			for j in 10:
				_pine(
					cliff,
					Vector3(rng.randf_range(-1.94, 1.94), .08, rng.randf_range(-1.645, 1.65)),
					rng.randf_range(1.8, 5.7)
				)
		elif k % 2 == 0:
			var cone := w.turned(
				cliff,
				Vector3.ZERO,
				[3.04, -.43, 2.57, .28, 1.741, 1.05, 1.16, 1.89, 1.07, 1.92, .918, 1.67],
				rim,
				13
			)
			cone.rotation.y = angle
			w.turned(cliff, Vector3.ZERO, [1.03, 1.688, .0, 1.688], lava, 15)
			w.ring(cliff, Vector3.UP * 1.87, 1.06, .063, glow, 20)
			aura(cliff, Vector3.UP * 2.01, Color("ff5512"), 8., 1.33)
			for j in 4:
				var dir := Vector3(sin(j * 1.8 + angle), 0., cos(j * 1.8 + angle))
				var mouth := dir * 1.11 + Vector3.UP * 1.89
				var elbow := dir * 1.801 + Vector3.UP * 1.061
				w.bar(cliff, mouth, elbow, .116, glow)
				w.bar(cliff, elbow, dir * 2.78 + Vector3.UP * .053, .118, glow)
		else:
			for j in 8:
				var height := rng.randf_range(.82, 6.5)
				var p := Vector3(rng.randf_range(-1.81, 1.81), -.32, rng.randf_range(-1.81, 1.81))
				w.turned(cliff, p, [.85, -.5, .665, .66 * height, .056, height], rim, 5).rotation.z = (
					rng.randf_range(-.45, .45)
				)
				if j % 2 == 0:
					w.turned(cliff, p, [.349, 0., .223, .846 * height, .032, height], glow, 5)
	if stage == 0:
		for i in landings.size():
			if i % 5 != 1:
				_viaduct(horizon, landings[i], landings[(i + 1) % landings.size()])
	for i in 102:
		var a := rng.randf() * TAU
		var d := rng.randf_range(7.1, 18.)
		var r := rng.randf_range(.145, .87)
		var p := Vector3(sin(a) * d, rng.randf_range(-16., -3.2), cos(a) * d)
		var mesh := w.turned(
			horizon,
			p,
			[.0, -r * 1.8, .91 * r, -.271 * r, .66 * r, .641 * r, .09 * r, .96 * r],
			support if i % 3 == 0 else rock,
			5
		)
		mesh.rotation = Vector3(rng.randf(), rng.randf(), rng.randf())
	studio.room._batch(horizon)
	# Half-ruined outer supports, intentionally below the sight line of
	# a player's camera at the minimum elevation.
	for k in 8:
		var a := k * TAU / 8. + .174
		var d := rng.randf_range(7.46, 8.85)
		var h := rng.randf_range(-3.25, -1.14)
		var parent := _node(field, Vector3(sin(a) * d, h, cos(a) * d), a)
		w.turned(
			parent,
			Vector3.ZERO,
			[.0, -6.87, .59, -3.17, .74, -1.32, .94, -.64, 1.073, -.54, 1.073, -.15, .972, .0, .0, .0],
			rock,
			8
		)
		w.turned(parent, Vector3.ZERO, [1.095, -.43, 1.11, -.319, 1.095, -.236], trim, 8)
		w.ring(parent, Vector3.UP * .044, .78, .044, bronze, 20)
		if stage == 0:
			_spire(parent, Vector3.ZERO, 1.13, .42)
		elif stage == 1:
			_pine(parent, Vector3.ZERO, 2.35)
			_pine(parent, Vector3(.395, 0., -.23), 1.53)
		else:
			for j in 4:
				var p := Vector3(sin(j * PI * .5) * .37, 0., cos(j * PI * .5) * .37)
				w.turned(parent, p, [.28, 0., .22, .75, .018, 1.32], shine if j % 2 == 0 else rim, 5).rotation.z = .3
		for side in [-1, 1]:
			w.sphere(parent, Vector3(.75 * side, .02, -.51), Vector3.ONE * .094, amber)
			aura(parent, Vector3(.75 * side, .02, -.51), Color("ff9032"), 1.68, .73)
		studio.room._batch(parent)
		floating.append([parent, h, a])


func _particles():
	dust = Motes.new()
	field.add_child(dust)
	dust.position = Vector3(0., .6, 0.)
	dust.setup(rng, 224, Vector2(3.8, 9.92), 6.7, Color(colors[7]), .072, .74)
	weather = Motes.new()
	field.add_child(weather)
	weather.setup(
		rng,
		[540, 1680, 1340][stage],
		Vector2(5.25, 21.2),
		22.,
		Color("ffe8aa" if stage == 0 else ("e5faff" if stage == 1 else "ff7332")),
		[.018, -.082, .128][stage],
		1.09,
		1.46,
		.96
	)


func configure(high: bool, motion: bool):
	quality = high
	animated = motion
	if stage < 0:
		return
	stone.set_shader_parameter("polished", .86 if high else 0.)
	for mat in material_time:
		mat.set_shader_parameter("speed", 1. if motion else 0.)
	dust.visible = high
	weather.visible = high
	dust.animate(motion)
	weather.animate(motion)
	set_process(motion)
	studio.frame_changed.emit()


func _process(delta: float):
	if not visible or not animated:
		return
	age += minf(.1, delta)
	for data in floating:
		data[0].position.y = data[1] + .269 * sin(age * .53 + data[2] * 3.)
	for i in seals:
		var gem: Node3D = seals[i][0]
		gem.rotation.y = age * .61 + i
		gem.rotation.x = .37 + .06 * sin(age + i)
		gem.position.y = .493 + sin(age * 2.27 + i) * .089
