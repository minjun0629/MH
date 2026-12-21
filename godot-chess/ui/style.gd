extends RefCounted

const BODY = preload("res://assets/type/Pretendard-Medium.woff")
const STRONG = preload("res://assets/type/Pretendard-SemiBold.woff")
const DISPLAY = preload("res://assets/type/Cinzel.woff")
const TEXT = Color("f7f0e2")
const GOLD = Color("edcb8b")
const HONEY = Color("bd9053")
const GREY = Color("a5b1bc")
const INK = Color("0c151f")
const LINE = Color("d3af7742")
const MINT = Color("96d5c1")
const ROSE = Color("ff9885")
static var cache := {}


static func glyph(key: String) -> Texture2D:
	if key == "":
		return null
	if not cache.has(key):
		cache[key] = load("res://assets/icons/%s.svg" % key)
	return cache[key]


static func face(base: Font, spacing := 0) -> Font:
	if not spacing:
		return base
	var spaced := FontVariation.new()
	spaced.base_font = base
	spaced.spacing_glyph = spacing
	return spaced


static func frame(background: Color, corner := 12, border := Color.TRANSPARENT, shadow := 0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.set_corner_radius_all(corner)
	box.corner_detail = 12
	if border.a > 0:
		box.border_color = border
		box.set_border_width_all(1)
	if shadow > 0:
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0, 6)
		box.shadow_color = Color(0., 0., 0., .31)
	return box


static func place(parent: Node, control: Control, rect: Rect2) -> Control:
	parent.add_child(control)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.position = rect.position
	control.size = rect.size
	return control


static func block(
	parent: Node, rect: Rect2, color: Color, radius := 0, border := Color.TRANSPARENT, shadow := 0
) -> Panel:
	var item := Panel.new()
	item.add_theme_stylebox_override("panel", frame(color, radius, border, shadow))
	place(parent, item, rect)
	return item


static func caption(
	parent: Node,
	rect: Rect2,
	text: String,
	px := 18,
	color := TEXT,
	font: Font = BODY,
	align := HORIZONTAL_ALIGNMENT_LEFT,
	tracking := 0
) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = align
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.add_theme_font_override("font", face(font, tracking))
	node.add_theme_font_size_override("font_size", px)
	node.add_theme_color_override("font_color", color)
	place(parent, node, rect)
	return node


static func icon(parent: Node, rect: Rect2, key: String, color := TEXT) -> TextureRect:
	var node := TextureRect.new()
	node.texture = glyph(key)
	node.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.modulate = color
	place(parent, node, rect)
	return node


static func diamond(parent: Node, center: Vector2, width: float, color := GOLD) -> Panel:
	var item := block(parent, Rect2(center - Vector2.ONE * width * .5, Vector2.ONE * width), color)
	item.pivot_offset = Vector2.ONE * width * .5
	item.rotation = PI * .25
	return item


static func gradient(parent: Node, rect: Rect2, colors: Array, stops: Array, vertical := false) -> TextureRect:
	var gradient_color := Gradient.new()
	gradient_color.colors = PackedColorArray(colors)
	gradient_color.offsets = PackedFloat32Array(stops)
	var tex := GradientTexture2D.new()
	tex.width = 4 if vertical else 512
	tex.height = 512 if vertical else 4
	tex.gradient = gradient_color
	tex.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
	var node := TextureRect.new()
	node.texture = tex
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place(parent, node, rect)
	return node
