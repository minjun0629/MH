extends Control
## 평원 챕터의 방과 경로를 만들고, 현재 방에서 갈 수 있는 다음 방을 표시한다.

signal room_picked(room_id: int)

enum Kind { START, BATTLE, ELITE, BOSS, REST, RECHARGE, DESTINY, IMPRINT, MARKET }

const FONT := preload("res://art/neodgm.ttf")
const LAST_FLOOR := 10
const ELITE_FLOOR := 6
const IMPRINT_FLOOR := 8
const SEED_FLOORS := [3, 8]
const SCAR_FLOORS := [2, 4]
const MAP_SIZE := Vector2(1024, 3072)
const MAP_ZOOM := 0.68
const ICON_SIZE := 91.0
const PLAYER_MARKER_SIZE := 68.0
const PLAYER_MARKER_OFFSET := Vector2(0, -64)
const PLAYER_FACE := preload("res://ATUS_MapScroll/icons/player_face.png")
const MAP_ART := preload("res://ATUS_MapScroll/background/plains_forest_corridor.png")
# 배경의 양옆 숲을 피해 가운데 초원에 아이콘과 연결선을 모은다.
const CLEARING_X := [336, 512, 688]
const EDGE_SHADER := preload("res://ATUS_MapScroll/icons/room_icon_outline.gdshader")
const ROOM_NAMES := ["시작", "일반 전투", "정예 전투", "보스", "세계수 씨앗", "세계의 흠", "운명 기억대", "각인대", "별빛 상점"]
const ICONS := {
	Kind.MARKET: preload("res://art/lantern.png"),
	Kind.START: preload("res://ATUS_MapScroll/icons/event_start.png"),
	Kind.BATTLE: preload("res://ATUS_MapScroll/icons/event_battle.png"),
	Kind.ELITE: preload("res://ATUS_MapScroll/icons/event_elite.png"),
	Kind.BOSS: preload("res://ATUS_MapScroll/icons/event_boss.png"),
	Kind.REST: preload("res://ATUS_MapScroll/icons/event_world_tree.png"),
	Kind.RECHARGE: preload("res://ATUS_MapScroll/icons/event_world_scar.png"),
	Kind.DESTINY: preload("res://ATUS_MapScroll/icons/event_destiny.png"),
	Kind.IMPRINT: preload("res://ATUS_Final_Assets/atus_event_rooms/imprint_press/01.png"),
}
class Room:
	var id: int
	var floor_number: int
	var kind: int
	var point: Vector2
	var exits: Array[int] = []

	func _init(room_id: int, floor_index: int, room_kind: int, position: Vector2) -> void:
		id = room_id
		floor_number = floor_index
		kind = room_kind
		point = position

var chapter := 1
var last_floor := LAST_FLOOR
var rooms: Array[Room] = []
var visited: Array[int] = []
var current_room: Room
var last_visited_scar: Room
var in_reverse_world := false:
	set(value):
		in_reverse_world = value
		_content.queue_redraw()
var _buttons: Array[TextureButton] = []
var _outline_material := ShaderMaterial.new()
var _taken_paths: Dictionary[Vector2i, bool] = {}
var _scroll: ScrollContainer
var _content: Control
var _map_scale := 1.0
var _map_origin := Vector2.ZERO
var _player_marker: TextureRect
var _marker_point := Vector2.ZERO
var _travel_tween: Tween
var _hover_tweens: Dictionary[TextureButton, Tween] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_outline_material.shader = EDGE_SHADER
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_STOP
	_scroll = ScrollContainer.new()
	_scroll.name = "MapScroll"
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(_scroll)
	_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_content = Control.new()
	_content.name = "MapContent"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.draw.connect(_draw_map)
	_scroll.add_child(_content)

	var face := AtlasTexture.new()
	face.atlas = PLAYER_FACE
	face.region = Rect2(169, 217, 916, 810)
	face.filter_clip = true
	_player_marker = TextureRect.new()
	_player_marker.name = "PlayerMarker"
	_player_marker.texture = face
	_player_marker.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_player_marker.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_player_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_marker.z_index = 2
	_player_marker.hide()
	_content.add_child(_player_marker)
	resized.connect(_layout_map)


