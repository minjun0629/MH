extends Button
const S = preload("res://ui/style.gd")
var symbol := ""
var caption := ""
var tone := "regular"
var font_size := 19
var graphic_size := 23
var highlight := false
var amount := 0.0
var motion: Tween
var glint: GradientTexture2D


func setup(title: String, shape: String, design: String, callback: Callable, hint: String):
	caption = title
	symbol = shape
	tone = design
	tooltip_text = hint
	flat = true
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	for key in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	mouse_entered.connect(_hover.bind(1.))
	mouse_exited.connect(_hover.bind(0.))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	pressed.connect(callback)
	if tone == "gold":
		var grad = Gradient.new()
		grad.colors = PackedColorArray([Color("c99452"), Color("f6db9f"), Color("eed098"), Color("d8a75d")])
		grad.offsets = PackedFloat32Array([0., .29, .63, 1.])
		glint = GradientTexture2D.new()
		glint.gradient = grad
		glint.width = 320
		glint.height = 80
		glint.fill_to = Vector2(1, .57)
	queue_redraw()


func _hover(target: float):
	if motion:
		motion.kill()
	motion = create_tween()
	motion.tween_method(_fade, amount, target, .14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _fade(value: float):
	amount = value
	queue_redraw()


func make_active(yes: bool):
	highlight = yes
	queue_redraw()


func _make_custom_tooltip(for_text: String):
	if for_text.is_empty():
		return null
	var bg := PanelContainer.new()
	var style := S.frame(Color("09131bf9"), 7, S.LINE)
	style.set_content_margin_all(10)
	bg.add_theme_stylebox_override("panel", style)
	var label := Label.new()
	label.text = for_text
	label.add_theme_font_override("font", S.BODY)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", S.TEXT)
	bg.add_child(label)
	return bg


func _draw():
	var hover := 0.0 if disabled else amount
	var focus := has_focus() and not is_hovered()
	var push := int(is_pressed())
	var bounds := Rect2(Vector2.ZERO, size).grow(-push * 1.1)
	var fill := Color("152533dd").lerp(Color("2e3d45"), hover)
	var stroke := Color("a79b8350").lerp(S.GOLD, hover * .83)
	var text_color := S.TEXT
	var symbol_color := S.GOLD
	var corner := 9
	var big := tone == "gold" or tone == "outline"
	var inset = Color.TRANSPARENT
	match tone:
		"gold":
			fill = Color("d0a263")
			text_color = Color("22190e")
			symbol_color = text_color
			stroke = Color("fff1c2")
			corner = 7
		"outline":
			fill = Color("0c1720d1").lerp(Color("202e33"), hover)
			stroke = Color("c9aa70b8").lerp(Color("f4ddae"), hover)
			corner = 7
		"circle":
			corner = 60
			fill = Color("08131d99").lerp(Color("273438f5"), hover)
			symbol_color = S.TEXT.lerp(S.GOLD, hover)
		"bare", "link", "tool":
			stroke = Color.TRANSPARENT
			fill = Color("edc988", hover * .11)
			text_color = Color("c9cdd0").lerp(S.GOLD, hover)
			symbol_color = text_color
			corner = 7
		"danger":
			text_color = S.ROSE
			symbol_color = S.ROSE
			stroke = Color("d06b5c6a").lerp(S.ROSE, hover)
			fill = Color("4522226f").lerp(Color("602c2d"), hover)
		"choice":
			text_color = S.GREY
			symbol_color = S.GREY
			fill = Color("071118b2").lerp(Color("213440"), hover)
			stroke = Color("91a3ad30").lerp(S.GOLD, hover * .57)
	if highlight:
		text_color = S.GOLD
		symbol_color = S.GOLD
		fill = Color("ce9b522b")
		stroke = Color("e4bc746f") if tone != "tool" else Color.TRANSPARENT
	if focus:
		stroke = Color("ffe3aa")
	if disabled:
		text_color.a = .38
		symbol_color.a = .38
		fill.a *= .6
		stroke.a = .2
	draw_style_box(S.frame(fill, corner, stroke, 12 if big else 0), bounds)
	if tone == "gold":
		var points = PackedVector2Array()
		var mapping = PackedVector2Array()
		for v in [
			Vector2(5, 0),
			Vector2(size.x - 5, 0),
			Vector2(size.x, 5),
			size - Vector2(0, 5),
			size - Vector2(5, 0),
			Vector2(5, size.y),
			Vector2(0, size.y - 5),
			Vector2(0, 5)
		]:
			mapping.append(v / size)
			points.append(v / size * (bounds.size - Vector2.ONE * 2.) + bounds.position + Vector2.ONE)
		draw_colored_polygon(points, Color.WHITE, mapping, glint)
		inset = Color("77522b7f")
		draw_style_box(S.frame(Color(1., .98, .87, hover * .24), corner - 2), bounds.grow(-1.))
		draw_style_box(S.frame(Color.TRANSPARENT, corner - 3, inset), bounds.grow(-4.))
		if focus:
			draw_style_box(S.frame(Color.TRANSPARENT, corner + 1, S.GOLD), bounds.grow(3.))
	var font = S.STRONG if tone != "link" else S.BODY
	var h = font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var combined: float = h.x + ((graphic_size + 11.) if symbol != "" and caption != "" else 0.)
	var center = size * .5 + Vector2(0., push)
	var from_x: float = round((size.x - combined) * .5)
	if big and symbol != "":
		from_x = 28.
	if symbol != "":
		var gx = from_x if caption != "" else center.x - graphic_size * .5
		draw_texture_rect(
			S.glyph(symbol),
			Rect2(Vector2(gx, center.y - graphic_size * .5).round(), Vector2.ONE * graphic_size),
			false,
			symbol_color
		)
		from_x += graphic_size + 11.
	if caption != "":
		if big and symbol != "":
			from_x += 6.
			if tone == "gold" or tone == "outline":
				draw_texture_rect(
					S.glyph("arrow"),
					Rect2(size.x - 51. + hover * 4., center.y - 11., 22, 22),
					false,
					symbol_color
				)
		var baseline: float = center.y + (font.get_ascent(font_size) - font.get_descent(font_size)) * .5
		draw_string(
			font,
			Vector2(from_x, baseline).round(),
			caption,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			font_size,
			text_color
		)
