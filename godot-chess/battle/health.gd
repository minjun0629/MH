extends Control
## Fixed-size indicators projected from world positions into the UI canvas.
const Board = preload("res://battle/board.gd")
const S = preload("res://ui/style.gd")
const TEAM = {1: Color("79edeb"), -1: Color("ff725d")}
var studio
var game
var selected := -1
var preview: Array = []
var show_all := true
var active := true
var screen_scale := Vector2.ONE


func project(where: Vector3) -> Vector2:
	return studio.cam.unproject_position(where) * screen_scale


func _draw():
	if not game or not studio or not active:
		return
	var vp: Vector2 = studio.get_viewport().get_visible_rect().size
	screen_scale = size / vp
	var seen := {}
	for impact in preview:
		seen[impact.x] = impact
	for i in studio.pieces:
		var id: int = game.b[i]
		if not id:
			continue
		var team := signi(id)
		var life: int = game.hp[i]
		var cap: int = Board.LIFE[absi(id)]
		var chosen: bool = i == selected or seen.has(i)
		if not show_all and not chosen and life == cap and not game.armor[i]:
			continue
		var piece: Node3D = studio.pieces[i]
		var top: Vector3 = piece.position + Vector3.UP * (studio.HEIGHTS[absi(id)] * studio.unit_size + .072)
		if studio.cam.is_position_behind(top):
			continue
		var p := project(top).round()
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue
		var projected: Vector2 = project(piece.position)
		p.y = minf(p.y, projected.y - 22.)
		var span := 46. if cap > 5 else 36.
		var origin := Vector2(p.x - span * .5, p.y - 8.)
		var spent: bool = i in game.spent
		var fill: Color = TEAM[team]
		if spent:
			fill = fill.darkened(.48)
		var border := Color("ffe6a6") if chosen else Color("08101ad9")
		draw_style_box(
			S.frame(Color("07111ef0"), 4, border), Rect2(origin - Vector2(3, 3), Vector2(span + 6., 12.))
		)
		var interval := span / cap
		var future: int = life
		if seen.has(i):
			var next = seen[i]
			future = clampi(life + next.y + mini(-mini(next.y, 0), game.armor[i]), 0, cap)
		for k in cap:
			var col: Color = fill if k < life else Color("3c454a")
			if k < life and k >= future:
				col = Color("fff3b4")
			if k >= life and k < future:
				col = Color("5efa8d")
			draw_rect(Rect2(origin + Vector2(k * interval, 0.), Vector2(maxf(1., interval - .96), 6.)), col)
		if game.armor[i] > 0:
			draw_rect(Rect2(origin - Vector2(0., 5.), Vector2(span * .5 * game.armor[i], 2.5)), Color("94cfff"))
		if spent:
			draw_line(origin + Vector2(-13., 2.), origin + Vector2(-10., 5.), S.GREY, 2., true)
			draw_line(origin + Vector2(-10., 5.), origin + Vector2(-5., -.7), S.GREY, 2., true)
		if seen.has(i):
			var text: String = "격파" if future <= 0 else ("%+d" % (future - life) if life != future else "방어")
			var ink := S.ROSE if future < life else S.MINT
			var rect := Rect2(p - Vector2(29., 40.), Vector2(58., 26.))
			draw_style_box(S.frame(Color("09111eee"), 6, ink), rect)
			draw_string(
				S.STRONG, rect.position + Vector2(0., 19.), text, HORIZONTAL_ALIGNMENT_CENTER, 58., 16, ink
			)
