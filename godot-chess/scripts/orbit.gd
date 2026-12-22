extends RefCounted
## Perspective orbit. Solve the visible frustum against the eight outer
## corners and the tallest figures, so a turn never clips a corner.
const Stage = preload("res://scripts/atelier.gd")
var stage: Stage
var target_yaw := 0.
var pitch := 47.5
var target_pitch := 47.5
var yaw := 0.
var lens := 31.
var target_lens := 31.
var zoom := 1.0
var target_zoom := 1.0
var offset := Vector3.ZERO
var side := 1
var view_name := "free"
var dirty := true
var animated := true
var bounds := PackedVector3Array()
var focus_point := Vector3.ZERO
var focus_target := Vector3.ZERO
var close_weight := 0.
var close_target := 0.


func _init(scene: Stage):
	stage = scene
	for i in [-1., 1.]:
		for k in [-1., 1.]:
			bounds.append(Vector3(i * 4.65, -.49, k * 4.65))
			bounds.append(Vector3(i * 4.63, .013, k * 4.63))
			bounds.append(Vector3(i * 3.81, 1.31, k * 3.81))
			bounds.append(Vector3(i * 1.53, 1.83, k * 3.59))


func _shortest(angle: float) -> float:
	return yaw + wrapf(angle - yaw, -PI, PI)


func start(color: int, moving: bool):
	side = color
	reset("free")
	snap()
	stage.board_shot()
	if moving:
		pitch = 28.
		yaw = target_yaw - .28
		zoom = 1.18
		dirty = true
	update(0.)


func follow(index: int, arriving_code := 0):
	if view_name != "close" or index < 0:
		return
	# The animated piece may still be at its source, with the captured
	# miniature occupying the destination until the projectile hits.
	if not arriving_code and not stage.pieces.has(index):
		return
	var kind := absi(arriving_code if arriving_code else stage.pieces[index].get_meta("code"))
	focus_target = stage.square(index) + Vector3.UP * (stage.unit_size * stage.HEIGHTS[kind] * .47)
	offset = Vector3.ZERO
	dirty = true


func close_up(index: int):
	view_name = "close"
	target_yaw = _shortest(.57 + (0. if side == 1 else PI))
	target_pitch = 17.5
	target_lens = 28.
	target_zoom = 1.
	close_target = 1.
	follow(index)
	dirty = true


func reset(which: String):
	close_target = 0.
	var overhead := which == "top"
	var skew := deg_to_rad(8. if stage.tactical else 16.5) if which == "free" else 0.
	target_yaw = _shortest(skew + (0. if side == 1 else PI))
	target_pitch = 89.85 if overhead else (55.5 if which == "front" else (51. if stage.tactical else 47.5))
	target_lens = 12. if overhead else 31.
	target_zoom = 1.
	offset = Vector3.ZERO
	view_name = which
	dirty = true


func flip():
	side *= -1
	target_yaw += PI
	offset = Vector3.ZERO
	dirty = true


func rotate(delta: Vector2):
	target_yaw -= delta.x * .0062
	target_pitch = clampf(target_pitch + delta.y * .155, 6.5, 89.85)
	if view_name != "close":
		target_lens = 31.
		view_name = "free"
	dirty = true


func magnify(amount: float):
	if view_name == "close":
		target_zoom = clampf(target_zoom * pow(.888, amount), .52, 2.35)
	else:
		target_zoom = clampf(target_zoom * pow(.888, amount), .245, 1.38)
	dirty = true


func pan(delta: Vector2):
	var span := 2. * stage.cam_distance * tan(deg_to_rad(stage.cam.fov * .5))
	var units := span / stage.get_tree().root.get_visible_rect().size.y
	offset += (stage.cam.basis.x * (-delta.x) + stage.cam.basis.y * delta.y) * units
	offset.x = clampf(offset.x, -3.95, 3.95)
	offset.z = clampf(offset.z, -3.95, 3.95)
	offset.y = clampf(offset.y, -1.2, 1.3)
	dirty = true


func snap():
	pitch = target_pitch
	yaw = target_yaw
	lens = target_lens
	zoom = target_zoom
	close_weight = close_target
	focus_point = focus_target
	dirty = true


func update(dt: float):
	if not dirty:
		return
	var f := 1. - exp(-dt * 13.)
	yaw = lerpf(yaw, target_yaw, f)
	pitch = lerpf(pitch, target_pitch, f)
	lens = lerpf(lens, target_lens, f)
	zoom = lerpf(zoom, target_zoom, f)
	var slide := 1. - exp(-dt * 8.6)
	close_weight = lerpf(close_weight, close_target, slide)
	focus_point = focus_point.lerp(focus_target, slide)
	if (
		not animated
		or (
			absf(target_yaw - yaw) < .0003
			and absf(target_pitch - pitch) < .015
			and absf(target_lens - lens) < .015
			and absf(target_zoom - zoom) < .00025
			and absf(close_weight - close_target) < .0002
			and focus_point.distance_to(focus_target) < .0004
		)
	):
		snap()
		dirty = false
	var size := stage.get_tree().root.get_visible_rect().size
	var aspect := size.aspect()
	var user_vertical := minf(.83, 1. - 188. / size.y)
	var user_horizontal := maxf(.625, 1. - 547. / size.x)
	if stage.tactical:
		user_vertical = minf(.846, 1. - 217. / size.y)
		user_horizontal = maxf(.591, 1. - 580. / size.x)
	var pan_x := Vector3(cos(yaw), 0., -sin(yaw))
	var angle := deg_to_rad(pitch)
	var normal := Vector3(sin(yaw) * cos(angle), sin(angle), cos(yaw) * cos(angle))
	var pan_y := normal.cross(pan_x)
	var tan_y := tan(deg_to_rad(lens * .5)) * user_vertical
	var tan_x := tan(deg_to_rad(lens * .5)) * user_horizontal * aspect
	var top := -INF
	var bottom := INF
	var dist := 0.
	for point in bounds:
		var v := point * (Vector3(1.03, 1., 1.04) if stage.tactical else Vector3.ONE)
		var z := normal.dot(v)
		var y := pan_y.dot(v)
		top = maxf(top, y + tan_y * z)
		bottom = minf(bottom, y - tan_y * z)
		dist = maxf(dist, absf(pan_x.dot(v)) / tan_x + z)
	var shift := (top + bottom) * .5 + (.275 if stage.tactical else 0.)
	var pivot := (pan_y * shift).lerp(focus_point, close_weight) + offset
	var distance := lerpf(maxf(dist, (top - bottom) * .5 / tan_y), 5.74, close_weight) * zoom
	# Hold the eye above the playing surface even during a low, zoomed pan.
	pivot.y = maxf(pivot.y, .29 - normal.y * distance)
	stage.pose(yaw, pitch, distance, pivot, lens)