func generate(map_seed: int = -1, act := 1) -> void:
	chapter = act
	last_floor = LAST_FLOOR if chapter == 1 else 6
	if _travel_tween:
		_travel_tween.kill()
		_travel_tween = null
	_hover_tweens.clear()
	if map_seed == -1:
		_rng.randomize()
	else:
		_rng.seed = map_seed
	for button in _buttons:
		_content.remove_child(button)
		button.queue_free()
	_buttons.clear()
	rooms.clear()
	visited.clear()
	last_visited_scar = null
	_taken_paths.clear()

	var scar_floor: int = SCAR_FLOORS[_rng.randi_range(0, SCAR_FLOORS.size() - 1)]
	var previous: Array[Room] = []
	for floor_index in range(last_floor + 1):
		var kinds := _room_kinds(floor_index, scar_floor)
		var layer: Array[Room] = []
		var positions: Array = [512] if kinds.size() == 1 else CLEARING_X.duplicate()
		while positions.size() > kinds.size():
			positions.remove_at(_rng.randi_range(0, positions.size() - 1))
		for lane in kinds.size():
			var x: float = positions[lane] + _rng.randi_range(-10, 10)
			var room := Room.new(rooms.size(), floor_index, kinds[lane], Vector2(x, _floor_y(floor_index)))
			layer.append(room)
			rooms.append(room)
			_add_room_button(room)
		_connect_layers(previous, layer)
		previous = layer

	visited.append(0)
	current_room = rooms[0]
	_marker_point = current_room.point
	_player_marker.show()
	_layout_map()
	_scroll.scroll_vertical = 0
	_refresh()


func _room_kinds(floor_index: int, scar_floor: int) -> Array[Kind]:
	if floor_index == 0:
		return [Kind.START]
	if floor_index == last_floor:
		return [Kind.BOSS]
	if chapter == 2:
		match floor_index:
			1: return [Kind.BATTLE, Kind.BATTLE]
			2: return [Kind.RECHARGE, Kind.MARKET]
			3: return [Kind.ELITE]
			4: return [Kind.REST, Kind.IMPRINT, Kind.BATTLE]
			5: return [Kind.MARKET, Kind.DESTINY]
	match floor_index:
		1: return [Kind.BATTLE, Kind.BATTLE]
		5: return [Kind.MARKET]
		ELITE_FLOOR: return [Kind.ELITE]
		7: return [Kind.DESTINY]
		IMPRINT_FLOOR: return [Kind.REST, Kind.IMPRINT, Kind.BATTLE]
	var kinds: Array[Kind] = [Kind.BATTLE, Kind.BATTLE]
	if floor_index in SEED_FLOORS:
		kinds[0] = Kind.REST
	elif floor_index == scar_floor:
		kinds[1] = Kind.RECHARGE
	if _rng.randi_range(0,1) == 1:
		kinds.reverse()
	return kinds


func _connect_layers(previous: Array[Room], next: Array[Room]) -> void:
	if previous.is_empty():
		return
	# 양쪽 층을 왼쪽에서 오른쪽으로 잇고, 방 수가 다르면 같은 방을 한 번 더 연결한다.
	var edge_count := maxi(previous.size(), next.size())
	for index in range(edge_count):
		var progress := float(index) / maxi(1, edge_count - 1)
		var from := previous[roundi(progress * (previous.size() - 1))]
		var to := next[roundi(progress * (next.size() - 1))]
		from.exits.append(to.id)

	# 서로 가까운 방 사이에 선택 가능한 갈림길을 추가한다.
	for from in previous:
		for to in next:
			if absf(from.point.x - to.point.x) > 330.0 or from.exits.has(to.id):
				continue
			if _rng.randf() < 0.44 and not _crosses_path(from, to, previous):
				from.exits.append(to.id)
		from.exits.sort()


func _crosses_path(from: Room, to: Room, previous: Array[Room]) -> bool:
	for other in previous:
		for destination_id in other.exits:
			var destination := rooms[destination_id]
			if (other.point.x - from.point.x) * (destination.point.x - to.point.x) < 0.0:
				return true
	return false


func _floor_y(floor_index: int) -> float:
	return 144.0 + 272.0 * floor_index


func enter_room(room_id: int) -> bool:
	if _travel_tween or current_room == null or not current_room.exits.has(room_id):
		return false
	_taken_paths[Vector2i(current_room.id, room_id)] = true
	current_room = rooms[room_id]
	if not visited.has(room_id):
		visited.append(room_id)
	if current_room.kind == Kind.RECHARGE:
		last_visited_scar = current_room
	_follow_marker(current_room.point)
	_refresh()
	return true


