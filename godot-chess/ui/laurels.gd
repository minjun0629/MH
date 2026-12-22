extends Control
## An engraved wreath unfolding around the final result.
const S = preload("res://ui/style.gd")
var reveal := 1.


func play():
	reveal = 0.
	var tw := create_tween()
	tw.tween_method(_set_reveal, 0., 1., .84).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _set_reveal(amount: float):
	reveal = amount
	queue_redraw()


func _draw():
	for side in [-1, 1]:
		var previous := Vector2(size.x * .5 + side * 67., 91.)
		for i in 11:
			var t := float(i + 1) / 11.
			var opacity := smoothstep(t - .3, t, reveal)
			var p := Vector2(size.x * .5 + side * (67. + 119. * sin(t * 1.53)), 91. - t * t * 78.)
			var along := (p - previous).normalized()
			var across := along.orthogonal()
			draw_line(previous, p, Color(S.HONEY, opacity * .9), 1.45, true)
			for dir in [-1., 1.]:
				var v: Vector2 = (along + dir * across * .78).normalized()
				var c := p + v * 10.
				var w := v.orthogonal() * 3.75 * (1.1 - t * .45)
				draw_colored_polygon(
					PackedVector2Array([p, c + w, p + v * 19., c - w]),
					Color(S.HONEY.lerp(S.GOLD, t), opacity * .87)
				)
			previous = p
		for k in 16:
			var angle := k * 3.802
			var origin := Vector2(size.x * .5 + side * 157., 57.)
			var p := origin + Vector2(cos(angle) * 73., sin(angle) * 55.) * reveal
			var alpha := sin(PI * reveal)
			draw_circle(p, (k % 3 + 1) * .8, Color(S.GOLD, clampf(alpha, 0., 1.)), true, -1., true)
