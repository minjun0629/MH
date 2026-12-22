extends Control
## Select a ply by tapping or dragging along the win probability chart.
const S = preload("res://ui/style.gd")
const TONES = [S.MINT, S.TEXT, S.GOLD, Color("f9af68"), S.ROSE]
signal picked(index: int)
var data
var pointing := -1


func _ready():
	mouse_filter = MOUSE_FILTER_STOP
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_exited.connect(
		func():
			pointing = -1
			queue_redraw()
	)


func _gui_input(event):
	if data == null or data.grades.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(_locate(event.position.x))
		accept_event()
	if event is InputEventMouseMotion:
		pointing = _locate(event.position.x)
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			picked.emit(pointing)
		queue_redraw()


func _locate(x: float) -> int:
	return clampi(roundi(x / size.x * data.length) - 1, 0, data.grades.size() - 1)


func _draw():
	if data == null or data.length == 0:
		return
	var step: float = size.x / data.length
	draw_rect(Rect2(Vector2.ZERO, size), Color("121f2d"))
	for row in 5:
		var h := size.y * row * .25
		draw_line(Vector2(0., h), Vector2(size.x, h), Color("dad9dc49" if row == 2 else "dad9dc18"))
	for k in 7:
		var x := (k + 1) * size.x / 8.
		draw_line(Vector2(x, 0), Vector2(x, size.y), Color("dad9dc0c"))
	var path := PackedVector2Array()
	for k in data.probabilities.size():
		path.append(Vector2(k * step, (1. - data.probabilities[k] * .01) * size.y))
	if path.size() < 2:
		return
	for i in range(1, path.size()):
		var a := path[i - 1]
		var b := path[i]
		if minf(a.y, b.y) < size.y - .1:
			draw_colored_polygon(
				PackedVector2Array([a, b, Vector2(b.x, size.y + .1), Vector2(a.x, size.y + .1)]),
				Color("f8d29826")
			)
	draw_polyline(path, S.GOLD, 2.6, true)
	for k in data.grades.size():
		if data.grades[k] >= 2:
			draw_circle(path[k + 1], 4., TONES[data.grades[k]], true, -1., true)
	for index in [pointing, data.cursor]:
		if index < 0 or index + 1 >= path.size():
			continue
		var p := path[index + 1]
		var active: bool = index == data.cursor
		draw_line(Vector2(p.x, 0), Vector2(p.x, size.y), S.TEXT if active else S.LINE, 1.2)
		draw_circle(p, 7., S.INK, true, -1., true)
		draw_circle(p, 5., TONES[data.grades[index]], true, -1., true)