func return_to_last_scar() -> bool:
	if last_visited_scar == null:
		return false
	current_room = last_visited_scar
	_follow_marker(current_room.point)
	_refresh()
	return true


func _refresh() -> void:
	for room in rooms:
		var button := _buttons[room.id]
		var available := current_room.exits.has(room.id)
		button.disabled = not available
		if not available:
			_reset_icon_scale(button)
		if room == current_room:
			button.modulate = Color(1.24, 1.16, 0.83)
		elif available:
			button.modulate = Color.WHITE
		elif visited.has(room.id):
			button.modulate = Color("#e7b999")
		else:
			button.modulate = Color("#b6c3b3")
	_content.queue_redraw()


func _add_room_button(room: Room) -> void:
	var button := TextureButton.new()
	button.name = "Room_%d" % room.id
	button.texture_normal = ICONS[room.kind]
	button.tooltip_text = "층 %d · %s" % [room.floor_number, ROOM_NAMES[room.kind]]
	button.texture_disabled = button.texture_normal
	if room.kind in [Kind.BATTLE, Kind.BOSS]:
		button.material = _outline_material
	button.ignore_texture_size = true
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.mouse_force_pass_scroll_events = true
	button.mouse_entered.connect(_animate_icon.bind(button, true))
	button.mouse_exited.connect(_animate_icon.bind(button, false))
	button.pressed.connect(_travel_to_room.bind(room.id))
	_content.add_child(button)
	_buttons.append(button)


func _reset_icon_scale(button: TextureButton) -> void:
	if _hover_tweens.has(button):
		_hover_tweens[button].kill()
		_hover_tweens.erase(button)
	button.scale = Vector2.ONE


func _animate_icon(button: TextureButton, hovered: bool) -> void:
	if button.disabled or _travel_tween:
		return
	if _hover_tweens.has(button):
		_hover_tweens[button].kill()
	var target_scale := Vector2.ONE * (1.18 if hovered else 1.0)
	var animation := button.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_hover_tweens[button] = animation
	animation.tween_property(button, "scale", target_scale, 0.14)


func _travel_to_room(room_id: int) -> void:
	if _travel_tween or current_room == null or not current_room.exits.has(room_id) or not is_visible_in_tree():
		return
	for button in _hover_tweens.keys():
		_reset_icon_scale(button)
	var start := current_room.point
	var destination := rooms[room_id].point
	_travel_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_follow_marker(start)
	_travel_tween.tween_method(_follow_marker, start, destination, 0.55)
	_travel_tween.tween_callback(func() -> void:
		_travel_tween = null
		room_picked.emit(room_id)
	)


func _set_marker_point(point: Vector2) -> void:
	_marker_point = point
	var center := _map_origin + (point + PLAYER_MARKER_OFFSET) * _map_scale
	_player_marker.position = (center - _player_marker.size * 0.5).round()


func _follow_marker(point: Vector2) -> void:
	_set_marker_point(point)
	# Leave the next layer and the avatar in view, even after restoring a save.
	_scroll.scroll_vertical = maxi(0,roundi(point.y * _map_scale - 209.0))


func _layout_map() -> void:
	_map_scale = maxf(size.x, 1.0) / MAP_SIZE.x * MAP_ZOOM
	_map_origin.x = (size.x - MAP_SIZE.x * _map_scale) * 0.5
	_content.custom_minimum_size.y = roundf(MAP_SIZE.y * _map_scale)
	var icon_size := roundf(ICON_SIZE * _map_scale)
	for room in rooms:
		var button := _buttons[room.id]
		button.size = Vector2(icon_size, icon_size)
		button.position = (_map_origin + room.point * _map_scale - button.size * 0.5).round()
		button.pivot_offset = button.size * 0.5
	var marker_size := roundf(PLAYER_MARKER_SIZE * _map_scale)
	_player_marker.size = Vector2(marker_size, marker_size)
	_set_marker_point(_marker_point)
	_content.queue_redraw()


