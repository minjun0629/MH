extends Control
## 별 프레임과 소켓 맵의 좌표를 동일한 크기로 그린다.

const FRAME := preload("res://destiny_star/frame.png")
const SOCKET_MAP := preload("res://destiny_star/socket_map.png")

var _mounted_texture: ImageTexture
var fragment_icons: Array[Texture2D] = []:
	set(value):
		fragment_icons = value
		_mount_fragments()
		queue_redraw()


func _mount_fragments() -> void:
	var layout := SOCKET_MAP.get_image()
	var layer := Image.create_empty(layout.get_width(), layout.get_height(), false, Image.FORMAT_RGBA8)
	var palettes: Array = []
	for texture in fragment_icons.slice(0, 5):
		var rows: Array[PackedColorArray] = []
		var source: Image = texture.get_image()
		if source.is_compressed():
			source.decompress()
		for y in source.get_height():
			var row := PackedColorArray()
			for x in source.get_width():
				var color := source.get_pixel(x, y)
				if color.a >= 0.5:
					color.a = 1.0
					row.append(color)
			if not row.is_empty():
				rows.append(row)
		palettes.append(rows)
	for y in layout.get_height():
		for x in layout.get_width():
			var lookup := layout.get_pixel(x, y)
			var slot := lookup.b8 - 1
			if lookup.a8 == 0 or slot < 0 or slot >= palettes.size():
				continue
			var rows: Array = palettes[slot]
			if rows.is_empty():
				continue
			var row: PackedColorArray = rows[roundi(lookup.g * (rows.size() - 1))]
			layer.set_pixel(x, y, row[roundi(lookup.r * (row.size() - 1))])
	_mounted_texture = ImageTexture.create_from_image(layer)


func _draw() -> void:
	var bounds := Rect2(Vector2.ZERO, size)
	draw_texture_rect(FRAME, bounds, false)
	if _mounted_texture != null:
		draw_texture_rect(_mounted_texture, bounds, false)
