@tool
extends RefCounted
## Each environment is a ring of geometry, built only when first requested.
## The camera can orbit a full turn and still look out over the landscape.
const W = preload("res://scripts/workshop.gd")
const Motes = preload("res://scripts/motes.gd")
const PANORAMA = preload("res://shaders/window.gdshader")
var room
var w: W
var world: Node3D
var scene_id := -1
var sky: ShaderMaterial
var air: Motes
var random := RandomNumberGenerator.new()
var gild: Material
var cedar: Material
var ink: Material
var granite: Material
var fire: Material
var detail: ShaderMaterial


func choose(owner, index: int, quality: bool, motion: bool):
	room = owner
	w = owner.w
	if index != scene_id:
		scene_id = index
		if world:
			world.get_parent().remove_child(world)
			world.queue_free()
		air = null
		detail = null
		random.seed = 19430 + index
		world = room._node(room, Vector3.ZERO)
		room.gallery.visible = index in [0, 2]
		sky = room.backdrop
		if not room.gallery.visible:
			sky = ShaderMaterial.new()
			sky.shader = PANORAMA
			sky.set_shader_parameter("fields", w.CHANNELS)
			w.turned(world, Vector3.ZERO, [49., 36., 49., -27.], sky, 72)
			gild = w.brass()
			cedar = w.surface("722c1d", .08, .41, 1)
			ink = w.surface("162024", .21, .41, 4)
			granite = w.surface("687279", .09, .62, 4)
			fire = room._emitter("ffb452")
			w.turned(world, Vector3.ZERO, [47., -4.8, .01, -4.8], ink, 64)
			match scene_id:
				1:
					_palace()
				3:
					_cabin()
				4:
					_garden()
			room._batch(world)
		sky.set_shader_parameter("climate", index)
		_weather()
	if air:
		air.visible = quality
		air.animate(motion)
	if detail:
		detail.set_shader_parameter("speed", 1. if motion else 0.)
	sky.set_shader_parameter("pace", 1. if motion else 0.)
	sky.set_shader_parameter("warmth", room.mood)


func _weather():
	if not scene_id:
		return
	air = Motes.new()
	world.add_child(air)
	match scene_id:
		1:
			air.setup(random, 340, Vector2(8., 16.), 12., Color("ffd792"), .025, 1.04)
		2:
			air.setup(random, 4700, Vector2(18.1, 25.), 23., Color("9edfff"), -.75, .88, 19., .07)
		3:
			air.setup(random, 3800, Vector2(16.3, 34.), 24., Color("ddf5ff"), -.098, 2.2, 1.23, 1.12)
		4:
			air.setup(random, 1550, Vector2(8.3, 28.), 16., Color("ffacc4"), -.068, 2.32, 1.42, 2.4)
			air.drift.set_shader_parameter("petals", true)


func _bay(k: int, total: int, radius: float) -> Node3D:
	var a := k * TAU / total
	return room._node(world, Vector3(sin(a) * radius, 0., cos(a) * radius), a)


func _palace():
	var marble := w.surface("c6b697", .11, .39, 5)
	var wine := w.surface("721925", .04, .66, 7)
	var inlay := w.surface("253343", .28, .38)
	w.turned(world, Vector3.ZERO, [16.1, -4.73, .01, -4.73], marble, 64)
	for i in 12:
		var wing := _bay(i, 12, 15.35)
		var col := Vector3(-4.11, 0., 0.)
		w.turned(
			wing,
			col,
			[1., -4.78, 1., -3., .89, -2.78, .77, -2.61, .606, 4.1, .86, 4.35, 1., 4.57, .93, 4.81],
			marble,
			20
		)
		for h in [-2.81, -2.51, 3.95, 4.55]:
			w.ring(wing, col + Vector3.UP * h, .95 if h in [-2.81, 4.55] else .785, .084, gild, 24)
		for j in 10:
			var a := j * TAU / 10
			w.bar(
				wing,
				col + Vector3(.734 * sin(a), -2.42, .734 * cos(a)),
				col + Vector3(.608 * sin(a), 3.92, .608 * cos(a)),
				.051,
				gild
			)
		var arch := Vector3(4.1, 4.68, 0.)
		for j in range(1, 19):
			var next := Vector3(cos(j * PI / 18.) * 4.1, 4.68 + sin(j * PI / 18.) * 4.95, 0.)
			w.bar(wing, arch, next, .69, marble)
			w.bar(wing, arch + Vector3(0, -.24, -.37), next + Vector3(0, -.24, -.37), .105, gild)
			arch = next
		w.box(wing, Vector3(0, -3.13, 0.), Vector3(8.35, 3.08, 1.2), inlay)
		w.box(wing, Vector3(0, -1.58, 0.), Vector3(8.35, .15, 1.3), gild)
		for x in [-3., 3.]:
			w.box(wing, Vector3(x, 2.15, -.13), Vector3(1.16, 7.31, .19), wine)
			for j in [-.48, .48]:
				w.box(wing, Vector3(x + j, 2.15, -.25), Vector3(.044, 7.25, .042), gild)
		_lantern(wing, Vector3(-4.11, .95, -1.2), 1.25)
		if i % 2 == 0:
			w.turned(wing, Vector3.ZERO, [.055, 2., .055, 11.], gild, 10)
			w.ring(wing, Vector3.UP * 2., 1.67, .087, gild, 32)
			for j in 10:
				var angle = j * TAU / 10.
				var pos := Vector3(sin(angle) * 1.67, 2., cos(angle) * 1.67)
				w.bar(wing, Vector3.UP * 3.6, pos, .045, gild)
				w.turned(wing, pos, [.073, .0, .075, .487, .021, .63], fire, 8)
			room._aura(wing, Vector3.UP * 2.31, 7.8, .94)


