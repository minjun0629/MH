extends Node3D
## Projectiles, radial impacts and shards inhabit the same 3D space as the
## miniatures. All effects can be retired immediately on a replay or resync.
const Aura = preload("res://shaders/aura.gdshader")
const Ring = preload("res://shaders/sanctum.gdshader")
const COLORS = [
	Color("e9e7dd"),
	Color("ffc575"),
	Color("74eafa"),
	Color("68ffbd"),
	Color("ffb452"),
	Color("df87ff"),
	Color("73dafa")
]
signal struck(event: Dictionary)
var studio
var layer: Node3D
var action: Tween
var rnd := RandomNumberGenerator.new()
var shake := 0.
var clock := 0.


func setup(scene):
	studio = scene
	studio.add_child(self)
	reset()


func reset():
	if action:
		action.kill()
	if is_instance_valid(layer):
		layer.queue_free()
	layer = Node3D.new()
	add_child(layer)
	shake = 0.
	studio.cam.h_offset = 0.
	studio.cam.v_offset = 0.


func _process(delta: float):
	if shake <= 0.:
		return
	clock += delta
	shake = maxf(0., shake - delta * 9.)
	studio.cam.h_offset = .021 * shake * sin(clock * 101.)
	studio.cam.v_offset = .014 * shake * cos(clock * 125.)


func _hot(hue: Color) -> Material:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = hue
	return mat


func _light(parent: Node3D, hue: Color, radius: float):
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * radius
	var heat := ShaderMaterial.new()
	heat.shader = Aura
	heat.render_priority = 7
	heat.set_shader_parameter("amber", hue)
	heat.set_shader_parameter("strength", 1.34)
	studio.w.solid(parent, quad, heat)


func _flight(f: float, streak: Array, start: Vector3, target: Vector3, height: float):
	for j in streak.size():
		var t := maxf(.0, f - j * .024)
		var shot: Node3D = streak[j]
		shot.visible = t > 0.
		shot.position = start.lerp(target, t) + Vector3.UP * height * (1. - pow(t * 2. - 1., 2.))
		shot.scale = Vector3.ONE * (.65 + .46 * sin(t * PI)) * (1. - .84 * j / streak.size())
		shot.rotation.y = t * 6.28


func _scatter(t: float, points: Array):
	for spark in points:
		spark[0].position = spark[1] * t - Vector3.UP * (t * t * 1.36)
		spark[0].scale = Vector3.ONE * (1. - t * .99)
		spark[0].rotation.x = t * 8.


func burst(center: Vector3, hue: Color, power: float):
	var n := Node3D.new()
	layer.add_child(n)
	n.position = center
	var rune := ShaderMaterial.new()
	rune.shader = Ring
	rune.set_shader_parameter("hue", hue)
	rune.set_shader_parameter("mode", 2)
	rune.render_priority = 3
	var disc = studio.w.plane(n, Vector3.UP * .042, Vector2.ONE * 1.4, rune)
	disc.scale = Vector3.ONE * .45
	var light := Node3D.new()
	n.add_child(light)
	light.position.y = .28
	_light(light, hue, 3.8 * power)
	var flecks := []
	var hot := _hot(hue)
	for i in 14:
		var step := TAU * i / 14.
		var speed := rnd.randf_range(.36, 1.31) * power
		var v := Vector3(sin(step) * speed, rnd.randf_range(1.15, 2.42) * power, cos(step) * speed)
		var chip = studio.w.box(n, Vector3.ZERO, Vector3(.028, .13, .027), hot)
		chip.quaternion = Quaternion(Vector3.UP, v.normalized())
		flecks.append([chip, v])
	var fx := n.create_tween().set_parallel(true)
	fx.tween_method(_scatter.bind(flecks), 0., 1., .53)
	fx.tween_method(func(f): rune.set_shader_parameter("focus", f), 1.62, 0., .47)
	fx.tween_property(disc, "scale", Vector3.ONE * 2.01 * power, .41).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)
	fx.tween_property(light, "scale", Vector3.ONE * .02, .34)
	fx.chain().tween_callback(n.queue_free)


func _impact(event: Dictionary, board: PackedInt32Array, hue: Color):
	struck.emit(event)
	for i in event.removed:
		var d: Vector3 = studio.square(i) - studio.square(event.from)
		studio._remove(i, not studio.fast, d.normalized() if d.length_squared() > .0001 else Vector3.RIGHT)
		burst(studio.square(i), Color("ffc35c"), 1.18)
	if event.dest != event.from:
		studio._relocate(event.from, event.dest, board[event.dest], false)
	elif studio.pieces.has(event.from):
		studio.snap(event.from)
	for hit in event.changes:
		if hit[0] not in event.removed:
			burst(studio.square(hit[0]), hue, .88 if hit[1] else .58)
			if hit[1] < 0 and studio.pieces.has(hit[0]):
				var unit: Node3D = studio.pieces[hit[0]]
				var motion := unit.create_tween()
				var original: Vector3 = unit.rotation
				motion.tween_property(unit, "rotation", original + Vector3(.084, .031, .079), .08)
				motion.tween_property(unit, "rotation", original, .125)
	if event.kind == 2 and event.skill:
		burst(studio.square(event.target), hue, 1.)
	if event.skill and event.kind in [2, 4, 5] or not event.removed.is_empty():
		shake = 1.25
	studio.reflect()


func in_flight() -> bool:
	# Projectile impact may start the piece's own tween on a later frame.
	# Both have to finish before a subsequent order can use that piece.
	return (action != null and action.is_running()) or not studio.animations.is_empty()


func perform(event: Dictionary, board: PackedInt32Array) -> float:
	studio.finish_motion()
	studio.mark(-1, [], [], -1)
	if event.from < 0:
		return 0. if studio.fast else .10
	if studio.fast:
		for i in event.removed:
			studio._remove(i, false)
		if event.dest != event.from:
			studio._relocate(event.from, event.dest, board[event.dest], false)
		studio.reflect()
		return 0.
	var a: Vector3 = studio.square(event.from)
	var b: Vector3 = studio.square(event.target)
	var hue: Color = COLORS[event.kind] if event.skill else Color("ffb76d")
	var delay := 0.
	action = layer.create_tween()
	if (
		event.dest == event.from and event.kind != 6 and a.distance_to(b) > 1.45
		or (event.skill and event.kind in [3, 4, 5])
	):
		var projectile := Node3D.new()
		layer.add_child(projectile)
		var streak := []
		var pigment := _hot(hue)
		for j in 11:
			var pearl = studio.w.sphere(
				projectile, Vector3.ZERO, Vector3.ONE * .108, _hot(hue.lightened(.68)) if j == 0 else pigment
			)
			pearl.visible = false
			pearl.scale = Vector3.ONE
			pearl.mesh.radius = .108
			pearl.mesh.height = .216
			streak.append(pearl)
		_light(streak[0], hue, 1.91)
		var start := a + Vector3.UP * .88
		var end := b + Vector3.UP * .46
		var high := .45
		if event.skill and event.kind == 5:
			start = b + Vector3(1.67, 4.64, .56)
			high = .0
		elif event.skill and event.kind == 4:
			high = 1.16
		delay = .265
		action.tween_method(_flight.bind(streak, start, end, high), 0., 1., delay)
		action.tween_callback(projectile.queue_free)
	elif event.dest == event.from and a != b:
		var unit: Node3D = studio.pieces[event.from]
		action.tween_property(unit, "position", a + (b - a).normalized() * .28 + Vector3.UP * .104, .105)
		delay = .105
	action.tween_callback(_impact.bind(event, board, hue))
	return delay + (.45 if event.kind == 2 else .372)
