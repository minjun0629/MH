extends RefCounted
## Shared controls use the game's 1152 × 648 design grid.

const FONT = preload("res://art/neodgm.ttf")
const INK := Color("#10182c")
const DARK := Color("#0e1627f5")
const PAPER := Color("#fff0cc")
const GOLD := Color("#ffcf7b")
const MINT := Color("#83ead1")
const MUTED := Color("#b1c4d3")
const RED := Color("#ff9b87")
const LINE := Color("#536378")


static func place(control: Control, bounds: Rect2) -> void:
	control.position = bounds.position
	control.size = bounds.size


static func skin(bg: Color, edge := Color.TRANSPARENT, border := 1, radius := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(border)
	s.set_corner_radius_all(radius)
	s.corner_detail = 1
	s.anti_aliasing = false
	s.content_margin_top = 0
	s.content_margin_bottom = 0
	s.content_margin_left = 0
	s.content_margin_right = 0
	return s


static func panel(parent: Node, bounds: Rect2, bg := DARK, edge := LINE, block := false) -> Panel:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_STOP if block else Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", skin(bg, edge))
	parent.add_child(p)
	place(p, bounds)
	return p


static func rect(parent: Node, bounds: Rect2, tint: Color) -> ColorRect:
	var p := ColorRect.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.color = tint
	parent.add_child(p)
	place(p, bounds)
	return p


static func label(parent: Node, value: String, bounds: Rect2, px := 16, tint := PAPER, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", tint)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = align
	# Wrap before layout so a long translation never stretches its parent.
	if bounds.size.y >= px*2 and not value.contains("\n"):
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.clip_text = true
	parent.add_child(l)
	place(l, bounds)
	l.text = value
	return l


static func center(parent: Node, value: String, bounds: Rect2, px := 16, tint := PAPER) -> Label:
	return label(parent, value, bounds, px, tint, HORIZONTAL_ALIGNMENT_CENTER)


static func icon(parent: Node, tex: Texture2D, bounds: Rect2) -> TextureRect:
	var holder := TextureRect.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	holder.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	holder.texture = tex
	parent.add_child(holder)
	place(holder, bounds)
	return holder


static func paint(button: Button, accent := false) -> void:
	var normal := skin(Color("#ffcf7b") if accent else Color("#19283ef5"), Color("#ffeab0") if accent else Color("#58677b"), 2, 4)
	normal.shadow_color = Color("#060c19b2")
	normal.shadow_offset = Vector2(0, 3)
	normal.shadow_size = 1
	var hover := skin(Color("#ffe6a6") if accent else Color("#2e455c"), GOLD, 2, 4)
	var down := skin(Color("#d49b57") if accent else Color("#274451"), MINT, 2, 4)
	for key in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var style: StyleBox = normal
		match key:
			"hover", "hover_pressed": style = hover
			"pressed": style = down
			"disabled": style = skin(Color("#131c2bdf"), Color("#344459"), 1)
			"focus": style = StyleBoxEmpty.new()
		button.add_theme_stylebox_override(key, style)
	button.add_theme_color_override("font_color", INK if accent else PAPER)
	button.add_theme_color_override("font_hover_color", INK if accent else GOLD)
	button.add_theme_color_override("font_pressed_color", INK if accent else MINT)
	button.add_theme_color_override("font_disabled_color", Color("#8292a6"))


static func button(parent: Node, value: String, bounds: Rect2, action := Callable(), accent := false, px := 16) -> Button:
	var b := Button.new()
	b.text = value
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", FONT)
	b.add_theme_font_size_override("font_size", px)
	paint(b, accent)
	if action.is_valid():
		b.pressed.connect(action)
	parent.add_child(b)
	place(b, bounds)
	return b


static func clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