func _lantern(parent: Node3D, pos: Vector3, s: float):
	var box: Node3D = room._node(parent, pos)
	box.scale = Vector3.ONE * s
	w.turned(box, Vector3.ZERO, [.12, -.77, .55, -.54, .57, -.47, .43, -.43], ink, 8)
	w.turned(box, Vector3.ZERO, [.38, -.44, .434, 0., .38, .43], fire, 8)
	w.turned(box, Vector3.ZERO, [.67, .41, .63, .5, .34, .6, .062, .89], ink, 8)
	for k in 4:
		var a := k * PI / 2.
		w.box(box, Vector3(.423 * sin(a), 0., .423 * cos(a)), Vector3(.065, .97, .064), ink)
	w.ring(box, Vector3.UP * .45, .65, .028, gild, 16)
	room._aura(box, Vector3(0, .05, -.48), 4.83, .91)


func _cabin():
	detail = ShaderMaterial.new()
	detail.shader = preload("res://shaders/flame.gdshader")
	var timber := w.surface("64371f", .02, .59, 1)
	var frost := w.surface("d5dfec", .01, .72, 4)
	var spruce := w.surface("193637", .01, .74, 4)
	for i in 8:
		var side := _bay(i, 8, 14.6)
		w.box(side, Vector3(0., -3.34, 0.), Vector3(12.26, 3.33, .67), timber)
		for k in 8:
			w.box(side, Vector3(-5.4 + 1.55 * k, 1.69, 0.), Vector3(.19, 9.2, .28), timber)
		for y in [-1.72, .83, 3.3, 5.61]:
			w.box(side, Vector3(0., y, 0.), Vector3(12.4, .21, .32), timber)
		for x in [-6., 6.]:
			w.box(side, Vector3(x, 1.42, 0.), Vector3(.82, 13., .91), timber)
		w.box(side, Vector3(0., 7.2, 0.), Vector3(12.36, 3.27, .637), timber)
		_lantern(side, Vector3(-5.82, 1.3, -.6), .85)
		if i % 4 == 0:
			w.box(side, Vector3(0., 1.3, 0.), Vector3(5.6, 12., 1.3), granite)
			w.box(side, Vector3(0., -1., -1.), Vector3(7., 4., 1.1), ink)
			for dx in [-1., 1.]:
				for k in 6:
					w.box(side, Vector3(3. * dx, -2.73 + k * .63, -1.71), Vector3(1.05, .60, .81), granite)
			w.box(side, Vector3(0., 1.05, -1.6), Vector3(7.63, .46, 1.76), timber)
			w.box(side, Vector3(0., .75, -2.37), Vector3(7.48, .11, .12), gild)
			for k in 5:
				w.box(side, Vector3(-1.5 + .74 * k, 1.61, -1.82), Vector3(.43, 1.14, .35), timber)
			for k in 28:
				var point := Vector3(random.randf_range(-2.22, 2.22), -1.79, random.randf_range(-2.34, -1.66))
				var flame := w.turned(
					side,
					point,
					[.121, .0, .208, .169, .222, .3, .158, .53, .091, .7, .057, .84, .007, 1.],
					detail,
					10
				)
				flame.scale = Vector3(1.56, random.randf_range(.82, 2.31), 1.38)
				flame.rotation.y = random.randf() * TAU
				if k % 4 == 0:
					room._aura(side, point + Vector3(0, .77, -.23), 4.27, .59)
	for i in 68:
		var tree := _bay(i, 68, random.randf_range(20., 37.))
		var h := random.randf_range(4., 15.)
		for k in 6:
			var r := h * (.211 - k * .026)
			var y := h * k * .129 - 4.2
			w.turned(tree, Vector3.UP * y, [r, .0, r * .67, h * .136, .02, h * .376], spruce, 9)
			w.turned(tree, Vector3.UP * y, [r * .82, h * .059, r * .56, h * .189, .015, h * .38], frost, 9)