func _draw_map() -> void:
	var ground_tint := Color("#bca0fc") if in_reverse_world else (Color("#8eaffc") if chapter == 2 else Color.WHITE)
	_content.draw_rect(Rect2(Vector2.ZERO, _content.size), Color("#0e1728"))
	_content.draw_texture_rect(MAP_ART, Rect2(_map_origin, MAP_SIZE * _map_scale), false, ground_tint)
	if current_room == null:
		return
	for room in rooms:
		for next_id in room.exits:
			var tint := Color("#dddcc0")
			if _taken_paths.has(Vector2i(room.id, next_id)):
				tint = Color("#da835f")
			elif room == current_room:
				tint = Color("#f4c663")
			var destination := rooms[next_id]
			_draw_route(room.point, destination.point, tint)
	for next_id in current_room.exits:
		var center := _map_origin + rooms[next_id].point * _map_scale
		var radius := _map_scale * ICON_SIZE * 0.54
		_content.draw_circle(center,radius,Color("#1a1726b8"))
		_content.draw_arc(center,radius,0,TAU,32,Color("#ffcf7b"),3.0)
		_content.draw_arc(center,radius+4,0,TAU,32,Color("#2c2135"),2.0)
		var badge := (center + Vector2(-radius*0.86,-radius*0.86)).round()
		_content.draw_circle(badge,15,Color("#231729"))
		_content.draw_circle(badge,13,Color("#ffcf7b"))
		_content.draw_string(FONT,badge+Vector2(-12,6),str(current_room.exits.find(next_id)+1),HORIZONTAL_ALIGNMENT_CENTER,24,18,Color("#101a2e"))


func _draw_route(from: Vector2, to: Vector2, tint: Color) -> void:
	# 길의 양 끝을 아이콘에서 띄우고, 각 점선 조각에만 테두리를 그린다.
	var direction := from.direction_to(to)
	var inset := ICON_SIZE * 0.67
	var start := from + direction * inset
	var length := from.distance_to(to) - inset * 2.0
	for offset in range(0, ceili(length), 46):
		var a := (_map_origin + (start + direction * offset) * _map_scale).round()
		var b := (_map_origin + (start + direction * minf(offset + 28.0, length)) * _map_scale).round()
		_content.draw_line(a, b, Color("#253421"), maxf(1.0, 12.0 * _map_scale))
		_content.draw_line(a, b, tint, maxf(1.0, 8.0 * _map_scale))


func snapshot() -> Dictionary:
	return {"visited": visited.duplicate(), "current":current_room.id, "paths":_taken_paths.keys(),
		"scar": last_visited_scar.id if last_visited_scar != null else -1}


func restore(state: Dictionary) -> bool:
	if typeof(state.get("visited")) != TYPE_ARRAY or typeof(state.get("paths")) != TYPE_ARRAY:
		return false
	if typeof(state.get("current")) != TYPE_INT or typeof(state.get("scar")) != TYPE_INT:
		return false
	for index in state.visited:
		if typeof(index) != TYPE_INT or index < 0 or index >= rooms.size():
			return false
	if not state.visited.has(state.current) or (state.scar != -1 and not state.visited.has(state.scar)):
		return false
	for path in state.paths:
		if typeof(path) != TYPE_VECTOR2I or not state.visited.has(path.x) or not state.visited.has(path.y):
			return false
		if path.y not in rooms[path.x].exits:
			return false
	for path in state.paths:
		_taken_paths[path] = true
	visited.assign(state.visited)
	current_room = rooms[state.current]
	last_visited_scar = rooms[state.scar] if state.scar >= 0 else null
	_refresh()
	_follow_marker(current_room.point)
	return true


func travel(index: int) -> void:
	if index >= 0 and index < current_room.exits.size():
		_travel_to_room(current_room.exits[index])


func formation(room: Room) -> Array[StringName]:
	# Commit the encounter to the route instead of rerolling after a click.
	var lane := 0
	for other in rooms:
		if other.floor_number == room.floor_number and other.id < room.id:
			lane += 1
	if room.kind == Kind.BOSS:
		if chapter == 2:
			return [&"mirror"]
		return [&"panda_boss"]
	if room.kind == Kind.ELITE:
		if chapter == 2:
			return [&"frost_knight",&"ember",&"mist"]
		return [&"polar_bear",&"red_panda"]
	if room.kind != Kind.BATTLE:
		return []
	if chapter == 2:
		if lane == 0:
			return [&"ember",&"mist"]
		return [&"frost_knight",&"bear_shield"]
	if room.floor_number == 1:
		if lane == 0:
			return [&"bear_thrower"]
		return [&"bear_shield"]
	if room.floor_number >= 8:
		if lane == 0:
			return [&"polar_bear"]
		return [&"bear_thrower",&"red_panda"]
	match (room.floor_number + lane) % 3:
		0: return [&"bear_thrower",&"bear_shield"]
		1: return [&"bear_thrower",&"bear_thrower"]
		_: return [&"bear_shield",&"bear_shield"]
