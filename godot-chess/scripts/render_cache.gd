extends SubViewport
## On CPU rasterizers, retain the last real camera frame between changes.
## Text, dialogs and clocks stay at native resolution on the parent viewport.
var parent_view: Viewport
var display: TextureRect
var interactive := false
var full_quality := true
var artist


static func needed() -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	if OS.get_cmdline_user_args().has("continuous"):
		return false
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	for cpu in ["llvmpipe", "softpipe", "swiftshader", "software rasterizer"]:
		if adapter.contains(cpu):
			return true
	return false


func attach(host: Node, stage: Node3D):
	artist = stage
	parent_view = host.get_viewport()
	own_world_3d = true
	name = "ChessSurface"
	render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(self)
	display = TextureRect.new()
	host.add_child(display)
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display.texture = get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_resize()
	parent_view.size_changed.connect(_resize)
	stage.reparent(self)
	stage.frame_changed.connect(paint)


func _resize():
	size = Vector2i(parent_view.get_visible_rect().size * parent_view.get_stretch_transform().get_scale())
	paint()


func paint():
	render_target_update_mode = SubViewport.UPDATE_ONCE


func quality(high: bool):
	full_quality = high
	_set_filters()


func gesture(is_moving: bool):
	if interactive == is_moving:
		return
	interactive = is_moving
	_set_filters()


func _set_filters():
	msaa_3d = Viewport.MSAA_2X if full_quality and not interactive else Viewport.MSAA_DISABLED
	scaling_3d_scale = .65 if interactive else 1.
	artist.key.shadow_enabled = not interactive
	artist.optical.visible = not interactive
	artist.show_reflections = full_quality and not interactive
	artist.face.set_shader_parameter("reflectivity", 1. if artist.show_reflections else 0.)
	artist.reflect()


func logical_to_pixel(where: Vector2) -> Vector2:
	return where * Vector2(size) / parent_view.get_visible_rect().size