func _garden():
	detail = ShaderMaterial.new()
	detail.shader = preload("res://shaders/blossom.gdshader")
	var flowers := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var petal := QuadMesh.new()
	petal.size = Vector2.ONE * .56
	petal.material = detail
	mm.mesh = petal
	mm.instance_count = 18 * 6 * 6 * 52
	var flower := 0
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 112
	var bark := w.surface("432d2d", .02, .79, 1)
	var blossoms := []
	for color in ["963e59", "b95f77", "e5989b", "ffc4ba", "b85c77"]:
		blossoms.append(w.surface(color, .03, .71, 7))
	for i in 24:
		var rail := _bay(i, 24, 13.2)
		w.box(rail, Vector3(-1.722, -2.23, 0.), Vector3(.27, 5.13, .32), cedar)
		for y in [-1.48, -.24]:
			w.box(rail, Vector3(0., y, .0), Vector3(3.68, .159, .25), cedar)
		if i % 3 == 1:
			_lantern(rail, Vector3(-1.722, 1.11, 0.), 1.18)
		if i % 8 == 0:
			var gate := _bay(i, 24, 19.5)
			for signum in [-1, 1]:
				w.turned(gate, Vector3(3.08 * signum, 0., 0.), [.412, -4.8, .306, 4.4], cedar, 16)
				w.turned(gate, Vector3(3.08 * signum, 0., 0.), [.479, -4.8, .459, -2.2], ink, 16)
				w.box(gate, Vector3(3.07 * signum, 4.23, 0.), Vector3(1.1, .29, .84), ink)
				w.bar(gate, Vector3(3.25 * signum, 4.78, 0.), Vector3(5.44 * signum, 5.21, 0.), .4, ink)
			w.box(gate, Vector3(0., 3.32, 0.), Vector3(9.2, .37, .32), cedar)
			w.box(gate, Vector3(0., 4.52, 0.), Vector3(9.95, .38, .49), cedar)
			w.box(gate, Vector3(0., 4.78, 0.), Vector3(6.84, .45, .84), ink)
			w.box(gate, Vector3(0., 3.89, 0.), Vector3(.67, 1.38, .55), gild)
		if i % 8 == 0 or i % 8 == 7:
			continue
		var tree := _bay(i, 24, random.randf_range(16.5, 28.))
		var split := Vector3(random.randf_range(-1.7, 1.7), random.randf_range(-1.3, 1.5), -.2)
		w.bar(tree, Vector3.DOWN * 4.9, split, .45, bark)
		for j in 6:
			var a := j * TAU / 6.
			var end := split + Vector3(3.92 * cos(a), random.randf_range(1., 4.6), 3.04 * sin(a))
			var elbow := split.lerp(end, .61) + Vector3.DOWN * .87
			w.bar(tree, split, elbow, .228, bark)
			w.bar(tree, elbow, end, .144, bark)
			for k in 6:
				var p := (
					end
					+ Vector3(
						random.randf_range(-1.65, 1.65),
						random.randf_range(-.55, 1.12),
						random.randf_range(-1.76, 1.76)
					)
				)
				var bloom := w.turned(
					tree,
					p,
					[.12, -.87, 1., -.52, 1.42, .04, .86, .64, .013, .89],
					blossoms[random.randi_range(0, 4)],
					8
				)
				bloom.rotation = Vector3(random.randf_range(-.34, .27), a, random.randf_range(-.34, .32))
				var size := random.randf_range(.77, 1.64)
				bloom.scale = Vector3.ONE * size * .73
				for j2 in 52:
					var angle := j2 * 2.39996
					var up := j2 / 26. - .999
					var radius := sqrt(maxf(0., 1. - up * up)) * rnd.randf_range(.97, 1.35)
					var off := Vector3(cos(angle) * radius, .79 * up, sin(angle) * radius)
					var center: Vector3 = tree.transform * (p + off * size)
					mm.set_instance_transform(flower, Transform3D(Basis.IDENTITY, center))
					mm.set_instance_custom_data(
						flower, Color(.46 + up * .25 + rnd.randf_range(-.14, .14), rnd.randf(), rnd.randf())
					)
					flower += 1
	flowers.multimesh = mm
	flowers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(flowers)
