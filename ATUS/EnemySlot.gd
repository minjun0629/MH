extends VBoxContainer

signal picked(enemy: VBoxContainer)

@export var enemy_name: String = "변방 경비병"
@export var actor_scene: PackedScene
@export var portrait: Texture2D
@export var max_hp: int = 12
@export var physical_attack: int = 6
@export var defense: int = 1
@export var defense_rate: float = 0.0
@export var speed: int = 10
@export var additional_speed: int = 0
@export_enum("일반", "강한 적", "보스") var rank: int = 0

const CORNER_ART := preload("res://art/combat_ui/target_corner.png")
const CORNER_REGION := Rect2(247, 282, 726, 690)
const CORNER_SIZE := Vector2(20, 19)

const BattleStatuses := preload("res://BattleStatuses.gd")
var statuses := BattleStatuses.new()
var elemental_resistance := 1
var enemy_size := 0
var summoned_turn := 0
var status_row: HBoxContainer

var enemy_id: StringName
var hp: int
var indestructible := false
var actor: AnimatedSprite2D
var _hit_tween: Tween
var _selection_corners: Node2D
@onready var health_bar: ProgressBar = $EnemyHpBar
@onready var image: TextureRect = $EnemyImage
@onready var title: Label = $EnemyName


func _ready() -> void:
	hp = max_hp
	health_bar.max_value = max_hp
	health_bar.value = hp
	title.hide()
	status_row = BattleStatuses.create_row(self, "EnemyStatuses", 2)
	move_child(status_row, health_bar.get_index() + 1)
	if actor_scene:
		# EnemyImage는 클릭 영역이고, 자식 스프라이트의 위치는 발이 닿는 점이야.
		image.texture = null
		actor = actor_scene.instantiate() as AnimatedSprite2D
		# 체구가 작은 적도 전투 화면에서 읽히도록 종별 표시 배율을 맞춘다.
		match String(actor.name):
			"player":
				actor.scale = Vector2(-0.54, 0.54)
				actor.self_modulate = Color("#baa5ff")
			"bear_shield": actor.scale = Vector2.ONE * 1.42
			"bear_thrower":
				actor.scale = Vector2.ONE * 1.62
				actor.sprite_frames = preload("res://ATUS_Final_Assets/godot/sprite_frames/bear_thrower.tres")
			"red_panda": actor.scale = Vector2.ONE * 1.68
			"polar_bear": actor.scale = Vector2.ONE * 1.43
			"panda_boss": actor.scale = Vector2.ONE * 1.20
		actor.play(&"idle")
		image.add_child(actor)
		actor.position = Vector2(image.size.x / 2.0, image.size.y - 8.0).round()
		image.resized.connect(func() -> void:
			actor.position = Vector2(image.size.x / 2.0, image.size.y - 8.0).round()
		)
	elif portrait:
		image.texture = portrait
	_prepare_selection_corners()
	image.gui_input.connect(_on_image_input)
	image.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _on_image_input(event: InputEvent) -> void:
	if hp > 0 and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		picked.emit(self)
		image.accept_event()


func set_targeted(value: bool) -> void:
	_selection_corners.visible = value and hp > 0


func _prepare_selection_corners() -> void:
	_selection_corners = Node2D.new()
	_selection_corners.name = "SelectionCorners"
	_selection_corners.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_selection_corners.z_index = 1
	_selection_corners.hide()
	# 움직이는 스프라이트에 붙이고 대기 프레임의 그림 범위를 기준으로 둘러싼다.
	if actor:
		actor.add_child(_selection_corners)
	else:
		image.add_child(_selection_corners)

	var corner_texture := AtlasTexture.new()
	corner_texture.atlas = CORNER_ART
	corner_texture.region = CORNER_REGION
	corner_texture.filter_clip = true
	for index in 4:
		var corner := Sprite2D.new()
		corner.texture = corner_texture
		corner.centered = false
		corner.flip_h = index % 2 == 1
		corner.flip_v = index >= 2
		_selection_corners.add_child(corner)
	_layout_selection_corners()
	if not actor:
		image.resized.connect(_layout_selection_corners)


func _layout_selection_corners() -> void:
	var bounds := Rect2(Vector2.ZERO, image.size)
	var visual_scale := Vector2.ONE
	if actor:
		var idle_texture := actor.sprite_frames.get_frame_texture(&"idle", 0)
		var pixels := idle_texture.get_image()
		var visible_bounds := pixels.get_used_rect() if pixels else Rect2i(Vector2i.ZERO, Vector2i(idle_texture.get_size()))
		bounds = Rect2(Vector2(visible_bounds.position) + actor.offset, Vector2(visible_bounds.size))
		visual_scale = actor.scale.abs()
	elif image.texture:
		var dimensions := image.texture.get_size()
		var fitted_size := dimensions * minf(image.size.x / dimensions.x, image.size.y / dimensions.y)
		bounds = Rect2((image.size - fitted_size) * 0.5, fitted_size)
	bounds = bounds.grow(9.0 / visual_scale.x)
	var extent := CORNER_SIZE / visual_scale
	for index in 4:
		var corner := _selection_corners.get_child(index) as Sprite2D
		corner.position = Vector2(
			bounds.end.x - extent.x if corner.flip_h else bounds.position.x,
			bounds.end.y - extent.y if corner.flip_v else bounds.position.y
		)
		corner.scale = extent / CORNER_REGION.size


func take_damage(amount: int) -> void:
	hp = maxi(1 if indestructible else 0, hp - amount)
	health_bar.value = hp
	if hp == 0:
		set_targeted(false)
	if _hit_tween:
		_hit_tween.kill()
	image.modulate = Color("#ff9292")
	_hit_tween = create_tween()
	var resting_color := Color.WHITE if hp > 0 else Color(0.49, 0.5, 0.57, 0.27)
	_hit_tween.tween_property(image, "modulate", resting_color, 0.24)


func heal(amount: int) -> void:
	hp = mini(max_hp, hp + amount)
	health_bar.value = hp
