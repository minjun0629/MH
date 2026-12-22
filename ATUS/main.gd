extends Node2D

signal damage_numbers_finished

const UI := preload("res://Journey/UI.gd")
const Title := preload("res://Journey/Title.gd")
const RunData := preload("res://Journey/RunData.gd")
const Sound := preload("res://Journey/Sound.gd")
const Tactics := preload("res://Journey/Tactics.gd")
const Journal := preload("res://Journey/Journal.gd")
const HUD := preload("res://Journey/Hud.gd")
const Route := preload("res://Journey/Route.gd")
const ViewFX := preload("res://Journey/Atmosphere.gd")
var _run := RunData.new()
var _music := Sound.new()
var _title := Title.new()
var _journal := Journal.new()
var _hud := HUD.new()
var _route := Route.new()
var _weather := ViewFX.new()
var _checkpoint: Dictionary
var _history: Array[String] = []
var _bag_open := false
var _queued_action: StringName
var _guard_ready_turn := 1
var _guard_reflect := 0
var _reward_source := ""
var _reward_scar := false
var _reward_starter := false
var _reward_reroll: Button
var _reward_subhead: Label
var _end_handled := false
var _last_loot := ""
var _room_hint: Panel

const CharacterData = preload("res://CharacterData.gd")
const EnemySlot = preload("res://EnemySlot.gd")
const EnemyScene = preload("res://EnemySlot.tscn")
const RelicSlot = preload("res://RelicSlot.gd")
const PlainsMap = preload("res://PlainsMap.gd")
const EVENT_SCENES := {
	PlainsMap.Kind.RECHARGE: preload("res://ATUS_Final_Assets/atus_event_rooms/world_rift/event.tscn"),
	PlainsMap.Kind.REST: preload("res://ATUS_Final_Assets/atus_event_rooms/world_tree_seed/event.tscn"),
	PlainsMap.Kind.DESTINY: preload("res://ATUS_Final_Assets/atus_event_rooms/fate_memory_table/event.tscn"),
	PlainsMap.Kind.IMPRINT: preload("res://ATUS_Final_Assets/atus_event_rooms/imprint_press/event.tscn"),
}
const UI_FONT := preload("res://art/neodgm.ttf")
const REVICE := &"spirit_revice"
const REVERSE_LOCK := &"reverse_lock"
const REVERSE_KEY := &"reverse_key"
const EVENT_PROP_SCALE := 1.5
# 160px 프레임의 바닥은 y=156이고, 씬의 중앙 정렬과 -32px 오프셋이 적용된다.
const EVENT_PROP_FOOT := 44.0
const BOSS_REINFORCEMENTS := [&"bear_shield", &"bear_thrower"]
const ENEMY_ROW_AREA := Rect2(666, 216, 348, 217)
const BOSS_FORMATION_AREA := Rect2(548, 217, 544, 215)
const SLASH_HIT := preload("res://ATUS_Final_Assets/godot/sprite_frames/fx_slash_hit.tres")
const THROW_HIT := preload("res://ATUS_Final_Assets/godot/sprite_frames/fx_throw_hit.tres")
const STONE := preload("res://ATUS_Final_Assets/assets/projectiles/stone.png")
const CombatHpBar = preload("res://ATUS_CombatUI/scripts/hp_bar.gd")
const PLAYER_HP_SCENE := preload("res://ATUS_CombatUI/scenes/player_hp_bar.tscn")
const ENEMY_HP_SCENE := preload("res://ATUS_CombatUI/scenes/enemy_hp_bar.tscn")
const HEAVY_BUTTON_SCENE := preload("res://ATUS_CombatUI/scenes/strong_attack_button.tscn")
const ULTIMATE_BUTTON_SCENE := preload("res://ATUS_CombatUI/scenes/ultimate_button.tscn")
const GOLD := Color("#edc082")
const FIELD_FLOWERS := [
	preload("res://ATUS_Final_Assets/godot/scenes/flora/flower_pink.tscn"),
	preload("res://ATUS_Final_Assets/godot/scenes/flora/flower_purple.tscn"),
	preload("res://ATUS_Final_Assets/godot/scenes/flora/flower_white.tscn"),
	preload("res://ATUS_Final_Assets/godot/scenes/flora/flower_yellow.tscn"),
]
const FIELD_TREES := [
	preload("res://ATUS_Final_Assets/godot/scenes/flora/tree_pine.tscn"),
	preload("res://ATUS_Final_Assets/godot/scenes/flora/tree_round.tscn"),
	preload("res://ATUS_Final_Assets/godot/scenes/flora/tree_sapling.tscn"),
]
const RelicCatalog := preload("res://RelicCatalog.gd")
const BattleStatuses := preload("res://BattleStatuses.gd")
const EnemyCatalog := preload("res://EnemyCatalog.gd")
const DestinyFragments := preload("res://DestinyFragments.gd")
const DestinyFragmentStar := preload("res://DestinyFragmentStar.gd")
const EXPERIENCE_ART := preload("res://art/ui/player_experience_bar.png")
const EXPERIENCE_FRAME_REGION := Rect2(28, 325, 1992, 75)
const EXPERIENCE_FILL_REGION := Rect2(79, 345, 1890, 34)
const BELT := &"rubber_belt"
const POWER := &"power_source"
const GENERATOR := &"old_generator"
const CLAW := &"mechanical_claw"
const GOLEM := &"factory_golem"

enum Phase { RELICS, ATTACK, RESOLVE, CHOICE, END, MAP, MENU }
enum HitKind { BASE, CRITICAL, FIXED, EXTRA, EXECUTE, FIRE, WATER, LIGHTNING, ICE, FUSION }
const BUFF_AURAS := {
	RelicCatalog.SYNERGY_NAME: &"science_aura",
	RelicCatalog.REVERSE_SYNERGY_NAME: &"reverse_aura",
	RelicCatalog.FACTORY_SYNERGY_NAME: &"factory_aura",
	RelicCatalog.JEWELRY_SYNERGY_NAME: &"jewelry_aura",
	RelicCatalog.CRUSADE_SYNERGY_NAME: &"crusade_aura",
	RelicCatalog.VICTORY_SYNERGY_NAME: &"victory_aura",
}
const HIT_COLORS := ["#fff4d4", "#ffc354", "#a9e5ff", "#cdb1ff", "#ff8c81"]
const ELEMENT_HITS := {&"fire": HitKind.FIRE, &"water": HitKind.WATER, &"lightning": HitKind.LIGHTNING, &"ice": HitKind.ICE}
const DAMAGE_DISPLAY_TIME := 0.79
const DAMAGE_FADE_TIME := 0.27

var _player := CharacterData.new()
var _enemies: Array[EnemySlot] = []
var _relics: Array[RelicSlot] = []
var _training := false
const RelicVfx := preload("res://RelicVfx.gd")
const PIANO_VFX := [&"fire_note", &"water_note", &"lightning_note", &"ice_note"]
var _relic_vfx: RelicVfx
const TRAINING_ATTACK_ELEMENTS := [&"", &"physical", &"fire", &"water", &"lightning", &"ice", &"fixed"]
var _training_attack_index := 0
var _training_damage_label: Label
var _training_damage_total := 0
var _training_damage_turn := 0
var _training_damage_previous := 0
var _training_damage_visible: Array[bool] = [true, true, true]
var _arranging := false
var _moving_slot: RelicSlot
var _map_bag_blocker: ColorRect
var _bag_blocker: ColorRect
var _bag_close: Button
var _arrange_hint: Label
var _training_controls: HBoxContainer
var _selected_enemy: EnemySlot
var _reserved: Dictionary[RelicSlot, int] = {}
var _phase: Phase = Phase.CHOICE
var _map: PlainsMap
var _chapter := 1
var _turn := 1
var _heavy_ready_turn := 1
var _ultimate_used := false
var _active_relics: Dictionary[StringName, int] = {}
var _turn_kills := 0
var _tea_speed := 0
var _next_tea_speed := 0
var _owned_relics: Array[StringName] = []
var _synergy_crit_count := 0
var _synergy_fixed_count := 0
var _guard_points := 0
var _water_guard_points := 0
var _clock_pending := false
var _coffin_damage := 0
var _in_reverse_world := false
var _scar_return_pending := false
var _fragments: Dictionary[StringName, int] = {}
var _star_fragment_ids: Array[StringName] = []
var _fragment_overlay: ColorRect
var _fragment_star: DestinyFragmentStar
var _victory_claimed := false
var _normal_battles_started := 0
var _boss_roared := false
var _pending_level_rewards := 0
var _drawer_tween: Tween
var _drawer_target: Vector2
enum EventBagAction { NONE, RIFT_RECHARGE, IMPRINT }
var _event_bag_action := EventBagAction.NONE
var _event_bag_slot: RelicSlot
var _event_bag_cancel: Button
var _inventory_prepare: Vector2
var _inventory_closed: Vector2

@onready var _player_actor: AnimatedSprite2D = $BattleUI/TopUI/PlayerActor
@onready var _battle_ui: Control = $BattleUI
@onready var _top: Control = $BattleUI/TopUI
@onready var _player_status: Control = $BattleUI/TopUI/PlayerStatus
var _hp_bar: CombatHpBar
@onready var _hp_label: Label = $BattleUI/TopUI/PlayerStatus/PlayerHPLabel
@onready var _enemy_label: Label = $BattleUI/TopUI/SelectedEnemyHpLabel
var _target_hp: CombatHpBar
@onready var _attack_menu: HBoxContainer = $BattleUI/TopUI/AttackMenu
var _heavy_button: TextureButton
@onready var _cooldown: Label = $BattleUI/TopUI/AttackMenu/HeavyAttackButton/HeavyCooldownLabel
var _ultimate_button: TextureButton
@onready var _bottom: Control = $BattleUI/BottomUI
@onready var _panel: Panel = $BattleUI/BottomUI/InventoryPanel
@onready var _handle: Button = $BattleUI/BottomUI/InventoryHandle
@onready var _confirm: Button = $BattleUI/BottomUI/InventoryPanel/ConfirmRelicButton
@onready var _relic_grid: GridContainer = $BattleUI/BottomUI/InventoryPanel/ScrollContainer/RelicGrid

var _backdrop: TextureRect
var _moving_plains: Control
var _event_prop: AnimatedSprite2D
var _event_hit: Button
var _event_exit: Button
var _event_hit_rect: Rect2
var _event_hover_tween: Tween
var _event_committed := false
var _revice_imprinted := false
var _golem_imprinted := false
var _medal_imprinted := false
var _imprinted_jewelry: Array[StringName] = []
var _calamity_spent := false
var _player_statuses := BattleStatuses.new()
var _target_status_row: HBoxContainer
var _experience_hud: Control
var _experience_bar: TextureProgressBar
var _experience_label: Label
var _factory_range_slots: Array[RelicSlot] = []
var _enemy_row: HBoxContainer
var _damage_layer: Control
var _damage_rows: Dictionary[int, Array] = {}
var _initiative_label: Label
var _relic_popup: Panel
var _relic_popup_labels: Array[Label] = []
var _player_hit_tween: Tween
var _modal: ColorRect
var _modal_frame: Panel
var _modal_content: VBoxContainer
var _buff_grid: Control
var _stats_panel: Panel
var _stat_values: Array[Label] = []
var _stat_previews: Dictionary[int, Label] = {}
var _buff_tooltip: Panel
var _buff_tooltip_text: Label
var _buff_state: Array[Dictionary] = []
var _reward_overlay: ColorRect
var _reward_hover_tweens: Dictionary[TextureRect, Tween] = {}
var _reward_title: Label
var _reward_detail: Panel
var _reward_labels: Array[Label] = []
var _reward_confirm: Button
var _reward_cancel: Button
var _reward_next: Callable
var _selected_reward: StringName = &""
var _reward_cards: HBoxContainer
var _reward_tween: Tween
var _reward_ids: Array[StringName] = []
enum RewardKind { RELIC, FRAGMENT_CHOICE }
var _reward_kind := RewardKind.RELIC

const LEAF_SPEED := 5
const STAT_ELEMENTAL_RESISTANCE := 3
const STAT_PHYSICAL_ATTACK := 4
const STAT_FIXED_DAMAGE := 9
const STAT_ADDITIONAL_SPEED := 11
const PREVIEW_STAT_ROWS := [STAT_ELEMENTAL_RESISTANCE, STAT_PHYSICAL_ATTACK, STAT_FIXED_DAMAGE, STAT_ADDITIONAL_SPEED]
const RELIC_DETAIL_PADDING := 26.0
const RELIC_DETAIL_GAP := 7.0
const BUFF_SIZE := 36
const BUFF_GAP := 5


func _ready() -> void:
	Engine.time_scale = 1.0
	_run.read_profile()
	_checkpoint = _run.load_checkpoint()
	add_child(_music)
	_music.music = _run.music
	_music.effects = _run.effects
	_prepare_ui()
	var slot_scene := preload("res://RelicSlot.tscn")
	for index in range(_relic_grid.get_child_count(), 32):
		_relic_grid.add_child(slot_scene.instantiate())
	for node in _relic_grid.get_children():
		if node is RelicSlot:
			_relics.append(node)
			node.gui_input.connect(_on_relic_input.bind(node))
			node.mouse_entered.connect(_show_relic.bind(node))
			node.mouse_exited.connect(_hide_relic_popup)
	for slot in _relics:
		slot.configure("", "", "", null, 0)
	_confirm.pressed.connect(_confirm_relics)
	_heavy_button.pressed.connect(_act.bind(&"heavy"))
	_ultimate_button.pressed.connect(_act.bind(&"ultimate"))
	_map = PlainsMap.new()
	_map.name = "PlainsMap"
	add_child(_map)
	_place(_map, 0, 0, 1152, 648)
	_map.room_picked.connect(_enter_map_room)
	_map.generate()
	_map_bag_blocker = ColorRect.new()
	_map_bag_blocker.color = Color(0.025, 0.035, 0.025, 0.56)
	_map_bag_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_map_bag_blocker.mouse_force_pass_scroll_events = false
	_map_bag_blocker.z_index = 2
	_map.add_child(_map_bag_blocker)
	_map_bag_blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_bag_blocker.hide()
	_route.build(self)
	_map.add_child(_route)
	_hud.build(self)
	_battle_ui.add_child(_hud)
	# Godot dispatches pointer input in tree order, regardless of z_index.
	_map.move_child(_map_bag_blocker,-1)
	_bag_blocker = UI.rect(_battle_ui,Rect2(0,0,1152,648),Color("#060a1ab0"))
	_bag_blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_bag_blocker.mouse_force_pass_scroll_events = false
	_bag_blocker.z_index = 2
	_bag_blocker.hide()
	for cover in [_bag_blocker,_map_bag_blocker]:
		cover.gui_input.connect(_bag_backdrop_input)
	_order_panels()
	move_child(_fragment_overlay,-1)
	_backdrop.add_child(_weather)
	_backdrop.move_child(_weather,1)
	_weather.game = self
	add_child(_title)
	_title.build(self,_checkpoint,_run.record)
	add_child(_journal)
	_journal.build(self)
	_show_start_menu()


func _show_start_menu() -> void:
	_phase = Phase.MENU
	_map.hide()
	_battle_ui.hide()
	_backdrop.hide()
	_music.play_song(&"sunset")
	_title.show()


func _choose_difficulty() -> void:
	if _phase == Phase.MENU:
		_music.cue(&"open")
		_journal.difficulty(not _checkpoint.is_empty())


func _continue_run() -> void:
	if _phase != Phase.MENU or _checkpoint.is_empty():
		return
	if not _run.restore(self,_checkpoint):
		_journal.notice("이어하기 실패", "저장한 경로를 불러올 수 없습니다. 새 여정을 선택해 주세요.")
		return
	_leave_title()
	_restore_game_hud()
	_last_loot = "마지막으로 떠난 곳에서 여정을 이어갑니다."
	_show_map()


func _leave_title() -> void:
	_journal.close()
	_title.hide()
	_battle_ui.show()
	_backdrop.show()
	_target_hp.hide()
	_player_status.hide()
	_attack_menu.hide()
	_player_actor.hide()
	_bottom.hide()
	_music.cue(&"step")


func _start_adventure(difficulty := 1) -> void:
	if _phase != Phase.MENU:
		return
	_leave_title()
	_run.difficulty = difficulty
	_run.map_seed = randi_range(1, 2147483646)
	_map.generate(_run.map_seed, _chapter)
	_player.max_hp = [40,30,26][difficulty]
	_player.hp = _player.max_hp
	_player.physical_attack = [11,9,9][difficulty]
	_run.rerolls = [3,2,1][difficulty]
	_show_relic_reward("첫 번째 유물", 3, _choose_starter_fragment, false, true)


func _open_settings() -> void:
	if _phase in [Phase.RESOLVE, Phase.CHOICE, Phase.END] or _arranging or _modal.visible or _fragment_overlay.visible or _map._travel_tween:
		return
	_music.cue(&"open")
	_journal.settings()


func _change_speed() -> void:
	_run.speed = _run.speed % 3 + 1
	_run.save_profile()
	_apply_speed()
	_hud.refresh()


func _apply_speed() -> void:
	Engine.time_scale = float(_run.speed) if _phase in [Phase.RELICS, Phase.ATTACK, Phase.RESOLVE] else 1.0


func _starter_relics() -> Array[StringName]:
	# These can all have an immediate effect without an imprint or a second relic.
	return [&"sword", &"dagger", &"wind", &"bomb", &"leaf", &"shaft", &"gilded_piano",
		&"flame_brand", &"silver_rapier", &"grace", &"aksdon_ingot", &"catharsis_chain"]


func _restore_game_hud() -> void:
	_modal.hide()
	_player_actor.show()
	_player_status.show()
	_attack_menu.show()
	_bottom.show()


func _start_training() -> void:
	_leave_title()
	_restore_game_hud()
	_music.play_song(&"trail")
	_moving_plains.show()
	_training = true
	_grant_relic(_starter_relics().pick_random())
	_training_controls.show()
	_experience_hud.show()
	_spawn_enemy(&"training_dummy")
	var dummy := _enemies[0]
	dummy.indestructible = true
	dummy.image.texture = preload("res://art/ui/training_dummy.png")
	_training_damage_label = Label.new()
	_training_damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_training_damage_label.add_theme_font_size_override("font_size",14)
	_training_damage_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_training_damage_label.add_theme_color_override("font_shadow_color", Color.BLACK)
	_training_damage_label.add_theme_constant_override("shadow_offset_y", 2)
	dummy.add_child(_training_damage_label)
	_refresh_training_damage()
	_pick_enemy(dummy)
	_begin_turn()


func _open_training_dummy_settings() -> void:
	if not _training or _phase not in [Phase.RELICS, Phase.ATTACK] or _enemies.is_empty():
		return
	if _arranging:
		_toggle_relic_arrangement()
	var dummy := _enemies[0]
	_show_modal("허수아비 설정", "능력치와 공격 방식, 피해 기록 표시를 설정해.\n피해 기록에는 허수아비의 남은 체력을 넘긴 피해량도 포함돼.")
	var form := _training_scroll_content()
	var stats := GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("h_separation", 16)
	form.add_child(stats)
	var max_health := _add_training_number(stats, "최대 체력", dummy.max_hp, 1, 999999, 1, func(value: float) -> void:
		dummy.max_hp = int(value)
		dummy.hp = mini(dummy.hp, dummy.max_hp)
		dummy.health_bar.max_value = dummy.max_hp
		dummy.health_bar.value = dummy.hp
	)
	var health := _add_training_number(stats, "현재 체력", dummy.hp, 1, dummy.max_hp, 1, func(value: float) -> void:
		dummy.hp = mini(int(value), dummy.max_hp)
		dummy.health_bar.value = dummy.hp
	)
	max_health.value_changed.connect(func(value: float) -> void:
		health.max_value = value
		health.set_value_no_signal(dummy.hp)
	)
	_add_training_number(stats, "공격력", dummy.physical_attack, 0, 9999, 1, func(value: float) -> void: dummy.physical_attack = int(value))
	_add_training_number(stats, "고정 방어력", dummy.defense, 0, 9999, 1, func(value: float) -> void: dummy.defense = int(value))
	_add_training_number(stats, "비율 방어력 %", dummy.defense_rate * 100.0, 0, 100, 0.1, func(value: float) -> void: dummy.defense_rate = value / 100.0)
	_add_training_number(stats, "원소 내성", dummy.elemental_resistance, 0, 9999, 1, func(value: float) -> void: dummy.elemental_resistance = int(value))
	_add_training_number(stats, "기본 속도", dummy.speed, 1, 9999, 1, func(value: float) -> void: dummy.speed = int(value))
	_add_training_number(stats, "추가 속도", dummy.additional_speed, 0, 9999, 1, func(value: float) -> void: dummy.additional_speed = int(value))
	var attack_label := Label.new()
	attack_label.text = "공격 방식"
	stats.add_child(attack_label)
	var attack := OptionButton.new()
	for title in ["공격 안 함", "물리", "불", "물", "번개", "얼음", "고정 피해"]:
		attack.add_item(title)
	attack.select(_training_attack_index)
	attack.item_selected.connect(func(index: int) -> void:
		_training_attack_index = index
		_refresh_ui()
	)
	stats.add_child(attack)
	var record_labels := ["총 피해", "이번 턴 피해", "전 턴 피해"]
	for index in record_labels.size():
		var toggle := CheckButton.new()
		toggle.text = "%s 표시" % record_labels[index]
		toggle.set_pressed_no_signal(_training_damage_visible[index])
		toggle.toggled.connect(_set_training_damage_visible.bind(index))
		form.add_child(toggle)
	var actions := HBoxContainer.new()
	form.add_child(actions)
	var heal := Button.new()
	heal.text = "허수아비 완전 회복"
	heal.pressed.connect(func() -> void:
		dummy.heal(dummy.max_hp)
		health.set_value_no_signal(dummy.hp)
		_refresh_ui()
	)
	actions.add_child(heal)
	var reset := Button.new()
	reset.text = "피해 기록 초기화"
	reset.pressed.connect(func() -> void:
		_training_damage_total = 0
		_training_damage_turn = 0
		_training_damage_previous = 0
		_refresh_training_damage()
	)
	actions.add_child(reset)
	_add_modal_button("닫기", _modal.hide)


func _add_training_number(parent: GridContainer, title: String, value: float, minimum: float, maximum: float, step: float, apply: Callable) -> SpinBox:
	var label := Label.new()
	label.text = title
	parent.add_child(label)
	var field := SpinBox.new()
	field.min_value = minimum
	field.max_value = maximum
	field.step = step
	field.value = value
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.value_changed.connect(func(new_value: float) -> void:
		apply.call(new_value)
		_refresh_ui()
	)
	parent.add_child(field)
	return field


func _set_training_damage_visible(enabled: bool, index: int) -> void:
	_training_damage_visible[index] = enabled
	_refresh_training_damage()


func _refresh_training_damage() -> void:
	if not is_instance_valid(_training_damage_label):
		return
	var rows := PackedStringArray()
	var names := ["총 피해", "이번 턴 피해", "전 턴 피해"]
	var amounts := [_training_damage_total, _training_damage_turn, _training_damage_previous]
	for index in names.size():
		if _training_damage_visible[index]:
			rows.append("%s  %d" % [names[index], amounts[index]])
	_training_damage_label.text = "\n".join(rows)
	_training_damage_label.visible = not rows.is_empty()


func _training_scroll_content() -> VBoxContainer:
	var list := ScrollContainer.new()
	list.custom_minimum_size.y = 256
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_content.add_child(list)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	list.add_child(content)
	return content


func _open_training_relics() -> void:
	if not _training or _phase not in [Phase.RELICS, Phase.ATTACK]:
		return
	if _arranging:
		_toggle_relic_arrangement()
	_show_modal("훈련용 유물", "가져올 유물을 선택해. 이미 가진 유물은 충전을 채울 수 있어.")
	var content := _training_scroll_content()
	var groups := {}
	for id in RelicCatalog.ITEMS:
		if not _can_offer_relic(id):
			continue
		var group := RelicCatalog.synergy_group(id)
		if not groups.has(group):
			var heading := Label.new()
			heading.text = group
			heading.add_theme_color_override("font_color", GOLD)
			content.add_child(heading)
			var section := GridContainer.new()
			section.columns = 2
			section.add_theme_constant_override("h_separation", 8)
			content.add_child(section)
			groups[group] = section
		var grid: GridContainer = groups[group]
		var button := Button.new()
		button.text = RelicCatalog.ITEMS[id].name
		button.tooltip_text = button.text
		button.clip_text = true
		button.icon = RelicCatalog.ITEMS[id].icon
		button.expand_icon = true
		button.custom_minimum_size.y = 38
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_take_training_relic.bind(id))
		grid.add_child(button)
	_add_modal_button("닫기", _modal.hide)


func _take_training_relic(id: StringName) -> void:
	if not _training or not _modal.visible or _phase not in [Phase.RELICS, Phase.ATTACK] or not _can_offer_relic(id):
		return
	if not _grant_relic(id):
		for slot in _relics:
			if StringName(slot.relic_id) == id:
				slot.charges = _relic_charge_limit(id)
				break
	_modal.hide()
	_refresh_ui()


func _open_training_statuses() -> void:
	if not _training or _phase not in [Phase.RELICS, Phase.ATTACK]:
		return
	if _arranging:
		_toggle_relic_arrangement()
	_show_modal("방해효과", "누르면 적용하고, 다시 누르면 해제할 수 있어.")
	var grid := GridContainer.new()
	grid.columns = 2
	for receiver in ["플레이어", "허수아비"]:
		_add_label(grid, receiver, Rect2(), 16, GOLD)
	for id in BattleStatuses.EFFECTS:
		for statuses in [_player_statuses, _enemies[0].statuses]:
			var button := Button.new()
			button.custom_minimum_size = Vector2(232, 26)
			button.toggle_mode = true
			button.button_pressed = statuses.active.has(id)
			button.text = BattleStatuses.EFFECTS[id][0]
			button.tooltip_text = BattleStatuses.EFFECTS[id][3]
			button.toggled.connect(_set_training_status.bind(statuses, id))
			grid.add_child(button)
	_modal_content.add_child(grid)
	_add_modal_button("닫기", _modal.hide)


func _set_training_status(enabled: bool, statuses: BattleStatuses, id: StringName) -> void:
	if enabled:
		statuses.apply(id, _turn)
	else:
		statuses.remove(id)
	_refresh_ui()


func _open_training_imprints() -> void:
	if not _training or _phase not in [Phase.RELICS, Phase.ATTACK] or _modal.visible:
		return
	if _arranging:
		_toggle_relic_arrangement()
	var eligible := _relics.filter(func(slot: RelicSlot) -> bool:
		return _can_select_event_relic(slot, EventBagAction.IMPRINT)
	)
	_show_modal("전투 훈련소 · 각인", "각인할 유물을 선택하세요." if not eligible.is_empty() else "각인할 수 있는 유물이 없습니다.")
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_modal_content.add_child(grid)
	for slot in eligible:
		var button := Button.new()
		button.text = slot.title
		button.custom_minimum_size = Vector2(237, 38)
		button.pressed.connect(_confirm_training_imprint.bind(slot))
		grid.add_child(button)
	_add_modal_button("닫기", _modal.hide)


func _confirm_training_imprint(slot: RelicSlot) -> void:
	if not _training or not _modal.visible or not _can_select_event_relic(slot, EventBagAction.IMPRINT):
		return
	_apply_slot_imprint(slot)
	_modal.hide()
	_refresh_ui()


func _order_panels() -> void:
	for layer in [_bottom, _relic_popup, _modal, _reward_overlay]:
		_battle_ui.move_child(layer,-1)


func _bag_backdrop_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if _event_bag_action == EventBagAction.NONE:
			_close_bag()


func _toggle_relic_arrangement() -> void:
	if _phase not in [Phase.MAP, Phase.RELICS, Phase.ATTACK]:
		return
	if _modal.visible or _reward_overlay.visible or _fragment_overlay.visible or _event_bag_action != EventBagAction.NONE or _map._travel_tween or _journal.visible:
		return
	_hide_relic_popup()
	_bag_open = false
	_arranging = not _arranging
	if is_instance_valid(_moving_slot):
		_moving_slot.set_reserved(int(_reserved.get(_moving_slot, 0)))
		_moving_slot = null
	if _phase == Phase.MAP:
		var parent: Control = _map if _arranging else _battle_ui
		_bottom.reparent(parent, false)
		_relic_popup.reparent(parent, false)
		_map_bag_blocker.visible = _arranging
		if not _arranging:
			_order_panels()
			_run.checkpoint(self)
			_route.refresh()
	_arrange_hint.visible = _arranging
	_refresh_ui()
	_update_inventory_drawer(Vector2.ZERO)


func _select_relic_position(event: InputEvent, slot: RelicSlot) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if _moving_slot == null:
		if not slot.relic_id.is_empty():
			_moving_slot = slot
			slot.set_event_selection(true, true)
		return
	var source := _moving_slot
	_moving_slot = null
	if source != slot:
		var from := _relics.find(source)
		var destination := _relics.find(slot)
		_relic_grid.move_child(source, destination)
		_relic_grid.move_child(slot, from)
		_relics[from] = slot
		_relics[destination] = source
		_show_relic(source)
	source.set_reserved(int(_reserved.get(source, 0)))
	_refresh_ui()


func _process(_delta: float) -> void:
	var mouse := _bottom.get_global_mouse_position()
	_update_inventory_drawer(mouse)
	if _relic_popup.visible:
		_position_relic_popup(mouse)


func _update_inventory_drawer(_mouse: Vector2) -> void:
	# Never move the bag away from the cursor while selecting a slot.
	var target := _inventory_closed
	if _arranging or _event_bag_action != EventBagAction.NONE or _bag_open:
		target = _inventory_prepare
	_bag_blocker.visible = target == _inventory_prepare and _phase != Phase.MAP
	_bag_close.visible = _event_bag_action == EventBagAction.NONE
	if target == _drawer_target:
		return
	_drawer_target = target
	if target == _inventory_closed:
		_hide_relic_popup()
	if _drawer_tween:
		_drawer_tween.kill()
	_drawer_tween = create_tween()
	_drawer_tween.tween_method(_set_inventory_position, _bottom.position, target, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _toggle_bag() -> void:
	if _arranging or _phase not in [Phase.RELICS,Phase.ATTACK] or _modal.visible or _fragment_overlay.visible:
		return
	_bag_open = not _bag_open
	_music.cue(&"open",1.0 if _bag_open else 0.85)
	_update_inventory_drawer(Vector2.ZERO)
	_refresh_ui()


func _close_bag() -> void:
	if _arranging:
		_toggle_relic_arrangement()
	elif _event_bag_action != EventBagAction.NONE:
		_cancel_event_bag()
	elif _bag_open:
		_toggle_bag()


func _set_inventory_position(drawer_position: Vector2) -> void:
	_bottom.position = drawer_position


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var key: int = event.physical_keycode if event.physical_keycode else event.keycode
	if key == KEY_F11:
		var mode := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if _journal.visible:
		_journal.handle(key)
		return
	if _phase == Phase.MENU:
		_title.handle(key)
		return
	if _fragment_overlay.visible:
		if key in [KEY_ESCAPE, KEY_V]:
			_fragment_overlay.hide()
		return
	if _reward_overlay.visible:
		if key in [KEY_1, KEY_2, KEY_3] and key-KEY_1 < _reward_ids.size():
			_toggle_reward(_reward_ids[key - KEY_1])
		elif key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_confirm_reward()
		elif key == KEY_TAB and _reward_reroll.visible:
			_reroll_reward()
		return
	if _modal.visible:
		if key == KEY_ESCAPE and _training:
			_modal.hide()
		return
	if key == KEY_ESCAPE:
		if _arranging or _bag_open or _event_bag_action != EventBagAction.NONE:
			_close_bag()
		elif _phase == Phase.CHOICE and is_instance_valid(_event_exit) and not _event_exit.disabled:
			_event_exit.pressed.emit()
		elif _stats_panel.visible:
			_stats_panel.hide()
			_refresh_ui()
		else:
			_open_settings()
		return
	if _event_bag_action != EventBagAction.NONE:
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			_confirm_event_bag()
		return
	if _phase == Phase.CHOICE and is_instance_valid(_event_prop):
		if key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:
			if not _event_hit.disabled:
				_click_event(_map.current_room.kind)
			elif not _event_exit.disabled:
				_event_exit.pressed.emit()
		return
	if key == KEY_I:
		_toggle_relic_arrangement()
		return
	if _arranging:
		return
	if _bag_open:
		if key == KEY_B:
			_close_bag()
		elif key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
			_confirm_relics()
		return
	match key:
		KEY_V: _toggle_fragment_collection()
		KEY_C: _toggle_stats_panel()
		KEY_B: _toggle_bag()
		KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: _confirm_relics()
		KEY_Q: _act(&"basic")
		KEY_E: _act(&"heavy")
		KEY_R: _act(&"ultimate")
		KEY_F: _act(&"guard")
		KEY_TAB: _cycle_target()
		KEY_1,KEY_2,KEY_3:
			if _phase == Phase.MAP:
				_map.travel(key-KEY_1)
			elif _phase in [Phase.RELICS,Phase.ATTACK] and key-KEY_1 < _enemies.size():
				_pick_enemy(_enemies[key-KEY_1])


func _cycle_target() -> void:
	if _phase not in [Phase.RELICS, Phase.ATTACK]:
		return
	var alive := _living_enemies()
	if not alive.is_empty():
		_pick_enemy(alive[(alive.find(_selected_enemy)+1)%alive.size()])


func _action_ready(action: StringName) -> bool:
	if _phase not in [Phase.RELICS, Phase.ATTACK] or _arranging or _modal.visible or _journal.visible or _fragment_overlay.visible:
		return false
	match action:
		&"heavy": return _turn >= _heavy_ready_turn
		&"ultimate": return not _ultimate_used
		&"guard": return _turn >= _guard_ready_turn
		_: return action == &"basic"


func _act(action: StringName) -> void:
	if not _action_ready(action):
		return
	if _phase == Phase.RELICS:
		_queued_action = action
		_confirm_relics()
	else:
		_bag_open = false
		_update_inventory_drawer(Vector2.ZERO)
		_request_attack(action)


func _show_map() -> void:
	_moving_plains.hide()
	_experience_hud.hide()
	_phase = Phase.MAP
	_apply_speed()
	_clear_event_room()
	_music.play_song(&"sunset")
	_refresh_character_hud()
	_modal.hide()
	_reward_overlay.hide()
	_hide_relic_popup()
	_battle_ui.hide()
	_bag_open = false
	_update_inventory_drawer(Vector2.ZERO)
	_map.show()
	_map._follow_marker(_map.current_room.point)
	_run.checkpoint(self)
	_route.refresh()
	_last_loot = ""


func _enter_map_room(room_id: int) -> void:
	if _phase != Phase.MAP or _arranging or _journal.visible or _fragment_overlay.visible:
		return
	var revisit := _map.visited.has(room_id)
	if not _map.enter_room(room_id):
		return
	_music.cue(&"step")
	if revisit:
		_last_loot = "지나온 길입니다. 다음 방을 선택하세요."
		_show_map()
		return
	_map.hide()
	_battle_ui.show()
	var kind := _map.current_room.kind
	if kind == PlainsMap.Kind.MARKET:
		_phase = Phase.CHOICE
		_battle_ui.hide()
		_map.show()
		_journal.market()
	elif EVENT_SCENES.has(kind):
		_show_map_event(kind)
	else:
		_start_encounter()


func _start_encounter() -> void:
	_moving_plains.show()
	_victory_claimed = false
	_queued_action = &""
	_bag_open = false
	_guard_ready_turn = 1
	_guard_reflect = 0
	_active_relics.clear()
	_reserved.clear()
	_player_actor.show()
	_player_status.show()
	_enemy_label.show()
	_backdrop.show()
	_backdrop.modulate = Color("#cfa9fe") if _in_reverse_world else Color.WHITE
	_weather.act = _chapter
	_music.play_song(&"mirror" if _map.current_room.kind == PlainsMap.Kind.BOSS else &"trail")
	_water_guard_points = 0
	_boss_roared = false
	_enemy_row.scale = Vector2.ONE
	_experience_hud.show()
	_enemy_row.show()
	for child in _enemy_row.get_children():
		_enemy_row.remove_child(child)
		child.queue_free()
	_enemies.clear()
	_place(_enemy_row, ENEMY_ROW_AREA.position.x, ENEMY_ROW_AREA.position.y, ENEMY_ROW_AREA.size.x, ENEMY_ROW_AREA.size.y)
	_selected_enemy = null
	_player_statuses.clear()
	_turn = 1
	_next_tea_speed = 0
	_heavy_ready_turn = 1

	_ultimate_used = false
	if _map.current_room.kind == PlainsMap.Kind.BATTLE:
		_normal_battles_started += 1
	for id in _map.formation(_map.current_room):
		_spawn_enemy(id)
	_fit_enemies()
	_history.clear()
	_pick_enemy(_enemies[0])
	_write_log("%s  ·  %d층" % [PlainsMap.ROOM_NAMES[_map.current_room.kind], _map.current_room.floor_number])
	_begin_turn()


func _fit_enemies() -> void:
	var b := ENEMY_ROW_AREA if _enemies.size() <= 2 else BOSS_FORMATION_AREA
	_place(_enemy_row,b.position.x,b.position.y,b.size.x,b.size.y)


func _spawn_enemy(id: StringName, summoned_turn := 0) -> void:
	var stats: Dictionary = EnemyCatalog.ENEMIES[id]
	var enemy := EnemyScene.instantiate() as EnemySlot
	enemy.enemy_name = stats.name
	enemy.enemy_id = id
	enemy.max_hp = stats.max_hp
	enemy.physical_attack = stats.physical_attack
	if not _training:
		enemy.max_hp = roundi(enemy.max_hp * Tactics.MODE_HP[_run.difficulty])
		enemy.physical_attack += int(Tactics.MODE_ATK[_run.difficulty])
		if summoned_turn > 0:
			enemy.max_hp = ceili(enemy.max_hp * 0.65)
			enemy.physical_attack = maxi(4,enemy.physical_attack-1)
	enemy.defense = stats.defense
	enemy.defense_rate = stats.defense_rate
	enemy.elemental_resistance = stats.elemental_resistance
	enemy.speed = stats.speed
	enemy.additional_speed = stats.additional_speed
	enemy.enemy_size = stats.size
	enemy.summoned_turn = summoned_turn
	enemy.rank = stats.rank
	enemy.actor_scene = stats.scene
	enemy.picked.connect(func(target: EnemySlot) -> void:
		if _phase in [Phase.RELICS, Phase.ATTACK]:
			_pick_enemy(target)
	)
	_enemies.append(enemy)
	_enemy_row.add_child(enemy)
	if enemy.actor:
		enemy.actor.self_modulate = stats.get("tint", Color.WHITE)
	enemy.image.tooltip_text = "%s   HP %d   방어 %d   내성 %d" % [enemy.enemy_name, enemy.max_hp,enemy.defense,enemy.elemental_resistance]


func _pick_enemy(enemy: EnemySlot) -> void:
	if enemy.hp <= 0:
		return
	if is_instance_valid(_selected_enemy):
		_selected_enemy.set_targeted(false)
	_selected_enemy = enemy
	enemy.set_targeted(true)
	_refresh_ui()


func _begin_turn() -> void:
	_phase = Phase.RELICS
	_apply_speed()
	_guard_reflect = 0
	_queued_action = &""
	_active_relics.clear()
	_turn_kills = 0
	_tea_speed = _next_tea_speed
	_next_tea_speed = 0
	_guard_points = 0
	_reserved.clear()
	_confirm.text = "유물만 먼저 사용"
	_hide_relic_popup()
	for slot in _relics:
		slot.set_reserved(0)
	if _clock_pending:
		_clock_pending = false
		_recharge_from_clock()
	if _revice_imprinted:
		_recharge_reverse_relics()
	var due := _coffin_damage
	_coffin_damage = 0
	if due > 0:
		_lose_player_hp(due)
		if _player.hp == 0:
			_show_defeat()
			return
	_refresh_ui()


func _show_relic(slot: RelicSlot) -> void:
	if slot.relic_id.is_empty() or _drawer_target == _inventory_closed:
		return
	_show_factory_range(slot)
	_fill_relic_detail(_relic_popup, _relic_popup_labels, StringName(slot.relic_id), slot.charges)
	_position_relic_popup(_bottom.get_global_mouse_position())
	_relic_popup.show()


func _position_relic_popup(mouse: Vector2) -> void:
	# 포인터 위에 띄우고 화면 가장자리에서는 창 안쪽에 붙인다.
	var popup_width := _relic_popup.size.x
	var popup_height := _relic_popup.size.y
	_relic_popup.position = Vector2(
		clampf(mouse.x + 14.0, 8.0, 1144.0 - popup_width),
		clampf(mouse.y - popup_height - 12.0, 8.0, 640.0 - popup_height)
	).round()


func _hide_relic_popup() -> void:
	_relic_popup.hide()
	_clear_factory_range()


func _clear_factory_range() -> void:
	for target in _factory_range_slots:
		target.set_factory_range(Color.TRANSPARENT)
	_factory_range_slots.clear()


func _show_factory_range(slot: RelicSlot) -> void:
	_clear_factory_range()
	var id := StringName(slot.relic_id)
	var highlight := Color("#8edacc") if id == POWER else Color("#ffc27a")
	for target in _factory_targets(slot):
		var target_id := StringName(target.relic_id)
		var eligible := _factory_can_target(target_id) and (
			_relic_charge_limit(target_id) > 0 if id == POWER else (
				_can_activate_relic(target_id, true) and (id != GENERATOR or target.charges > 0)
			)
		)
		var color := highlight
		color.a = 0.95 if eligible else 0.42
		target.set_factory_range(color)
		_factory_range_slots.append(target)


func _factory_targets(slot: RelicSlot) -> Array[RelicSlot]:
	var offsets: Array[Vector2i] = []
	match StringName(slot.relic_id):
		BELT: offsets = [Vector2i.LEFT, Vector2i.RIGHT]
		POWER: offsets = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]
		GENERATOR: offsets = [Vector2i.RIGHT]
	var targets: Array[RelicSlot] = []
	var columns := _relic_grid.columns
	var index := _relics.find(slot)
	@warning_ignore("integer_division")
	var position := Vector2i(index % columns, index / columns)
	for offset in offsets:
		var cell := position + offset
		var target_index := cell.y * columns + cell.x
		if cell.x >= 0 and cell.x < columns and target_index >= 0 and target_index < _relics.size():
			targets.append(_relics[target_index])
	return targets


func _factory_can_target(id: StringName) -> bool:
	return id != &"" and (id in RelicCatalog.FACTORY_RELICS or _has_factory_synergy())


func _on_relic_input(event: InputEvent, slot: RelicSlot) -> void:
	if _arranging:
		_select_relic_position(event, slot)
		return
	if _event_bag_action != EventBagAction.NONE:
		_select_event_bag_slot(event, slot)
		return
	if _phase != Phase.RELICS or not _can_use_relic(slot):
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	var previous := int(_reserved.get(slot, 0))
	var current: int
	if event.button_index == MOUSE_BUTTON_LEFT:
		var item: Dictionary = RelicCatalog.ITEMS[StringName(slot.relic_id)]
		var limit := slot.charges if item.get("repeat", false) else 1
		current = mini(limit, previous + 1)
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		current = maxi(0, previous - 1)
	else:
		return
	if current == previous:
		return
	_music.cue(&"select",1.0 if current else 0.82)
	if current > 0:
		_reserved[slot] = current
	else:
		_reserved.erase(slot)
	slot.set_reserved(current)
	var uses := 0
	for count in _reserved.values():
		uses += count
	_confirm.text = "먼저 사용  ·  %d회" % uses if uses else "유물만 먼저 사용"
	_refresh_ui()


func _can_use_relic(slot: RelicSlot) -> bool:
	var id := StringName(slot.relic_id)
	return (not _player_statuses.blocks_action() or id == &"faith_talisman") and slot.charges > 0 and _can_activate_relic(id, false)


func _can_activate_relic(id: StringName, linked: bool) -> bool:
	if id in [&"", REVICE, GOLEM, REVERSE_KEY, &"medal_of_honor"] or RelicCatalog.is_jewelry(id):
		return false
	if id == &"calamity_sword" and _calamity_spent:
		return false
	if id == CLAW:
		return linked or _has_factory_synergy()
	if id == REVERSE_LOCK:
		return _owned_relics.has(REVERSE_KEY) and not _owned_relics.has(REVICE) and _relics.any(
			func(item: RelicSlot) -> bool: return item.relic_id.is_empty()
		)
	return true


func _grant_relic(id: StringName, position_index := -1) -> bool:
	if _owned_relics.has(id):
		return false
	var item: Dictionary = RelicCatalog.ITEMS[id]
	for slot in _relics:
		if not slot.relic_id.is_empty() or (position_index >= 0 and _relics[position_index] != slot):
			continue
		var tag := "연속 사용" if item.get("repeat", false) else "일반 사용"
		slot.configure(String(id), item.name, tag, item.icon, item.max)
		_owned_relics.append(id)
		if RelicCatalog.synergy_group(id) == RelicCatalog.SYNERGY_NAME:
			if RelicCatalog.CRIT_SYNERGY_RELICS.has(id):
				_synergy_crit_count += 1
			else:
				_synergy_fixed_count += 1
		return true
	return false


func _confirm_relics() -> void:
	if _arranging:
		return
	if _event_bag_action != EventBagAction.NONE:
		_confirm_event_bag()
		return
	if _phase != Phase.RELICS or _journal.visible or _modal.visible or _fragment_overlay.visible:
		return
	if _queued_action == &"" and _reserved.is_empty():
		_toggle_bag()
		return
	var plan := _plan_relic_activations()
	if not plan.uses.is_empty():
		_music.cue(&"loot",1.3)
	for slot in _relics:
		if plan.charges.has(slot):
			slot.charges = plan.charges[slot]
		slot.set_reserved(0)
	_active_relics.assign(plan.uses)
	_play_confirmed_relic_vfx()
	if _active_count(&"faith_talisman") > 0:
		_player_statuses.clear()
	if _active_count(&"calamity_sword") > 0:
		_calamity_spent = true
		for slot in _relics:
			if slot.relic_id == "calamity_sword":
				slot.charges = 0
				break
	var leaves := _active_count(&"leaf")
	_tea_speed += LEAF_SPEED * leaves
	_next_tea_speed += 10 * leaves
	if _active_count(&"reverse_clock_hand") > 0:
		_clock_pending = true
	_reserved.clear()
	_phase = Phase.RESOLVE
	_hide_relic_popup()
	_bag_open = false
	_update_inventory_drawer(Vector2.ZERO)
	_refresh_ui()

	# 모든 유물을 활성화한 뒤 체력 소모와 공격 효과를 처리한다.
	var hp_cost := (_active_count(&"reverse_blade") + _active_count(&"reverse_axle")) * RelicCatalog.REVERSE_HP_COST
	if hp_cost > 0:
		_lose_player_hp(hp_cost)
		if _player.hp == 0:
			_show_defeat()
			return
	if _active_count(CLAW) > 0:
		_select_survivor()
		if is_instance_valid(_selected_enemy):
			var target := _selected_enemy
			var damage := 2 * _fixed_damage()
			for use in _active_count(CLAW):
				_enemy_relic_vfx(CLAW, target)
				_apply_enemy_hit(target, {HitKind.FIXED: damage})
				if target.hp == 0:
					break
			if target.hp > 0:
				_apply_enemy_status(target, &"bind", RelicCatalog.CLAW_BIND_TURNS, _active_count(CLAW))
	await _apply_victory_relics()
	await _apply_crusade_relics()
	for use in _active_count(&"wind"):
		for enemy in _living_enemies():
			_enemy_relic_vfx(&"wind", enemy)
			_deal_enemy(enemy, 5, HitKind.FIXED)
			if enemy.hp <= 10:
				_deal_enemy(enemy, enemy.hp, HitKind.EXECUTE)
	await _check_boss_roar()
	if _living_enemies().is_empty():
		_win_encounter()
		return
	_select_survivor()
	_show_level_rewards(_resume_attack)


func _player_vfx_point() -> Vector2:
	return _player_actor.global_position + Vector2(0, -62)


func _play_confirmed_relic_vfx() -> void:
	var feet := _player_actor.global_position
	var center := _player_vfx_point()
	var auras: Array[StringName] = []
	for id: StringName in [&"leaf", &"bag", &"shaft", &"silver_rapier", &"aksdon_ingot", GENERATOR,
		&"reverse_weight", &"reverse_clock_hand", &"reverse_axle"]:
		if _active_count(id) > 0:
			var aura: StringName = BUFF_AURAS[RelicCatalog.synergy_group(id)]
			if aura not in auras:
				auras.append(aura)
	for index in auras.size():
		var effect := _relic_vfx.play(auras[index], feet, Vector2.ONE * (2.7 + index * 0.33))
		effect.modulate.a = 1.0 if index == 0 else 0.8
	if _active_count(GENERATOR) > 0:
		_relic_vfx.play(GENERATOR, center, Vector2.ONE * 2.5)
	if _active_count(&"sand") > 0:
		_relic_vfx.play(&"shield", center, Vector2.ONE * 3.0)
	if _active_count(&"soul") > 0:
		_relic_vfx.play(&"soul", center, Vector2.ONE * 2.5)
	if _active_count(&"reverse_compass") > 0:
		_relic_vfx.play_compass(_battle_ui.get_global_rect())


func _enemy_relic_vfx(id: StringName, enemy: EnemySlot) -> void:
	_relic_vfx.play(id, enemy.image.get_global_rect().get_center(), Vector2.ONE * 2.5)


func _fly_relic_vfx(id: StringName, enemy: EnemySlot, impact: StringName = &"", factor := 1.8, count := 1, on_arrival := Callable()) -> void:
	await _relic_vfx.fly_series(id, _player_vfx_point() + Vector2(28, 0),
		enemy.image.get_global_rect().get_center(), count, impact, factor, on_arrival)


func _apply_enemy_status(enemy: EnemySlot, id: StringName, duration: int, applications := 1) -> void:
	var stacks := 1 + (1 if _has_crusade_synergy() else 0)
	stacks += _active_count(&"silver_bullet") * RelicCatalog.SILVER_BULLET_STACKS
	enemy.statuses.apply(id, _turn, duration, stacks * applications)


func _apply_crusade_relics() -> void:
	_select_survivor()
	if is_instance_valid(_selected_enemy):
		var target := _selected_enemy
		var chain_uses := _active_count(&"catharsis_chain")
		if chain_uses > 0:
			_apply_enemy_status(target, &"defense_down", RelicCatalog.CRUSADE_DEBUFF_TURNS, chain_uses)
		for use in _active_count(&"grace"):
			var power := _attack_power(&"physical_attack") + _physical_bonus()
			await _fly_relic_vfx(&"bomb_flight", target, &"", 0.85)
			_deal_enemy_physical(target, floori(power * RelicCatalog.GRACE_RATIO))
			if target.hp == 0:
				break
			_apply_enemy_status(target, &"accuracy_down", RelicCatalog.CRUSADE_DEBUFF_TURNS)
	var extra_turns := _active_count(&"golden_cross") * RelicCatalog.CROSS_TURNS
	if extra_turns > 0:
		for enemy in _living_enemies():
			enemy.statuses.extend_timed_effects(extra_turns)
	if is_instance_valid(_selected_enemy) and _selected_enemy.hp > 0:
		var target := _selected_enemy
		var stacks := target.statuses.total_stacks()
		var spear_uses := _active_count(&"sin_sigil_spear")
		if spear_uses > 0 and stacks > 0:
			var power := _attack_power(&"physical_attack") + _physical_bonus()
			_enemy_relic_vfx(&"sin_sigil_spear", target)
			_deal_enemy_physical(target, floori(power * stacks * spear_uses * RelicCatalog.SPEAR_RATIO_PER_STACK))
		if target.hp > 0 and _active_count(&"silver_bell") > 0:
			_relic_vfx.play_silver_bell(_player_actor.global_position, _battle_ui.get_global_rect())
			target.statuses.clear()
			_deal_enemy(target, stacks * RelicCatalog.BELL_FIXED_PER_STACK, HitKind.FIXED)


func _apply_victory_relics() -> void:
	var water_guard_gain := floori(_player.max_hp * RelicCatalog.UMBRELLA_HP_RATIO) * _active_count(&"luxury_umbrella")
	if water_guard_gain > 0:
		_water_guard_points += water_guard_gain
		_relic_vfx.play(&"water_shield", _player_vfx_point(), Vector2.ONE * 3.0)
	for use in _active_count(&"flame_brand"):
		for enemy in _living_enemies():
			_enemy_relic_vfx(&"flame_brand", enemy)
			if enemy.statuses.stack_count(&"burn") > 0:
				_deal_enemy_elemental(enemy, &"fire_attack", RelicCatalog.FLAME_BRAND_RATIO)
			else:
				_apply_enemy_status(enemy, &"burn", -1)

	_select_survivor()
	if not is_instance_valid(_selected_enemy):
		return
	var target := _selected_enemy
	var piano_uses := _active_count(&"gilded_piano")
	if piano_uses > 0:
		for index in _relics.size():
			if _relics[index].relic_id == "gilded_piano":
				var column := index % _relic_grid.columns
				var element_index := column % RelicCatalog.ELEMENTAL_ATTACK_STATS.size()
				var stat: StringName = RelicCatalog.ELEMENTAL_ATTACK_STATS[element_index]
				await _fly_relic_vfx(PIANO_VFX[element_index], target, &"", 1.8, piano_uses,
					_deal_enemy_elemental.bind(target, stat, 1.0))
				break

	for use in _active_count(&"paupers_brick"):
		if target.hp == 0:
			break
		await _fly_relic_vfx(&"paupers_brick", target)
		var power := _attack_power(&"physical_attack") + _physical_bonus()
		_deal_enemy_physical(target, floori(power * RelicCatalog.BRICK_DAMAGE_RATIO))


func _deal_enemy_elemental(enemy: EnemySlot, stat: StringName, ratio: float) -> void:
	var power := floori(_attack_power(stat) * ratio)
	var element := StringName(String(stat).trim_suffix("_attack"))
	_deal_enemy(enemy, maxi(0, power - enemy.elemental_resistance), ELEMENT_HITS[element])


func _deal_enemy_physical(enemy: EnemySlot, power: int) -> void:
	_deal_enemy(enemy, _calculate_damage(power, enemy.statuses.flat_defense(enemy.defense), enemy.defense_rate))


func _resume_attack() -> void:
	_phase = Phase.ATTACK
	_refresh_ui()
	if _queued_action != &"":
		var action := _queued_action
		_queued_action = &""
		_request_attack(action)


func _plan_relic_activations() -> Dictionary:
	# 예약 미리보기와 실제 확정이 같은 충전·연쇄 순서를 사용한다.
	var plan := {"charges": {}, "uses": {}}
	if _reserved.is_empty():
		return plan
	for slot in _relics:
		var id := StringName(slot.relic_id)
		if _player_statuses.blocks_action() and id != &"faith_talisman":
			continue
		var available: int = plan.charges.get(slot, slot.charges)
		var count := mini(available, int(_reserved.get(slot, 0)))
		if count <= 0 or not _can_activate_relic(id, false):
			continue
		if id in [REVERSE_LOCK, &"calamity_sword"] and plan.uses.has(id):
			continue
		plan.charges[slot] = available - count
		for use in count:
			_plan_relic_use(slot, plan, [])
	return plan


func _plan_relic_use(slot: RelicSlot, plan: Dictionary, chain: Array[RelicSlot]) -> void:
	var id := StringName(slot.relic_id)
	var linked := not chain.is_empty()
	# 현재 발동 경로 안의 순환만 막아 다른 직접 사용은 영향을 받지 않는다.
	if slot in chain or not _can_activate_relic(id, linked):
		return
	if id in [REVERSE_LOCK, &"calamity_sword"] and plan.uses.has(id):
		return
	plan.uses[id] = int(plan.uses.get(id, 0)) + 1
	if id == GENERATOR and linked:
		return
	chain.append(slot)
	for target in _factory_targets(slot):
		var target_id := StringName(target.relic_id)
		if not _factory_can_target(target_id):
			continue
		if id == POWER:
			var current: int = plan.charges.get(target, target.charges)
			plan.charges[target] = mini(_relic_charge_limit(target_id), current + 1)
		elif id == GENERATOR:
			var current: int = plan.charges.get(target, target.charges)
			if current > 0 and _can_activate_relic(target_id, true) and not (
				target_id in [REVERSE_LOCK, &"calamity_sword"] and plan.uses.has(target_id)
			):
				plan.charges[target] = current - 1
				_plan_relic_use(target, plan, chain)
		elif id == BELT:
			# 벨트는 대상의 충전량을 검사하거나 소모하지 않는다.
			_plan_relic_use(target, plan, chain)
	chain.pop_back()


func _active_count(id: StringName) -> int:
	return _active_relics.get(id, 0)


func _reserved_relic_count(id: StringName) -> int:
	if _phase != Phase.RELICS:
		return 0
	return int(_plan_relic_activations().uses.get(id, 0))


func _relic_count(id: StringName, include_reserved: bool) -> int:
	return _active_count(id) + (_reserved_relic_count(id) if include_reserved else 0)


func _additional_speed(include_reserved := false) -> int:
	var speed := _player.additional_speed + _tea_speed
	speed += RelicCatalog.RAPIER_SPEED * _relic_count(&"silver_rapier", include_reserved)
	for id in RelicCatalog.REVERSE_SPEED:
		speed += RelicCatalog.REVERSE_SPEED[id] * _relic_count(id, include_reserved)
	speed += int(_attack_power(&"lightning_attack") * RelicCatalog.GENERATOR_SPEED_RATIO) * _relic_count(GENERATOR, include_reserved)
	if include_reserved:
		speed += LEAF_SPEED * _reserved_relic_count(&"leaf")
	return speed


func _has_victory_synergy() -> bool:
	var count := 0
	for id in RelicCatalog.VICTORY_RELICS:
		if id in _owned_relics:
			count += 1
	return count >= RelicCatalog.VICTORY_SYNERGY_COUNT


func _has_crusade_synergy() -> bool:
	var count := 0
	for id in RelicCatalog.CRUSADE_RELICS:
		if id in _owned_relics:
			count += 1
	return count >= RelicCatalog.CRUSADE_SYNERGY_COUNT


func _has_jewelry_synergy() -> bool:
	var count := 0
	for id in _owned_relics:
		if RelicCatalog.is_jewelry(id):
			count += 1
	return count >= RelicCatalog.JEWELRY_SYNERGY_COUNT


func _attack_power(stat: StringName) -> int:
	var amount: int = _player.get(stat)
	if _has_jewelry_synergy():
		amount += RelicCatalog.JEWELRY_SYNERGY_ATTACK
	if stat == &"physical_attack" and RelicCatalog.ABSLO_SWORD in _imprinted_jewelry:
		amount += floori(_total_elemental_attack() * RelicCatalog.ABSLO_ATTACK_RATIO)
	return amount


func _total_elemental_attack() -> int:
	var amount := 0
	for stat in RelicCatalog.ELEMENTAL_ATTACK_STATS:
		amount += _attack_power(stat)
	return amount


func _has_science_synergy() -> bool:
	return _synergy_crit_count + _synergy_fixed_count >= RelicCatalog.SYNERGY_COUNT


func _has_factory_synergy() -> bool:
	var count := 0
	for id in RelicCatalog.FACTORY_RELICS:
		if id in _owned_relics:
			count += 1
	return count >= RelicCatalog.FACTORY_SYNERGY_COUNT


func _can_revive_in_reverse_world() -> bool:
	if _in_reverse_world:
		return false
	var count := 0
	for id in _owned_relics:
		if RelicCatalog.is_reverse(id):
			count += 1
	return count >= RelicCatalog.REVERSE_SYNERGY_COUNT


func _synergy_bonus(per_relic: int, count: int) -> int:
	return per_relic * count if _has_science_synergy() else 0


func _fixed_damage(include_reserved := false) -> int:
	return _player.fixed_damage + _relic_count(&"sword", include_reserved) + _synergy_bonus(RelicCatalog.SYNERGY_FIXED, _synergy_fixed_count)


func _critical_chance() -> int:
	return _player.critical_chance + _synergy_bonus(RelicCatalog.SYNERGY_CRIT, _synergy_crit_count)


func _critical_damage() -> int:
	return _player.critical_damage + _synergy_bonus(RelicCatalog.SYNERGY_CRIT_DAMAGE, _synergy_crit_count)


func _physical_bonus(include_reserved := false) -> int:
	var soul_bonus := _relic_count(&"soul", include_reserved) * _turn_kills * RelicCatalog.SOUL_ATTACK_PER_KILL
	var shaft_bonus := int(_relic_count(&"shaft", include_reserved) * _attack_power(&"physical_attack") * RelicCatalog.SHAFT_ATTACK_RATIO)
	var rapier_bonus := RelicCatalog.RAPIER_ATTACK * _relic_count(&"silver_rapier", include_reserved)
	return soul_bonus + shaft_bonus + rapier_bonus + RelicCatalog.INGOT_ATTACK * _relic_count(&"aksdon_ingot", include_reserved)


func _select_survivor() -> void:
	if not is_instance_valid(_selected_enemy) or _selected_enemy.hp == 0:
		_selected_enemy = null
		var survivors := _living_enemies()
		if not survivors.is_empty():
			_selected_enemy = survivors[0]
			_selected_enemy.set_targeted(true)


func _request_attack(attack: StringName) -> void:
	if _phase != Phase.ATTACK or not _action_ready(attack):
		return
	if not _training:
		_run.rounds += 1
	if attack == &"guard" and not _player_statuses.blocks_attack():
		_guard_ready_turn = _turn + 2
		_guard_points = _guard_strength()
		_music.cue(&"guard")
		_relic_vfx.play(&"shield",_player_vfx_point(),Vector2.ONE*2.8)
		_write_log("별빛 방어 · 최대 %d 흡수" % _guard_points)

	_phase = Phase.RESOLVE
	_tick_statuses()
	await _check_boss_roar()
	_select_survivor()
	_refresh_ui()
	if _check_battle_end():
		return
	for action in _get_turn_actions():
		var enemy := action.enemy as EnemySlot
		if enemy == null and attack != &"guard" and not _player_statuses.blocks_attack():
			await _player_attack(attack)
			await _check_boss_roar()
		elif enemy != null and enemy.hp > 0 and (not _training or _training_attack_index > 0):
			await _enemy_attack(enemy)
		else:
			continue
		_refresh_ui()
		if _check_battle_end():
			return
	if _guard_reflect > 0 and _player.hp > 0:
		_select_survivor()
		if is_instance_valid(_selected_enemy):
			var counter := _guard_reflect + 2
			_enemy_relic_vfx(&"dagger", _selected_enemy)
			_music.cue(&"slash")
			_deal_enemy(_selected_enemy,counter,HitKind.FIXED)
			_write_log("반격 · %d 피해" % counter)
			if _check_battle_end():
				return
	_tick_burn()
	_refresh_ui()
	if _check_battle_end():
		return
	await _check_boss_roar()
	_open_reverse_lock()
	_player_statuses.finish_turn(_turn)
	for enemy in _living_enemies():
		enemy.statuses.finish_turn(_turn)
	_turn += 1
	if _training:
		_training_damage_previous = _training_damage_turn
		_training_damage_turn = 0
		_refresh_training_damage()
	_show_level_rewards(_begin_turn)


func _guard_strength() -> int:
	return 8 + _player.defense + (_chapter - 1) * 2


func _check_battle_end() -> bool:
	if _player.hp <= 0:
		_show_defeat()
		return true
	if _living_enemies().is_empty():
		_win_encounter()
		return true
	return false


func _tick_statuses() -> void:
	var poison := _player_statuses.poison_damage(_player.max_hp, _elemental_resistance())
	for stack in _player_statuses.stack_count(&"poison"):
		if poison > 0:
			_lose_player_hp(int(poison * _player_statuses.incoming_multiplier()))
		if _player.hp <= 0:
			return
	for enemy in _living_enemies():
		poison = enemy.statuses.poison_damage(enemy.max_hp, enemy.elemental_resistance)
		for stack in enemy.statuses.stack_count(&"poison"):
			if poison > 0:
				_apply_enemy_hit(enemy, {HitKind.EXTRA: poison}, false)
			if enemy.hp == 0:
				break


func _tick_burn() -> void:
	for stack in _player_statuses.stack_count(&"burn"):
		var damage := int(_player_statuses.burn_damage(_player.max_hp - _player.hp) * _player_statuses.incoming_multiplier())
		if damage <= 0:
			break
		_lose_player_hp(damage, HitKind.FIRE)
		if _player.hp <= 0:
			return
	for enemy in _living_enemies():
		for stack in enemy.statuses.stack_count(&"burn"):
			var damage := enemy.statuses.burn_damage(enemy.max_hp - enemy.hp)
			if damage <= 0:
				break
			_apply_enemy_hit(enemy, {HitKind.FIRE: damage}, false)
			if enemy.hp == 0:
				break


func _get_turn_actions() -> Array[Dictionary]:
	# 행동계수 내림차순. 동률이면 플레이어, 그다음 화면 배치 순서를 우선한다.
	var actions: Array[Dictionary] = [{
		"enemy": null, "order": 0,
		"coefficient": _action_coefficient(_player.speed, _additional_speed(true))
	}]
	var claw_reserved := _reserved_relic_count(CLAW) > 0
	for index in _enemies.size():
		var enemy := _enemies[index]
		var will_bind := enemy == _selected_enemy and claw_reserved
		if enemy.hp > 0 and enemy.summoned_turn < _turn and not enemy.statuses.blocks_attack() and not will_bind and (not _training or _training_attack_index > 0):
			actions.append({
				"enemy": enemy, "order": index + 1,
				"coefficient": _action_coefficient(enemy.speed, enemy.additional_speed)
			})
	actions.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.coefficient == b.coefficient:
			return a.order < b.order
		return a.coefficient > b.coefficient
	)
	var reverse_order := _relic_count(&"reverse_compass", true) > 0
	if reverse_order and actions.size() > 1:
		# 플레이어의 선후공만 바꾸고 적끼리의 순서는 유지한다.
		for index in actions.size():
			if actions[index].enemy == null:
				var player_action: Dictionary = actions.pop_at(index)
				if index == 0:
					actions.append(player_action)
				else:
					actions.push_front(player_action)
				break
	return actions


func _player_attack(attack: StringName) -> void:
	var targets: Array[EnemySlot] = _living_enemies()
	if is_instance_valid(_selected_enemy) and _selected_enemy.hp > 0:
		targets.erase(_selected_enemy)
		targets.push_front(_selected_enemy)

	var damage := _attack_power(&"physical_attack")
	var title := "기본공격"
	match attack:
		&"heavy":
			title = "강공격"
			_heavy_ready_turn = _turn + 2
		&"ultimate":
			_ultimate_used = true
			title = "운명 파동"
			damage = Tactics.strike_power(self,attack,false)
	var idle_scale := _player_actor.scale
	match attack:
		&"basic":
			_next_tea_speed += 6
			_music.cue(&"slash",1.1)
			# 발 위치를 유지하면서 동작 전체의 크기만 보정한다.
			_player_actor.scale = idle_scale * 0.83
			_player_actor.play(&"attack_up")
			await _wait_for_frame(_player_actor, 3)
			await _strike_enemy(targets[0], damage, title, 1.0)
		&"heavy":
			_music.cue(&"slash",0.85)
			_player_actor.scale = idle_scale * 1.21
			_player_actor.play(&"heavy_double_slash")
			await _wait_for_frame(_player_actor, 2)
			await _strike_enemy(targets[0], damage, title, 1.3)
			if targets.size() > 1:
				await _wait_for_frame(_player_actor, 4)
				await _strike_enemy(targets[1], damage, title, 1.3)
		&"ultimate":
			_music.cue(&"star")
			_weather.wave(_player_vfx_point(),Color("#ffdf95"))
			_player_actor.play(&"heavy_double_slash")
			await _wait_for_frame(_player_actor, 3)
			for enemy in targets:
				await _strike_enemy(enemy, damage, title)
			await get_tree().create_timer(0.45).timeout
	if _player_actor.animation != &"idle":
		if _player_actor.is_playing():
			await _player_actor.animation_finished
		_player_actor.scale = idle_scale
		_player_actor.play(&"idle")
	_select_survivor()


func _strike_enemy(enemy: EnemySlot, damage: int, title: String, physical_scale := 0.0) -> void:
	var strike := damage
	if physical_scale > 0:
		strike = int((damage + _physical_bonus()) * physical_scale)
	var defense := enemy.statuses.flat_defense(enemy.defense)
	var base_damage := _calculate_damage(strike, defense, enemy.defense_rate)
	var critical_bonus := 0
	if randf() * 100.0 < _critical_chance():
		var boosted := int(strike * (1.0 + _critical_damage() / 100.0))
		critical_bonus = _calculate_damage(boosted, defense, enemy.defense_rate) - base_damage
	var hit_point := enemy.image.get_global_rect().get_center()
	var fixed := _fixed_damage()
	if _active_count(&"calamity_sword") > 0:
		fixed += _attack_power(&"physical_attack") + _physical_bonus() + _total_elemental_attack()
		_enemy_relic_vfx(&"calamity_sword", enemy)
	if _golem_imprinted:
		for count in _active_relics.values():
			fixed += count
	_apply_enemy_hit(enemy, {
		HitKind.BASE: base_damage,
		HitKind.CRITICAL: critical_bonus,
		HitKind.FIXED: fixed,
	})
	_play_hit_effect(SLASH_HIT, &"slash_hit", hit_point)
	_write_log("%s → %s · 기본 %d / 치명타 %d / 고정 %d" % [title, enemy.enemy_name, base_damage, critical_bonus, fixed])
	await _apply_followups(enemy)


func _apply_followups(enemy: EnemySlot) -> void:
	for id: StringName in [&"sword", &"dagger", &"bomb", &"gear"]:
		var count := _active_count(id)
		if count == 0 or enemy.hp == 0:
			continue
		match id:
			&"sword":
				await _fly_relic_vfx(&"sword", enemy, &"", 2.1)
				_deal_enemy(enemy, int(1.5 * _fixed_damage()) * count, HitKind.EXTRA)
			&"dagger":
				_enemy_relic_vfx(&"dagger", enemy)
				var elements := _total_elemental_attack()
				_deal_enemy(enemy, int(elements * RelicCatalog.DAGGER_RATIO) * count, HitKind.EXTRA)
				if enemy.hp <= 5:
					_deal_enemy(enemy, enemy.hp, HitKind.EXECUTE)
			&"bomb":
				var per_bomb := (_attack_power(&"fire_attack") + _attack_power(&"lightning_attack")) * RelicCatalog.BOMB_RATIO
				var progress := [0]
				await _fly_relic_vfx(&"bomb_flight", enemy, &"bomb_burst", 1.8, count, func() -> void:
					var previous := floori(per_bomb * progress[0])
					progress[0] += 1
					var damage := floori(per_bomb * progress[0]) - previous
					_apply_enemy_hit(enemy, {HitKind.FUSION: damage}, true, previous)
				)
			&"gear":
				var damage := int(_fixed_damage() * RelicCatalog.GEAR_DAMAGE_RATIO)
				for use in count:
					await _apply_gear_hit(enemy, damage)
					if randf() * 100.0 < _critical_chance() * RelicCatalog.GEAR_REPEAT_CHANCE_RATIO:
						await _apply_gear_hit(enemy, damage)
	if _active_count(&"reverse_blade") > 0 and enemy.hp > 0:
		_enemy_relic_vfx(&"reverse_blade", enemy)
		var lost_hp := _player.max_hp - _player.hp
		_deal_enemy(enemy, int(lost_hp * RelicCatalog.REVERSE_BLADE_RATIO), HitKind.EXTRA)


func _apply_gear_hit(enemy: EnemySlot, damage: int) -> void:
	if enemy.hp <= 0 or int(damage * enemy.statuses.incoming_multiplier() * _player_statuses.damage_multiplier()) <= 0:
		return
	var bounds := enemy.image.get_global_rect()
	_relic_vfx.spin_gear(Vector2(bounds.get_center().x, bounds.position.y - 19.0))
	_deal_enemy(enemy, damage, HitKind.EXTRA)
	await get_tree().create_timer(0.20).timeout


func _deal_enemy(enemy: EnemySlot, damage: int, kind: HitKind = HitKind.BASE) -> void:
	if damage > 0:
		_apply_enemy_hit(enemy, {kind: damage})


func _apply_enemy_hit(enemy: EnemySlot, parts: Dictionary, from_player := true, rounding_offset := 0) -> void:
	if enemy.hp == 0:
		return
	var bounds := enemy.image.get_global_rect()
	var anchor := Vector2(bounds.get_center().x, bounds.position.y - 8)
	var total := 0
	var multiplier := enemy.statuses.incoming_multiplier()
	if from_player:
		multiplier *= _player_statuses.damage_multiplier()
	var split_elemental_hit := parts.has(HitKind.FIRE) and parts.has(HitKind.LIGHTNING)
	var elemental_total := 0
	for kind in parts:
		var damage: int = parts[kind]
		if kind == HitKind.FUSION:
			# 착탄별로 표시하되 기존 합산 피해의 내림 결과는 유지한다.
			damage = floori((rounding_offset + damage) * multiplier) - floori(rounding_offset * multiplier)
		elif split_elemental_hit and kind in [HitKind.FIRE, HitKind.LIGHTNING]:
			# 두 색으로 나누어도 기존 합산 피해의 내림 결과를 유지한다.
			var previous := elemental_total
			elemental_total += damage
			damage = int(elemental_total * multiplier) - int(previous * multiplier)
		elif kind != HitKind.EXECUTE:
			damage = int(damage * multiplier)
		if damage > 0:
			_float_damage(enemy, anchor, damage, kind)
			total += damage
	if total == 0:
		_float_damage(enemy, anchor, 0, HitKind.FUSION if parts.has(HitKind.FUSION) else HitKind.BASE)
		return
	if _training and enemy.indestructible:
		_training_damage_total += total
		_training_damage_turn += total
		_refresh_training_damage()
	if from_player and not _training:
		_run.best_strike = maxi(_run.best_strike, total)
	enemy.take_damage(total)
	if enemy.hp == 0:
		if not _training:
			_run.kills += 1
		if enemy.rank == 2:
			for add in _living_enemies():
				if add.summoned_turn > 0:
					add.take_damage(add.hp)
		_music.cue(&"select",0.9)
		enemy.set_targeted(false)
		if _active_count(&"soul") > 0:
			_relic_vfx.play(&"soul", _player_vfx_point(), Vector2.ONE * 2.5)
		_heavy_ready_turn = _turn
		_turn_kills += 1
		_award_experience(EnemyCatalog.experience_reward(enemy.enemy_size, _chapter))
		for slot in _relics:
			if not slot.relic_id.is_empty():
				var item: Dictionary = RelicCatalog.ITEMS[StringName(slot.relic_id)]
				if item.get("on_kill", false):
					slot.charges = mini(item.max, slot.charges + 1)
	_update_target_panel()


func _award_experience(amount: int) -> void:
	var previous_level := _player.level
	var extra_heal := 0.0
	if _has_victory_synergy():
		amount = floori(amount * RelicCatalog.VICTORY_EXPERIENCE_RATIO)
		extra_heal = RelicCatalog.VICTORY_LEVEL_HEAL
	_player.gain_experience(amount, extra_heal)
	_pending_level_rewards += _player.level - previous_level
	_refresh_experience_hud()
	_hp_bar.set_hp(_player.hp, _player.max_hp)


func _float_damage(target: Node, anchor: Vector2, amount: int, kind: HitKind) -> void:
	var key := target.get_instance_id()
	var rows: Array = _damage_rows.get_or_add(key, [])
	var element: Variant = ELEMENT_HITS.find_key(kind)
	var color := Color("#f191ff") if kind == HitKind.FUSION else Color(
		CombatHpBar.ELEMENT_COLORS[element] if element != null else HIT_COLORS[kind])
	var label := _add_label(_damage_layer, str(amount), Rect2(), 29, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 2)
	# 비트맵 숫자의 잉크 높이에 맞춰 배경을 두르고 위아래 여백을 줄인다.
	label.reset_size()
	var background := ColorRect.new()
	background.color = Color(0, 0, 0, 0.8)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.show_behind_parent = true
	label.add_child(background)
	_place(background, -3, 5, label.size.x + 6, label.size.y - 10)
	label.position = (anchor - label.size * Vector2(0.5, 1.0)).round()
	for row: Label in rows:
		row.position.y -= label.size.y + 4.0
		if row.position.y < 8.0:
			row.hide()
	label.pivot_offset = label.size * 0.5
	label.scale = Vector2.ONE * 0.75
	rows.append(label)

	var motion := label.create_tween()
	motion.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	motion.tween_interval(DAMAGE_DISPLAY_TIME - 0.18)
	motion.tween_property(label, "modulate:a", 0.0, DAMAGE_FADE_TIME)
	motion.parallel().tween_property(label, "position:y", -14.0, DAMAGE_FADE_TIME).as_relative()
	motion.tween_callback(_remove_damage_number.bind(key, label))


func _remove_damage_number(key: int, label: Label) -> void:
	var rows: Array = _damage_rows[key]
	rows.erase(label)
	label.queue_free()
	if rows.is_empty():
		_damage_rows.erase(key)
	if _damage_rows.is_empty():
		damage_numbers_finished.emit()


func _wait_for_frame(actor: AnimatedSprite2D, hit_frame: int) -> void:
	# 피해 판정을 애니메이션의 타격 프레임까지 보류한다. 프레임이 건너뛰어져도 진행한다.
	while actor.is_playing() and actor.frame < hit_frame:
		await get_tree().process_frame


func _play_hit_effect(frames: SpriteFrames, clip: StringName, point: Vector2) -> void:
	var effect := AnimatedSprite2D.new()
	effect.sprite_frames = frames
	effect.centered = false
	effect.offset = Vector2(-256, -256)
	effect.scale = Vector2.ONE * 0.34
	effect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	effect.z_index = 2
	_top.add_child(effect)
	effect.global_position = point.round()
	effect.animation_finished.connect(effect.queue_free)
	effect.play(clip)


func _throw_stone(from: Vector2, to: Vector2) -> void:
	var stone := Sprite2D.new()
	stone.texture = STONE
	stone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone.scale = Vector2(2, 2)
	_top.add_child(stone)
	stone.global_position = from
	var flight := create_tween()
	flight.tween_property(stone, "global_position", (from + to) * 0.5 + Vector2(0, -34), 0.11)
	flight.tween_property(stone, "global_position", to, 0.11)
	await flight.finished
	stone.queue_free()


func _check_boss_roar() -> void:
	if _boss_roared or _player.hp <= 0:
		return
	for boss in _living_enemies():
		if boss.rank != 2 or boss.hp * 2 > boss.max_hp:
			continue
		_boss_roared = true
		var mirror := boss.enemy_id == &"mirror"
		_write_log("거울이 갈라집니다. 본체를 쓰러뜨리세요!" if mirror else "판다 대장이 지원군을 불렀습니다!")
		_music.cue(&"quake")
		boss.actor.play(&"heavy_double_slash" if mirror else &"roar")
		_weather.wave(boss.actor.global_position - Vector2(0,88), Color("#cdabff") if mirror else UI.GOLD)
		await boss.actor.animation_finished
		boss.actor.play(&"idle")
		var summoned := [&"mist", &"ember"] if mirror else BOSS_REINFORCEMENTS
		for id in summoned:
			_spawn_enemy(id, _turn)
		_fit_enemies()
		_refresh_ui()
		return


func _enemy_attack(enemy: EnemySlot) -> void:
	var action := Tactics.plan(self,enemy)
	var actor := enemy.actor
	var throws_stone: bool = action.animation == &"throw_stone"
	var closes_distance: bool = not throws_stone and action.animation != &"throw_javelin"
	var graphic: CanvasItem = actor if actor else enemy.image
	var home: Vector2 = graphic.get("global_position")
	var old_layer := graphic.z_index
	if closes_distance:
		# 스프라이트만 이동시켜 체력바와 이름표는 원래 슬롯에 둔다.
		graphic.z_index = 1
		var near_player := _player_actor.global_position + Vector2(146.0 if actor else 96.0, 0.0)
		if not actor:
			near_player.y = home.y
		await _move_enemy_graphic(graphic, near_player, 0.30)

	var impact_frames := SLASH_HIT
	var impact_clip := &"slash_hit"
	var hit_point := _player_actor.global_position + Vector2(0, -64)
	if actor:
		actor.play(action.animation)
		await _wait_for_frame(actor, action.frame)
		if throws_stone:
			await _throw_stone(actor.global_position + Vector2(-24, -72), hit_point)
		if throws_stone or action.animation == &"throw_javelin":
			impact_frames = THROW_HIT
			impact_clip = &"throw_hit"
	else:
		await get_tree().create_timer(0.15).timeout
	var accuracy := enemy.statuses.accuracy()
	if accuracy < 1.0 and randf() >= accuracy:
		_float_damage(_player_actor, _player_actor.global_position - Vector2(0, 182), 0, HitKind.BASE)
		_write_log("%s · 공격 빗나감" % enemy.enemy_name)
	else:
		_play_hit_effect(impact_frames, impact_clip, hit_point)
		var old_hp := _player.hp
		var kind: StringName = action.hits[0][1]
		if ELEMENT_HITS.has(kind):
			_relic_vfx.play(StringName(String(kind)+"_note"),_player_vfx_point(),Vector2.ONE*2.2)
		for hit in action.hits:
			if _player.hp > 0:
				_hit_player(enemy,hit[0],action.name,hit[1])
		if action.get("drench",false) and old_hp > _player.hp:
			_player_statuses.apply(&"submerged",_turn,2)
			_write_log("수중 · 주는 피해가 다음 턴까지 감소합니다.")

	if actor:
		if actor.is_playing():
			await actor.animation_finished
		actor.play(&"idle")
	if closes_distance:
		await _move_enemy_graphic(graphic, home, 0.26)
		graphic.z_index = old_layer


func _move_enemy_graphic(graphic: CanvasItem, destination: Vector2, duration: float) -> void:
	var motion := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	motion.tween_property(graphic, "global_position", destination, duration)
	await motion.finished


func _incoming_damage(attack: int, element: StringName, preview := false) -> int:
	if element == &"fixed":
		return attack
	if element == &"physical":
		return _calculate_damage(attack, _player_statuses.flat_defense(_player.defense), _player.defense_rate)
	if element == &"fire" and _relic_count(&"sand",preview) > 0:
		return 0
	return maxi(0, attack - _elemental_resistance(preview))


func _elemental_resistance(include_reserved := false) -> int:
	return _player.elemental_resistance + 5 * _relic_count(&"bag", include_reserved)


func _hit_player(enemy: EnemySlot, attack: int, title: String, element: StringName = &"physical") -> void:
	var damage := int(_incoming_damage(attack, element) * enemy.statuses.damage_multiplier() * _player_statuses.incoming_multiplier())
	var absorbed := mini(damage, _guard_points)
	_guard_points -= absorbed
	_guard_reflect += absorbed
	if not _training:
		_run.blocked += absorbed
	if element == &"water":
		var water_absorbed := mini(damage - absorbed, _water_guard_points)
		_water_guard_points -= water_absorbed
		absorbed += water_absorbed
	var remaining := damage - absorbed
	if _active_count(&"reverse_wooden_coffin") > 0:
		_coffin_damage += remaining
		remaining = 0
	var fallback := HitKind.FIXED if element == &"fixed" else HitKind.BASE
	_lose_player_hp(remaining, ELEMENT_HITS.get(element, fallback))
	_write_log("%s · %s → %d%s" % [enemy.enemy_name, title, remaining, " (흡수 %d)" % absorbed if absorbed else ""])
	_refresh_ui()


func _lose_player_hp(amount: int, hit_kind := HitKind.BASE) -> void:
	var floor_hp := 1 if _training else 0
	var dealt := mini(maxi(0, _player.hp - floor_hp), amount)
	_player.hp -= dealt
	if dealt > 0:
		_music.cue(&"hit")
		if _run.flash:
			_weather.pulse()
	var anchor := _player_actor.global_position - Vector2(0, 182)
	_float_damage(_player_actor, anchor, dealt, hit_kind)
	if _player.hp == 0 and _can_revive_in_reverse_world():
		_in_reverse_world = true
		_scar_return_pending = _map.last_visited_scar != null
		_player.hp = _player.max_hp
		_backdrop.modulate = Color("#b5a0e9")
		_map.in_reverse_world = true
		_hp_label.text = "플레이어 HP · 역전세계"
		_write_log("역전세계에서 부활")
	if _player_hit_tween:
		_player_hit_tween.kill()
	_player_actor.modulate = (Color("#ff9292") if dealt > 0 else Color("#a9e2ff")) if _run.flash else Color.WHITE
	_player_hit_tween = create_tween()
	_player_hit_tween.tween_property(_player_actor, "modulate", Color.WHITE, 0.26)


func _calculate_damage(attack: int, flat_defense: int, rate_defense: float) -> int:
	return int(maxi(0, attack - flat_defense) * (1.0 - clampf(rate_defense, 0.0, 1.0)))


func _action_coefficient(speed: int, extra: int) -> float:
	var ratio := float(extra) / 10.0
	var bonus := extra / (1.0 + 0.1 * ratio * _turn)
	var penalty := 1.5 * ratio * _turn / (_turn + 5.0)
	var factor := 1.0 + (bonus - penalty) / maxi(1, speed)
	return 5.0 * (factor / 2.0 * _turn) / (1.0 + _turn)


func _living_enemies() -> Array[EnemySlot]:
	var alive: Array[EnemySlot] = []
	for enemy in _enemies:
		if enemy.hp > 0:
			alive.append(enemy)
	return alive


func _win_encounter() -> void:
	if _victory_claimed:
		return
	_victory_claimed = true
	_queued_action = &""
	if _medal_imprinted and not _training:
		_award_experience(EnemyCatalog.experience_reward(EnemyCatalog.Size.MEDIUM, _chapter))
	_open_reverse_lock()
	_phase = Phase.RESOLVE
	_refresh_ui()
	if not _damage_rows.is_empty():
		await damage_numbers_finished
	_music.cue(&"win")
	_run.wins += 1
	var boss := _map.current_room.kind == PlainsMap.Kind.BOSS
	var elite := _map.current_room.kind == PlainsMap.Kind.ELITE
	var income := 12 if boss else (10 if elite else 6)
	var heal := mini(_player.max_hp-_player.hp, (4 if _run.difficulty == 0 else 2) + (4 if elite else 0))
	_player.hp += heal
	_run.coins += income
	_last_loot = "승리  ·  별가루 +%d    체력 +%d" % [income,heal]
	Engine.time_scale = 1.0
	if boss and _chapter == 2:
		_show_completion()
		return
	var next := _complete_plains if boss else _show_map
	if _scar_return_pending and not boss:
		next = _return_to_scar_after_battle.bind(next)
	if elite or boss:
		next = _offer_fragments.bind("보스의 운명 조각" if boss else "정예의 운명 조각", next)
	_show_level_rewards(next)


func _complete_plains() -> void:
	_phase = Phase.CHOICE
	_music.play_song(&"sunset")
	_refresh_ui()
	_journal.chapter_break()


func _begin_mirror() -> void:
	if _chapter != 1:
		return
	_journal.close()
	_chapter = 2
	_player.hp = _player.max_hp
	_scar_return_pending = false
	_run.rerolls += 1
	_run.map_seed = randi_range(1,2147483646)
	_map.generate(_run.map_seed,_chapter)
	_recharge_all(1)
	_last_loot = "체력 회복  ·  유물 충전 +1  ·  다시 뽑기 +1"
	_show_map()


func _recharge_all(amount: int) -> void:
	for slot in _relics:
		if not slot.relic_id.is_empty():
			var limit := _relic_charge_limit(StringName(slot.relic_id))
			slot.charges = mini(limit,slot.charges+amount)


func _rest(amount: int) -> int:
	var before := _player.hp
	_player.hp = mini(_player.max_hp,_player.hp + amount)
	return _player.hp - before


func _show_level_rewards(next: Callable) -> void:
	if _pending_level_rewards == 0:
		next.call()
		return
	# 현재 행동 처리가 끝난 후 오른 레벨마다 보상을 하나씩 보여 준다.
	var reached_level := _player.level - _pending_level_rewards + 1
	_pending_level_rewards -= 1
	_show_relic_reward("레벨 %d 달성" % reached_level, 3, _show_level_rewards.bind(next))


func _return_to_scar_after_battle(next: Callable) -> void:
	_scar_return_pending = false
	if not _map.return_to_last_scar():
		next.call()
		return
	_enter_event_field(PlainsMap.Kind.RECHARGE)
	_event_hit.disabled = true
	_room_hint.get_child(1).text = "부활한 여정은 여기에서 이어집니다. 나가기를 선택하세요."
	_room_hint.get_child(2).hide()
	_event_exit.pressed.disconnect(_show_map)
	_event_exit.pressed.connect(next)


func _show_map_event(kind: int) -> void:
	_experience_hud.hide()
	_enter_event_field(kind)


func _enter_event_field(kind: int) -> void:
	_moving_plains.hide()
	_phase = Phase.CHOICE
	_enemy_row.hide()
	_refresh_ui()
	_target_hp.hide()
	_target_status_row.hide()
	_enemy_label.hide()
	_attack_menu.hide()
	_reward_ids.clear()
	_event_committed = false
	_backdrop.show()
	_backdrop.modulate = Color("#ceb2ff") if _in_reverse_world else Color.WHITE
	_weather.act = _chapter
	_event_prop = EVENT_SCENES[kind].instantiate() as AnimatedSprite2D
	_event_prop.scale = Vector2.ONE * EVENT_PROP_SCALE
	_top.add_child(_event_prop)
	var frame := _event_prop.sprite_frames.get_frame_texture(&"idle", 0)
	var visible_rect := Rect2(frame.get_image().get_used_rect())
	visible_rect.position += _event_prop.offset - frame.get_size() * 0.5
	_event_hit_rect = visible_rect.grow(8.0)
	_event_hit = Button.new()
	_event_hit.flat = true
	_event_hit.focus_mode = Control.FOCUS_NONE
	_event_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if kind == PlainsMap.Kind.IMPRINT and not _relics.any(
		func(slot: RelicSlot) -> bool: return _can_select_event_relic(slot, EventBagAction.IMPRINT)
	):
		_event_hit.tooltip_text = "별가루 줍기"
	var empty := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		_event_hit.add_theme_stylebox_override(state, empty)
	_event_hit.mouse_entered.connect(_hover_event.bind(true))
	_event_hit.mouse_exited.connect(_hover_event.bind(false))
	_event_hit.pressed.connect(_click_event.bind(kind))
	_top.add_child(_event_hit)
	_event_exit = Button.new()
	_event_exit.focus_mode = Control.FOCUS_NONE
	_event_exit.text = "나가기 Esc"
	_event_exit.pressed.connect(_show_map)
	_battle_ui.add_child(_event_exit)
	_place(_event_exit, 1002, 25, 112, 38)
	_room_hint = UI.panel(_battle_ui,Rect2(190,460,772,112))
	var hint := _room_description(kind)
	UI.center(_room_hint,PlainsMap.ROOM_NAMES[kind],Rect2(24,11,724,27),22,UI.GOLD)
	UI.center(_room_hint,hint,Rect2(24,40,724,28),16)
	UI.button(_room_hint, "조사하기  Enter",Rect2(291,72,190,31),func():
		if is_instance_valid(_event_hit) and not _event_hit.disabled:
			_click_event(kind)
	,true)
	_position_event_prop()


func _room_description(kind: int) -> String:
	match kind:
		PlainsMap.Kind.REST: return "세계수의 온기로 체력을 8 회복하고 선물 하나를 고릅니다."
		PlainsMap.Kind.RECHARGE: return "역전세계의 유물을 찾습니다. 두 종류를 모으면 한 번 부활합니다."
		PlainsMap.Kind.DESTINY: return "운명 조각을 고르거나 유물을 충전하고 체력을 회복합니다."
		PlainsMap.Kind.IMPRINT:
			if not _has_imprint():
				return "각인할 유물이 없으면 별가루 8개를 주워 갑니다."
			return "가방에서 유물 하나를 각인해 영구 효과를 얻습니다."
	return ""


func _has_imprint() -> bool:
	return _relics.any(func(slot: RelicSlot) -> bool:
		return _can_select_event_relic(slot,EventBagAction.IMPRINT)
	)


func _position_event_prop() -> void:
	if not is_instance_valid(_event_prop):
		return
	var kind := _map.current_room.kind
	var fraction := 0.75 if kind in [PlainsMap.Kind.DESTINY, PlainsMap.Kind.IMPRINT] else 0.5
	_event_prop.global_position = Vector2(
		_backdrop.global_position.x + _backdrop.size.x * fraction,
		_player_actor.global_position.y - EVENT_PROP_FOOT * _event_prop.scale.y
	)
	_event_hit.global_position = _event_prop.global_position + _event_hit_rect.position * _event_prop.scale
	_event_hit.size = _event_hit_rect.size * _event_prop.scale


func _hover_event(hovered: bool) -> void:
	if _event_committed or _event_hit.disabled:
		return
	if _event_hover_tween:
		_event_hover_tween.kill()
	var target := EVENT_PROP_SCALE * (1.10 if hovered else 1.0)
	_event_hover_tween = _event_prop.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_event_hover_tween.tween_method(_set_event_scale, _event_prop.scale.x, target, 0.14)


func _set_event_scale(value: float) -> void:
	# 클릭 영역은 고정하고 그림만 발 기준으로 키운다.
	_event_prop.scale = Vector2.ONE * value
	_event_prop.global_position.y = _player_actor.global_position.y - EVENT_PROP_FOOT * value


func _clear_event_room() -> void:
	if not is_instance_valid(_event_prop):
		return
	if _event_bag_action != EventBagAction.NONE:
		_close_event_bag()
	if _event_hover_tween:
		_event_hover_tween.kill()
		_event_hover_tween = null
	_event_hit.disabled = true
	_event_hit.hide()
	_event_hit.queue_free()
	_event_exit.hide()
	_event_exit.queue_free()
	if is_instance_valid(_room_hint):
		_room_hint.hide()
		_room_hint.queue_free()
	_top.remove_child(_event_prop)
	_event_prop.queue_free()
	_event_prop = null
	_event_committed = false
	_attack_menu.show()


func _click_event(kind: int) -> void:
	match kind:
		PlainsMap.Kind.REST, PlainsMap.Kind.RECHARGE:
			_activate_event(_open_event_rewards.bind(kind))
		PlainsMap.Kind.DESTINY:
			_activate_event(_journal.altar)
		PlainsMap.Kind.IMPRINT:
			if _has_imprint():
				_activate_event(_open_event_bag.bind(EventBagAction.IMPRINT))
			else:
				_activate_event(_salvage)


func _salvage() -> void:
	_run.coins += 8
	_last_loot = "각인대에서 별가루 8개를 주웠습니다."
	_show_map()


func _open_event_rewards(kind: int) -> void:
	var is_rift := kind == PlainsMap.Kind.RECHARGE
	if not is_rift:
		_last_loot = "세계수 씨앗  ·  체력 +%d" % _rest(8)
	_show_relic_reward("세계의 흠" if is_rift else "세계수 씨앗", 3, _offer_rift_recharge if is_rift else _show_map, is_rift)


func _activate_event(on_finished: Callable) -> void:
	if _event_committed or not is_instance_valid(_event_prop):
		return
	# 확정 상태를 먼저 바꿔 연속 입력이 연출이나 효과를 다시 시작하지 못하게 한다.
	_event_committed = true
	_music.cue(&"loot")
	_room_hint.hide()
	_event_hit.disabled = true
	_event_exit.disabled = true
	if _event_hover_tween:
		_event_hover_tween.kill()
	_set_event_scale(EVENT_PROP_SCALE)
	_modal.hide()
	_reward_overlay.hide()
	var prop := _event_prop
	prop.call("activate")
	await prop.animation_finished
	if _event_prop == prop:
		_event_exit.hide()
		on_finished.call()


func _offer_rift_recharge() -> void:
	if not _relics.any(func(slot: RelicSlot) -> bool: return _can_select_event_relic(slot, EventBagAction.RIFT_RECHARGE)):
		_show_map()
		return
	_open_event_bag(EventBagAction.RIFT_RECHARGE)


func _relic_charge_limit(id: StringName) -> int:
	# 열린 자물쇠와 각인한 유물은 재충전 대상에서 빠진다.
	if id == &"medal_of_honor" and _medal_imprinted:
		return 0
	if id in _imprinted_jewelry or (id == &"calamity_sword" and _calamity_spent):
		return 0
	if (id == REVERSE_LOCK and _owned_relics.has(REVICE)) or (id == REVICE and _revice_imprinted) or (id == GOLEM and _golem_imprinted):
		return 0
	return RelicCatalog.ITEMS[id].max


func _recharge_reverse_relics() -> void:
	for slot in _relics:
		var id := StringName(slot.relic_id)
		if RelicCatalog.is_reverse(id) and slot.charges < _relic_charge_limit(id):
			slot.charges += 1


func _recharge_from_clock() -> void:
	var candidates: Array[RelicSlot] = []
	for slot in _relics:
		var id := StringName(slot.relic_id)
		if id != &"" and id != &"reverse_clock_hand" and slot.charges < _relic_charge_limit(id):
			candidates.append(slot)
	if not candidates.is_empty():
		var slot: RelicSlot = candidates.pick_random()
		slot.charges += 1
		_write_log("역방향 시계침 · %s 충전 +1" % slot.title)


func _open_reverse_lock() -> void:
	if _active_count(REVERSE_LOCK) == 0:
		return
	_active_relics.erase(REVERSE_LOCK)
	if not _grant_relic(REVICE):
		return
	_relic_vfx.play(&"reverse_lock", _player_vfx_point(), Vector2.ONE * 2.5)
	for slot in _relics:
		if StringName(slot.relic_id) in [REVERSE_LOCK, REVERSE_KEY]:
			slot.charges = 0
	_write_log("역방향 자물쇠를 열어 정령 리바이스를 얻었다.")





func _can_select_event_relic(slot: RelicSlot, action: EventBagAction) -> bool:
	if slot.relic_id.is_empty():
		return false
	var id := StringName(slot.relic_id)
	if action == EventBagAction.IMPRINT:
		return (id in [REVICE, GOLEM, &"medal_of_honor"] or RelicCatalog.is_jewelry(id)) and slot.charges > 0 and _relic_charge_limit(id) > 0
	var tag := RelicCatalog.REVERSE_RECHARGE if action == EventBagAction.RIFT_RECHARGE else "재충전"
	return RelicCatalog.has_tag(id, tag) and slot.charges < _relic_charge_limit(id)


func _open_event_bag(action: EventBagAction) -> void:
	if not is_instance_valid(_event_prop) or _event_bag_action != EventBagAction.NONE:
		return
	if not _event_committed or _event_prop.is_playing():
		return
	_event_bag_action = action
	_event_bag_slot = null
	_modal.hide()
	_confirm.text = "각인 확정" if action == EventBagAction.IMPRINT else "재충전 확정"
	_confirm.disabled = true
	_confirm.show()
	_event_bag_cancel.show()
	var has_candidate := false
	for slot in _relics:
		var eligible := _can_select_event_relic(slot, action)
		slot.set_event_selection(eligible, false)
		has_candidate = has_candidate or eligible
	_initiative_label.text = "밝은 칸에서 유물을 하나 선택하세요." if has_candidate else "선택할 수 있는 유물이 없습니다."
	_initiative_label.show()
	_update_inventory_drawer(Vector2.ZERO)


func _select_event_bag_slot(event: InputEvent, slot: RelicSlot) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	if event.button_index == MOUSE_BUTTON_LEFT and _can_select_event_relic(slot, _event_bag_action):
		if is_instance_valid(_event_bag_slot):
			_event_bag_slot.set_event_selection(true, false)
		_event_bag_slot = slot
		slot.set_event_selection(true, true)
	elif event.button_index == MOUSE_BUTTON_RIGHT and slot == _event_bag_slot:
		slot.set_event_selection(true, false)
		_event_bag_slot = null
	_confirm.disabled = _event_bag_slot == null


func _close_event_bag() -> void:
	_event_bag_action = EventBagAction.NONE
	_event_bag_slot = null
	_confirm.disabled = false
	_confirm.hide()
	_event_bag_cancel.hide()
	_initiative_label.hide()
	for slot in _relics:
		slot.set_event_selection(true, false)
	_hide_relic_popup()
	_update_inventory_drawer(Vector2.ZERO)


func _cancel_event_bag() -> void:
	if _event_bag_action == EventBagAction.NONE:
		return
	_close_event_bag()
	_show_map()


func _confirm_event_bag() -> void:
	var slot := _event_bag_slot
	var action := _event_bag_action
	if not is_instance_valid(slot) or not _can_select_event_relic(slot, action):
		return
	_close_event_bag()
	match action:
		EventBagAction.RIFT_RECHARGE:
			slot.charges += 1
			_show_map()
		EventBagAction.IMPRINT:
			_apply_slot_imprint(slot)
			_show_map()


func _apply_slot_imprint(slot: RelicSlot) -> void:
	slot.charges = 0
	var id := StringName(slot.relic_id)
	match id:
		GOLEM: _golem_imprinted = true
		REVICE: _revice_imprinted = true
		&"medal_of_honor": _medal_imprinted = true
		_: _imprint_jewelry(id)


func _imprint_jewelry(id: StringName) -> void:
	if id in _imprinted_jewelry:
		return
	_imprinted_jewelry.append(id)
	var item: Dictionary = RelicCatalog.ITEMS[id]
	if id == RelicCatalog.ABSLO_SWORD:
		return
	var stats: Array = RelicCatalog.ATTACK_STATS if item.imprint_stat == &"all" else [item.imprint_stat]
	for stat in stats:
		_player.set(stat, int(_player.get(stat)) + item.imprint_amount)


func _choose_starter_fragment() -> void:
	_offer_fragments("시작 운명 조각",_finish_adventure_start)


func _offer_fragments(title: String, next: Callable) -> void:
	var options: Array[StringName] = []
	for id in DestinyFragments.ITEMS:
		if not _fragments.has(id):
			options.append(id)
	if options.size() < 3:
		options.assign(DestinyFragments.ITEMS.keys())
	options.shuffle()
	options.resize(DestinyFragments.STARTER_OPTIONS)
	_show_item_reward(title, options, next, RewardKind.FRAGMENT_CHOICE)


func _finish_adventure_start() -> void:
	_last_loot = "밝은 길을 따라 다음 방을 고르세요."
	_restore_game_hud()
	_show_map()


func _collect_fragment(id: StringName) -> void:
	# 각 종류의 첫 조각만 별에 들어가고, 중복 획득은 보유량에 합산한다.
	if not _fragments.has(id) and _star_fragment_ids.size() < DestinyFragments.SET_SIZE:
		_star_fragment_ids.append(id)
		if _star_fragment_ids.size() == 3:
			_player.add_fragment_bonus(&"max_hp", 5)
			_last_loot = "세 가지 별  ·  최대 체력 +5"
		if _star_fragment_ids.size() == 5:
			_last_loot = "별 완성  ·  운명 파동 위력 +6"
	var item: Dictionary = DestinyFragments.ITEMS[id]
	_fragments[id] = _fragments.get(id, 0) + 1
	_player.add_fragment_bonus(item.stat, item.amount)
	_refresh_fragment_collection()
	_refresh_ui()


func _show_defeat() -> void:
	if _end_handled:
		return
	_end_handled = true
	_phase = Phase.END
	_refresh_ui()
	if not _damage_rows.is_empty():
		await damage_numbers_finished
	_end_run(false)


func _show_completion() -> void:
	if _end_handled:
		return
	_end_handled = true
	_clear_event_room()
	_phase = Phase.END
	_refresh_ui()
	_end_run(true)


func _end_run(victory: bool) -> void:
	Engine.time_scale = 1.0
	_music.play_song(&"sunset")
	_music.cue(&"win" if victory else &"fall")
	var score := _run.score(_chapter,_map.current_room.floor_number,victory)
	_run.finish(score,victory)
	_journal.results(victory,score)


func _leave_training() -> void:
	if _phase != Phase.RESOLVE:
		_restart()


func _restart() -> void:
	Engine.time_scale = 1.0
	_journal.close()
	get_tree().reload_current_scene()


func _write_log(line: String) -> void:
	_history.append("%d턴  %s" % [_turn,line])
	if _history.size() > 50:
		_history.pop_front()
	if _hud.is_inside_tree():
		_hud.message(line)
	print_verbose(line)


func _update_target_panel() -> void:
	_target_hp.visible = is_instance_valid(_selected_enemy) and _selected_enemy.hp > 0
	_enemy_label.visible = _target_hp.visible
	if _target_hp.visible:
		_enemy_label.text = _selected_enemy.enemy_name
		_target_hp.set_hp(_selected_enemy.hp, _selected_enemy.max_hp)
		_selected_enemy.statuses.show_in_row(_target_status_row, _turn, false)
	_target_status_row.visible = _target_hp.visible
	for enemy in _enemies:
		enemy.status_row.visible = enemy.hp > 0
		if enemy.hp > 0:
			enemy.statuses.show_in_row(enemy.status_row, _turn, true)



func _refresh_ui() -> void:
	if is_instance_valid(_hud) and _hud.is_inside_tree():
		_hud.refresh()
	_hp_bar.set_hp(_player.hp, _player.max_hp)
	_hp_bar.set_elemental_shields({
		&"fire": -1 if _active_count(&"sand") > 0 else 0,
		&"water": _water_guard_points,
	})
	_confirm.visible = _phase == Phase.RELICS and not _arranging
	_confirm.disabled = _reserved.is_empty()
	_initiative_label.visible = _confirm.visible
	if _initiative_label.visible:
		# 표시와 실제 전투가 같은 행동 순서 계산을 쓴다.
		var player_first: bool = _get_turn_actions()[0].enemy == null and not _player_statuses.blocks_attack()
		_initiative_label.text = "선공 · 플레이어" if player_first else "선공 · 적"
		if _player_statuses.blocks_attack():
			_initiative_label.text = "이번 턴 행동 불가" if _player_statuses.blocks_action() else "이번 턴 공격 불가"
		_initiative_label.add_theme_color_override("font_color", Color("#ffe4a5") if player_first else Color("#ffb6a2"))
		if _bag_open:
			_initiative_label.text += "    /    좌클릭 예약     우클릭 취소     첫 줄은 빠른 사용 칸"
	elif _phase == Phase.ATTACK and _bag_open:
		_initiative_label.show()
		_initiative_label.text = "이번 턴의 유물 사용을 마쳤습니다. 가방을 닫고 행동을 고르세요."
	_refresh_character_hud()
	_refresh_buff_icons()
	var remaining := maxi(0, _heavy_ready_turn - _turn)
	_cooldown.text = str(remaining)
	_cooldown.visible = remaining > 0
	_heavy_button.disabled = not _action_ready(&"heavy")
	_ultimate_button.disabled = not _action_ready(&"ultimate")
	_update_target_panel()


func _prepare_experience_hud() -> void:
	_experience_hud = Control.new()
	_experience_hud.name = "PlayerExperience"
	_experience_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_experience_hud)
	_place(_experience_hud, 326, 23, 500, 56)

	_experience_label = _add_label(_experience_hud, "", Rect2(0, 0, 500, 22), 16, Color("#dcf5ff"))
	_experience_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_experience_label.add_theme_constant_override("outline_size", 5)

	# 같은 원본에서 테두리와 파란 채움 영역을 따로 사용한다.
	var frame_texture := AtlasTexture.new()
	frame_texture.atlas = EXPERIENCE_ART
	frame_texture.region = EXPERIENCE_FRAME_REGION
	frame_texture.filter_clip = true
	var frame := TextureRect.new()
	frame.texture = frame_texture
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_experience_hud.add_child(frame)
	_place(frame, 0, 28, 500, 20)

	var fill_texture := AtlasTexture.new()
	fill_texture.atlas = EXPERIENCE_ART
	fill_texture.region = EXPERIENCE_FILL_REGION
	fill_texture.filter_clip = true
	_experience_bar = TextureProgressBar.new()
	_experience_bar.texture_under = fill_texture
	_experience_bar.tint_under = Color("#2b3b54")
	_experience_bar.texture_progress = fill_texture
	_experience_bar.nine_patch_stretch = true
	_experience_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_experience_hud.add_child(_experience_bar)
	var art_scale := frame.size / EXPERIENCE_FRAME_REGION.size
	_experience_bar.position = frame.position + ((EXPERIENCE_FILL_REGION.position - EXPERIENCE_FRAME_REGION.position) * art_scale).round()
	_experience_bar.size = (EXPERIENCE_FILL_REGION.size * art_scale).round()
	_refresh_experience_hud()
	_experience_hud.hide()


func _refresh_experience_hud() -> void:
	var required := _player.experience_to_level_up()
	_experience_bar.max_value = required
	_experience_bar.value = _player.experience
	_experience_label.text = "Lv. %d   경험치 %d / %d" % [_player.level, _player.experience, required]


func _prepare_ui() -> void:
	var battle: Control = $BattleUI
	battle.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_place(battle, 0, 0, 1152, 648)
	_place(_top, 0, 0, 1152, 510)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font = UI_FONT
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", Color("#f0e8dc"))
	theme.set_color("font_color", "Button", Color("#f2ead9"))
	theme.set_color("font_hover_color", "Button", Color("#fff3d1"))
	theme.set_color("font_disabled_color", "Button", Color("#adbac6"))
	theme.set_stylebox("normal", "Button", _choice_button_style(Color.WHITE))
	theme.set_stylebox("hover", "Button", _choice_button_style(Color(1.16, 1.16, 1.02, 1.0)))
	theme.set_stylebox("pressed", "Button", _choice_button_style(Color("#c6bc8e")))
	theme.set_stylebox("hover_pressed", "Button", theme.get_stylebox("pressed", "Button"))
	theme.set_stylebox("disabled", "Button", _choice_button_style(Color(0.75, 0.75, 0.69, 0.65)))
	var focus_ring := _rounded_surface("#00000000", "#f1d48a", 12)
	focus_ring.draw_center = false
	focus_ring.set_expand_margin_all(2)
	theme.set_stylebox("focus", "Button", focus_ring)
	theme.set_stylebox("background", "ProgressBar", _surface("#392522", "#d6a362", 2))
	theme.set_stylebox("fill", "ProgressBar", _surface("#bc4f3d", "#ff9962", 2))

	battle.theme = theme
	_damage_layer = Control.new()
	_damage_layer.name = "DamageNumbers"
	_damage_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_layer.z_index = 2
	battle.add_child(_damage_layer)
	_place(_damage_layer, 0, 0, 1152, 648)
	_relic_vfx = RelicVfx.new()
	_relic_vfx.name = "RelicVfx"
	_relic_vfx.z_index = 1
	battle.add_child(_relic_vfx)

	_backdrop = TextureRect.new()
	_backdrop.texture = preload("res://art/ATUS_plains_combat.png")
	_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	move_child(_backdrop, 0)
	_place(_backdrop, 0, 0, 1152, 648)
	# 전투에서만 움직이는 배경을 표시하고, 장식은 그 앞에 그린다.
	_moving_plains = preload("res://PlainsMotion/Plains.tscn").instantiate() as Control
	_moving_plains.hide()
	_backdrop.add_child(_moving_plains)
	_moving_plains.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# 양쪽 끝의 풀밭에 장식을 둬서 캐릭터와 적을 누르는 영역을 비워 둔다.
	var scenery_rng := RandomNumberGenerator.new()
	scenery_rng.randomize()
	var plant_points := [Vector2(66, 379), Vector2(159, 412), Vector2(1095, 374), Vector2(1025, 425)]
	for index in plant_points.size():
		var is_tree := index % 2 == 0
		var plants := FIELD_TREES if is_tree else FIELD_FLOWERS
		var plant := plants[scenery_rng.randi_range(0, plants.size() - 1)].instantiate() as Sprite2D
		_backdrop.add_child(plant)
		plant.scale = Vector2.ONE * (3.5 if is_tree else 4.8)
		plant.position = plant_points[index] + Vector2(scenery_rng.randi_range(-12, 12), scenery_rng.randi_range(-8, 8))

	var old_enemy := _top.get_node("EnemySlot")
	old_enemy.queue_free()
	_enemy_row = HBoxContainer.new()
	_enemy_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_enemy_row.add_theme_constant_override("separation", 2)
	_enemy_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_enemy_row)
	_place(_enemy_row, ENEMY_ROW_AREA.position.x, ENEMY_ROW_AREA.position.y, ENEMY_ROW_AREA.size.x, ENEMY_ROW_AREA.size.y)

	_place(_player_status, 36, 23, 256, 57)
	_place(_hp_label, 0, 0, 256, 22)
	_hp_label.text = "플레이어 HP"
	_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_label.add_theme_constant_override("outline_size", 5)
	_hp_bar = PLAYER_HP_SCENE.instantiate() as CombatHpBar
	_replace_hud_control(_player_status.get_node("PlayerHPBar"), _hp_bar)
	_place(_hp_bar, 0, 25, 256, 32)
	_prepare_experience_hud()

	_place(_attack_menu, 163, 514, 136, 84)
	_attack_menu.add_theme_constant_override("separation", 8)
	_heavy_button = HEAVY_BUTTON_SCENE.instantiate() as TextureButton
	_ultimate_button = ULTIMATE_BUTTON_SCENE.instantiate() as TextureButton

	# 예시 씬의 단축키를 비워 기존 E/R 입력 처리와 한 번만 연결한다.
	_heavy_button.shortcut = null
	_ultimate_button.shortcut = null
	_heavy_button.tooltip_text = "강공격 [E]   두 적에게 물리 공격력의 130% 피해. 처치하면 즉시 재사용 가능."
	_ultimate_button.tooltip_text = "운명 파동 [R]   전투당 한 번, 모든 적에게 물리 공격력과 원소 합계의 25%를 합한 위력으로 공격."
	var old_heavy := _attack_menu.get_node("HeavyAttackButton")
	_cooldown.reparent(_heavy_button, false)
	_replace_hud_control(old_heavy, _heavy_button)
	_replace_hud_control(_attack_menu.get_node("UltimateAttackButton"), _ultimate_button)
	_place(_cooldown, 39, 1, 20, 22)
	_cooldown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cooldown.add_theme_color_override("font_color", GOLD)
	_cooldown.add_theme_constant_override("outline_size", 5)
	_enemy_label.hide()
	_place(_enemy_label, 860, 21, 256, 24)
	_enemy_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enemy_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_enemy_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_label.add_theme_constant_override("outline_size", 5)
	_target_hp = ENEMY_HP_SCENE.instantiate() as CombatHpBar
	_replace_hud_control(_top.get_node("SelectedEnemyHpBar"), _target_hp)
	_place(_target_hp, 860, 48, 256, 32)
	_target_status_row = BattleStatuses.create_row(_top, "TargetStatuses", 2)
	_place(_target_status_row, 860, 82, 256, 18)
	var enemy_hp_text := _target_hp.get_node("HPText") as Label
	enemy_hp_text.add_theme_font_override("font", UI_FONT)
	enemy_hp_text.add_theme_font_size_override("font_size", 14)
	var player_hp_text := _hp_bar.get_node("HPText") as Label
	player_hp_text.add_theme_font_override("font", UI_FONT)

	_buff_grid = Control.new()
	_buff_grid.name = "BattleBuffs"
	_buff_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battle.add_child(_buff_grid)
	_place(_buff_grid, 36, 181, 176, 455)

	_buff_tooltip = _add_surface(battle, Rect2(0, 0, 330, 96))
	_buff_tooltip.name = "BuffTooltip"
	_buff_tooltip.z_index = 4
	_buff_tooltip.hide()
	_buff_tooltip_text = _add_label(_buff_tooltip, "", Rect2(14, 13, 302, 70), 16, Color("#fff0d0"))
	_buff_tooltip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_buff_tooltip_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	# 여닫는 동안 가방과 모든 슬롯이 함께 움직인다.
	var bag_size := Vector2(700, 368)
	var bag_x := (1152.0 - bag_size.x) * 0.5
	_inventory_closed = Vector2(bag_x, 655)
	_inventory_prepare = Vector2(bag_x, (648.0 - bag_size.y) * 0.5 - 24.0)
	_drawer_target = _inventory_closed
	_place(_bottom, bag_x, _inventory_closed.y, bag_size.x, bag_size.y + 24.0)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom.z_index = 3
	_place(_panel, 0, 24, bag_size.x, bag_size.y)
	_panel.add_theme_stylebox_override("panel", _leather_frame())
	_handle.text = ""
	_handle.hide()
	_handle.tooltip_text = "좌클릭: 사용 예약 · 우클릭: 1회 취소\n연속 사용 유물은 좌클릭할 때마다 1회 추가"
	_handle.focus_mode = Control.FOCUS_NONE
	var grip := StyleBoxTexture.new()
	grip.texture = preload("res://ATUS_Final_Assets/assets/ui/inventory/handle.png")
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		_handle.add_theme_stylebox_override(state, grip)
	_place(_handle, 302, 0, 96, 24)
	_place(_confirm, 253, 311, 194, 40)
	_confirm.focus_mode = Control.FOCUS_NONE
	_confirm.add_theme_font_size_override("font_size", 18)
	_confirm.add_theme_color_override("font_color", Color("#fff0c4"))
	_event_bag_cancel = Button.new()
	_event_bag_cancel.text = "건너뛰기"
	_event_bag_cancel.focus_mode = Control.FOCUS_NONE
	_event_bag_cancel.pressed.connect(_cancel_event_bag)
	_panel.add_child(_event_bag_cancel)
	_place(_event_bag_cancel, 450, 311, 95, 40)
	_event_bag_cancel.hide()
	_bag_close = UI.button(_panel,"닫기  Esc",Rect2(557,311,112,40),_close_bag,false,15)
	var scroller := _panel.get_node("ScrollContainer") as ScrollContainer
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_place(scroller, 33, 42, 634, 258)
	_relic_grid.add_theme_constant_override("h_separation", 22)
	_relic_grid.add_theme_constant_override("v_separation", 6)
	_initiative_label = _add_label(_panel, "", Rect2(33, 13, 632, 24), 17, GOLD)
	_arrange_hint = _add_label(_panel, "유물 선택 → 옮길 칸 선택    [I] 닫기", Rect2(33, 13, 600, 24), 17, GOLD)
	_arrange_hint.hide()
	_bottom.theme = theme

	_relic_popup = _add_surface(battle, Rect2(0, 0, 390, 60))
	_relic_popup.name = "RelicTooltip"
	_relic_popup.z_index = 4
	_relic_popup.theme = theme
	_relic_popup.hide()
	_relic_popup_labels = _create_relic_detail(_relic_popup)

	_modal = ColorRect.new()
	_modal.z_index = 5
	_modal.color = Color(0.02, 0.033, 0.06, 0.83)
	battle.add_child(_modal)
	_place(_modal, 0, 0, 1152, 648)
	_modal.hide()
	_modal_frame = _add_surface(_modal, Rect2(303, 82, 546, 484))
	_modal_content = VBoxContainer.new()
	_modal_content.add_theme_constant_override("separation", 8)
	_modal_frame.add_child(_modal_content)
	_place(_modal_content, 31, 30, 484, 424)
	_prepare_reward_overlay(battle)
	_training_controls = HBoxContainer.new()
	battle.add_child(_training_controls)
	_training_controls.alignment = BoxContainer.ALIGNMENT_END
	_training_controls.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_place(_training_controls, 460, 108, 654, 35)
	var training_actions := {"I · 유물 정리": _toggle_relic_arrangement, "유물 가져오기": _open_training_relics, "허수아비 설정": _open_training_dummy_settings, "방해효과": _open_training_statuses, "각인": _open_training_imprints, "메뉴": _leave_training}
	for action in training_actions:
		var button := Button.new()
		button.text = action
		button.pressed.connect(training_actions[action])
		_training_controls.add_child(button)
	_training_controls.hide()
	_prepare_character_hud(battle)
	battle.resized.connect(_layout_buff_icons)
	_backdrop.resized.connect(_position_event_prop)


func _prepare_character_hud(battle: Control) -> void:
	_stats_panel = _add_surface(battle, Rect2(24, 178, 194, 398))
	_stats_panel.name = "CharacterStats"
	_stats_panel.z_index = 2
	_stats_panel.add_theme_stylebox_override("panel", _surface("#281e19", "#c19760", 2))
	_stats_panel.hide()
	_add_label(_stats_panel, "캐릭터 능력치", Rect2(12, 10, 170, 28), 19, GOLD)
	var names := [
		"현재 / 최대 체력", "고정 방어력", "비율 방어력", "원소 내성",
		"물리 공격력", "불 공격력", "물 공격력", "번개 공격력", "얼음 공격력", "고정 피해",
		"기본 속도", "추가 속도", "치명타 확률", "치명타 피해",
	]
	var row_y := 40.0
	for index in names.size():
		if index in [4, 10]:
			row_y += 8.0
		var name_label := _add_label(_stats_panel, names[index], Rect2(12, row_y, 106, 23), 14, Color("#dfc7aa"))
		name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var value_row := HBoxContainer.new()
		value_row.alignment = BoxContainer.ALIGNMENT_END
		value_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		value_row.add_theme_constant_override("separation", 5)
		_stats_panel.add_child(value_row)
		_place(value_row, 118, row_y, 64, 23)
		var value := _add_label(value_row, "", Rect2(), 14, Color("#fff0cc"))
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_stat_values.append(value)
		if index in PREVIEW_STAT_ROWS:
			var preview := _add_label(value_row, "", Rect2(), 14, Color("#a8ed78"))
			preview.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			preview.hide()
			_stat_previews[index] = preview
		row_y += 24.0

	_prepare_fragment_collection(battle.theme)


func _prepare_fragment_collection(hud_theme: Theme) -> void:
	_fragment_overlay = ColorRect.new()
	_fragment_overlay.name = "DestinyFragmentCollection"
	_fragment_overlay.color = Color(0.025, 0.02, 0.04, 0.72)
	_fragment_overlay.theme = hud_theme
	_fragment_overlay.z_index = 7
	_fragment_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_fragment_overlay.mouse_force_pass_scroll_events = false
	add_child(_fragment_overlay)
	_place(_fragment_overlay, 0, 0, 1152, 648)

	_fragment_star = DestinyFragmentStar.new()
	_fragment_star.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fragment_star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fragment_overlay.add_child(_fragment_star)
	_place(_fragment_star, 212, 189, 270, 270)
	var board := UI.panel(_fragment_overlay,Rect2(135,64,882,520),UI.DARK,UI.LINE,true)
	_fragment_overlay.move_child(board,0)
	UI.center(board,"운명의 별",Rect2(45,24,790,40),28,UI.GOLD)
	UI.center(board,"서로 다른 조각을 모아 별을 완성하세요.",Rect2(35,70,812,32),16,UI.MUTED)
	var list := UI.label(board,"",Rect2(416,128,438,267),16,UI.PAPER)
	list.name = "ShardList"
	list.add_theme_constant_override("line_spacing",5)
	var perks := UI.center(board,"",Rect2(20,402,842,33),16,UI.MINT)
	perks.name = "Perks"
	UI.button(board,"닫기   V",Rect2(339,452,204,40),_toggle_fragment_collection)
	_refresh_fragment_collection()
	_fragment_overlay.hide()


func _refresh_fragment_collection() -> void:
	var icons: Array[Texture2D] = []
	for id in _star_fragment_ids:
		icons.append(DestinyFragments.ITEMS[id].icon)
	_fragment_star.fragment_icons = icons
	var lines := PackedStringArray()
	for id in _fragments:
		lines.append("%s  ×%d     %s" % [DestinyFragments.ITEMS[id].name,_fragments[id],DestinyFragments.bonus_text(id,_fragments[id])])
	_fragment_overlay.find_child("ShardList",true,false).text = "\n".join(lines) if lines.size() else "아직 모은 운명 조각이 없습니다."
	_fragment_overlay.find_child("Perks",true,false).text = "%d / 5     ·     %s 3종  최대 체력 +5      %s 5종  파동 위력 +6" % [icons.size(),"◆" if icons.size() >= 3 else "◇","◆" if icons.size() >= 5 else "◇"]


func _can_open_fragment_collection() -> bool:
	return _phase in [Phase.MAP, Phase.RELICS, Phase.ATTACK] and not (
		_modal.visible or _reward_overlay.visible or _arranging or _map._travel_tween or _journal.visible or _bag_open
	)


func _toggle_fragment_collection() -> void:
	if _fragment_overlay.visible:
		_fragment_overlay.hide()
	elif _can_open_fragment_collection():
		_fragment_overlay.show()


func _toggle_stats_panel() -> void:
	if _phase not in [Phase.RELICS,Phase.ATTACK, Phase.RESOLVE]:
		return
	_stats_panel.visible = not _stats_panel.visible
	_buff_tooltip.hide()
	_refresh_character_hud()
	_refresh_buff_icons()


func _refresh_character_hud() -> void:
	if _fragment_overlay.visible and not _can_open_fragment_collection():
		_fragment_overlay.hide()
	var combat := _phase in [Phase.RELICS, Phase.ATTACK, Phase.RESOLVE]
	if not combat:
		_stats_panel.hide()
	if not _stats_panel.visible:
		return
	var values := [
		"%d / %d" % [_player.hp, _player.max_hp],
		str(_player_statuses.flat_defense(_player.defense)), "%s%%" % str(snappedf(_player.defense_rate * 100.0, 0.01)),
		str(_elemental_resistance()), str(_attack_power(&"physical_attack") + _physical_bonus()),
		str(_attack_power(&"fire_attack")), str(_attack_power(&"water_attack")), str(_attack_power(&"lightning_attack")),
		str(_attack_power(&"ice_attack")), str(_fixed_damage()), str(_player.speed), str(_additional_speed()),
		"%d%%" % _critical_chance(), "+%d%%" % _critical_damage(),
	]
	for index in values.size():
		_stat_values[index].text = values[index]
	var increases := {
		STAT_ELEMENTAL_RESISTANCE: _elemental_resistance(true) - _elemental_resistance(),
		STAT_PHYSICAL_ATTACK: _physical_bonus(true) - _physical_bonus(),
		STAT_FIXED_DAMAGE: _fixed_damage(true) - _fixed_damage(),
		STAT_ADDITIONAL_SPEED: _additional_speed(true) - _additional_speed(),
	}
	for index in _stat_previews:
		var increase: int = increases[index]
		var preview := _stat_previews[index]
		preview.text = "+%d" % increase if increase > 0 else ""
		preview.visible = increase > 0


func _refresh_buff_icons() -> void:
	var entries: Array[Dictionary] = []
	var in_battle := _phase in [Phase.RELICS, Phase.ATTACK, Phase.RESOLVE]
	_buff_grid.visible = in_battle and not _stats_panel.visible
	if in_battle:
		for id in BattleStatuses.EFFECTS:
			if _player_statuses.active.has(id):
				var effect: Array = BattleStatuses.EFFECTS[id]
				entries.append({"status": effect[1], "color": effect[2],
					"text": "%s · %d중첩\n%s" % [effect[0], _player_statuses.stack_count(id), effect[3]], "turns": _player_statuses.remaining(id, _turn)})
		if _revice_imprinted:
			var revice: Dictionary = RelicCatalog.ITEMS[&"spirit_revice"]
			entries.append({"icon": revice.icon, "text": revice.detail, "turns": 0})
		if _golem_imprinted:
			var golem: Dictionary = RelicCatalog.ITEMS[GOLEM]
			entries.append({"icon": golem.icon, "text": golem.effect, "turns": 0})
		if _medal_imprinted:
			var medal: Dictionary = RelicCatalog.ITEMS[&"medal_of_honor"]
			entries.append({"icon": medal.icon, "text": medal.detail, "turns": 0})
		if _has_victory_synergy():
			var description := "승리의 시대 활성화\n획득 경험치 ×1.5 · 레벨업 시 최대 체력 10% 추가 회복"
			entries.append({"icon": RelicCatalog.ITEMS[&"medal_of_honor"].icon, "text": description, "turns": 0, "synergy": true})
		if _has_factory_synergy():
			var description := "기계공장 활성화\n다른 계열의 유물도 연계할 수 있고 기계 집게 손을 직접 사용할 수 있다."
			entries.append({"icon": RelicCatalog.ITEMS[BELT].icon, "text": description, "turns": 0, "synergy": true})
		if _has_crusade_synergy():
			var description := "성전 활성화\n적에게 부여하는 방해 효과 중첩 +1"
			entries.append({"icon": RelicCatalog.ITEMS[&"golden_cross"].icon, "text": description, "turns": 0, "synergy": true})
		if _has_jewelry_synergy():
			var description := "세인트 보석가게 활성화\n모든 공격력 +%d" % RelicCatalog.JEWELRY_SYNERGY_ATTACK
			entries.append({"icon": RelicCatalog.ITEMS[RelicCatalog.IMPERIAL_CROWN].icon, "text": description, "turns": 0, "synergy": true})
		if _has_science_synergy():
			var description := "영과 과학 활성화\n치명타 확률 +%d%% · 치명타 피해 +%d%%\n고정피해 +%d" % [
				_synergy_bonus(RelicCatalog.SYNERGY_CRIT, _synergy_crit_count),
				_synergy_bonus(RelicCatalog.SYNERGY_CRIT_DAMAGE, _synergy_crit_count),
				_synergy_bonus(RelicCatalog.SYNERGY_FIXED, _synergy_fixed_count),
			]
			entries.append({"icon": RelicCatalog.ITEMS[&"gear"].icon, "text": description, "turns": 0, "synergy": true})
		if _in_reverse_world or _can_revive_in_reverse_world():
			var description := "이번 여정은 역전세계에서 계속된다." if _in_reverse_world else "사망 시 역전세계에서 체력을 모두 회복하고 부활한다. 전투 승리 후 마지막으로 방문한 세계의 흠으로 돌아간다."
			entries.append({"icon": RelicCatalog.ITEMS[&"spirit_revice"].icon, "text": description, "turns": 0, "synergy": true})
		for id in _active_relics:
			if id in [&"wind", &"leaf", &"luxury_umbrella"]:
				continue
			var item: Dictionary = RelicCatalog.ITEMS[id]
			entries.append({"icon": item.icon, "text": _buff_text(id, item.effect), "turns": 1})
		if _tea_speed > 0:
			entries.append({"icon": RelicCatalog.ITEMS[&"leaf"].icon, "text": "추가 속도 +%d" % _tea_speed, "turns": 1})
		if _next_tea_speed > 0:
			entries.append({"icon": RelicCatalog.ITEMS[&"leaf"].icon, "text": "다음 턴 추가 속도 +%d" % _next_tea_speed, "turns": 2})
		if _guard_points > 0:
			entries.append({"icon": RelicCatalog.ITEMS[&"sand"].icon, "text": "보호막 %d" % _guard_points, "turns": 1})
		if _water_guard_points > 0:
			entries.append({"icon": RelicCatalog.ITEMS[&"luxury_umbrella"].icon, "text": "물 원소 보호막 %d" % _water_guard_points, "turns": 0})

	if entries == _buff_state:
		return
	_buff_state = entries
	_buff_tooltip.hide()
	for child in _buff_grid.get_children():
		_buff_grid.remove_child(child)
		child.queue_free()
	for entry in entries:
		var chip := _add_surface(_buff_grid, Rect2(0, 0, BUFF_SIZE, BUFF_SIZE))
		var synergy: bool = entry.get("synergy", false)
		chip.add_theme_stylebox_override("panel", _surface("#2b3425" if synergy else "#34231c", "#a8ed78" if synergy else "#c18b54", 2))
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.mouse_entered.connect(_show_buff_tooltip.bind(chip, entry.text))
		chip.mouse_exited.connect(_buff_tooltip.hide)
		if entry.has("status"):
			chip.add_theme_stylebox_override("panel", _surface("#292331", entry.color, 2))
			var mark := _add_label(chip, entry.status, Rect2(0, 0, BUFF_SIZE, BUFF_SIZE), 19, Color(entry.color))
			mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			_add_relic_icon(chip, entry.icon, Rect2(3, 3, 30, 30))
		if entry.turns > 0:
			var time := _add_label(chip, str(entry.turns), Rect2(19, 18, 14, 15), 13, Color.WHITE)
			time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			time.add_theme_constant_override("outline_size", 5)

	_layout_buff_icons()


func _layout_buff_icons() -> void:
	# 왼쪽 열을 아래로 채우고, 화면 끝에 닿으면 다음 열의 위에서 다시 시작한다.
	var step := BUFF_SIZE + BUFF_GAP
	var room := 430.0 - _buff_grid.position.y - BUFF_GAP
	var rows := maxi(1, floori((room + BUFF_GAP) / step))
	for index in _buff_grid.get_child_count():
		var chip := _buff_grid.get_child(index) as Control
		chip.position = Vector2(floori(float(index) / rows) * step, (index % rows) * step)


func _show_buff_tooltip(chip: Control, description: String) -> void:
	_buff_tooltip_text.text = description
	_buff_tooltip.position = Vector2(chip.global_position.x + BUFF_SIZE + 8, minf(chip.global_position.y, _battle_ui.size.y - _buff_tooltip.size.y - 8))
	_buff_tooltip.show()


func _buff_text(id: StringName, effect: String) -> String:
	match id:
		&"bag": return "원소 내성 +%d" % (5 * _active_count(id))
		&"sword": return "고정피해 +%d · 환영검" % _active_count(id)
		&"soul": return "혼 측정기 · 물리 공격력 +%d" % (_turn_kills * _active_count(id) * RelicCatalog.SOUL_ATTACK_PER_KILL)
		&"shaft": return "강화 축 · 물리 공격력 +%d" % int(_active_count(id) * _attack_power(&"physical_attack") * RelicCatalog.SHAFT_ATTACK_RATIO)
		&"bomb": return "공격 시 폭발탄 ×%d" % _active_count(id)
		&"reverse_wooden_coffin": return "다음 턴 받을 피해 %d" % _coffin_damage
	return effect


func _add_relic_icon(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = texture
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(icon)
	_place(icon, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	return icon


func _prepare_reward_overlay(battle: Control) -> void:
	# 필드만 어둡게 해 유물과 글씨의 대비를 높인다.
	_reward_overlay = ColorRect.new()
	_reward_overlay.name = "RelicReward"
	_reward_overlay.color = Color(0.035, 0.06, 0.122, 0.82)
	_reward_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_reward_overlay.mouse_force_pass_scroll_events = false
	_reward_overlay.z_index = 6
	battle.add_child(_reward_overlay)
	_place(_reward_overlay, 0, 0, 1152, 648)
	_reward_overlay.hide()
	_reward_title = _add_label(_reward_overlay, "", Rect2(100, 48, 952, 46), 30, GOLD)
	_reward_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reward_title.add_theme_color_override("font_outline_color", Color("#242019"))
	_reward_title.add_theme_constant_override("outline_size", 4)
	_reward_cards = HBoxContainer.new()
	_reward_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_reward_cards.add_theme_constant_override("separation", 18)
	_reward_overlay.add_child(_reward_cards)
	_place(_reward_cards, 200, 143, 752, 166)
	_reward_subhead = UI.center(_reward_overlay,"",Rect2(126,94,900,32),16,UI.MUTED)
	_reward_reroll = UI.button(_reward_overlay, "", Rect2(444,566,264,39),_reroll_reward)
	_reward_detail = _add_surface(_reward_overlay, Rect2(147, 329, 858, 60))
	_reward_labels = _create_relic_detail(_reward_detail)
	_reward_confirm = Button.new()
	_reward_confirm.focus_mode = Control.FOCUS_NONE
	_reward_confirm.text = "선택 확정"
	_reward_confirm.pressed.connect(_confirm_reward)
	_reward_overlay.add_child(_reward_confirm)
	_place(_reward_confirm, 470, 456, 172, 38)
	_reward_cancel = Button.new()
	_reward_cancel.focus_mode = Control.FOCUS_NONE
	_reward_cancel.text = "받지 않고 나가기"
	_reward_cancel.pressed.connect(_cancel_event_reward)
	_reward_overlay.add_child(_reward_cancel)
	_place(_reward_cancel, 654, 456, 152, 38)


func _create_relic_detail(panel: Panel) -> Array[Label]:
	var labels: Array[Label] = []
	var sizes := [18, 14, 14, 15, 15]
	var colors := ["#ffe3a0", "#abb0b6", "#90d8ff", "#fff0d0", "#b7b5b1"]
	for index in sizes.size():
		labels.append(_add_label(panel, "", Rect2(14, 14, 20, 20), sizes[index], Color(colors[index])))
	labels[0].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for index in range(2, labels.size()):
		labels[index].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return labels


func _fill_relic_detail(panel: Panel, labels: Array[Label], id: StringName, charges: int = -1) -> void:
	var item: Dictionary = RelicCatalog.ITEMS[id]
	labels[0].text = item.name
	labels[1].text = RelicCatalog.REVERSE_SYNERGY_NAME if RelicCatalog.is_reverse(id) else RelicCatalog.SYNERGY_NAME
	if id in RelicCatalog.FACTORY_RELICS:
		var synergy := "활성" if _has_factory_synergy() else "%d종 소지" % RelicCatalog.FACTORY_SYNERGY_COUNT
		labels[1].text = "%s · %s" % [RelicCatalog.FACTORY_SYNERGY_NAME, synergy]
	if RelicCatalog.is_jewelry(id):
		var synergy := "활성" if _has_jewelry_synergy() else "%d종 소지 시" % RelicCatalog.JEWELRY_SYNERGY_COUNT
		labels[1].text = "%s · %s" % [RelicCatalog.JEWELRY_SYNERGY_NAME, synergy]
	if id in RelicCatalog.CRUSADE_RELICS:
		var synergy := "활성" if _has_crusade_synergy() else "%d종 소지 시" % RelicCatalog.CRUSADE_SYNERGY_COUNT
		labels[1].text = "%s · %s" % [RelicCatalog.CRUSADE_SYNERGY_NAME, synergy]
	if id in RelicCatalog.VICTORY_RELICS:
		var synergy := "활성" if _has_victory_synergy() else "%d종 소지 시" % RelicCatalog.VICTORY_SYNERGY_COUNT
		labels[1].text = "%s · %s" % [RelicCatalog.VICTORY_SYNERGY_NAME, synergy]
	var tags: String = item.tags
	if id == CLAW and _has_factory_synergy():
		tags = tags.trim_prefix("조건부 자동사용 · ")
	labels[2].text = "%s   |   %s" % ["충전 %d/%d" % [charges, _relic_charge_limit(id)] if charges >= 0 else "최대 충전 %d" % item.max, tags]
	labels[3].text = item.detail
	labels[4].text = item.lore
	var x := RELIC_DETAIL_PADDING
	var width := panel.size.x - x * 2.0
	labels[1].reset_size()
	var name_width := width - labels[1].size.x - 12.0
	var y := _place_detail_line(labels[0], x, 19.0, name_width)
	labels[1].position = Vector2(x + width - labels[1].size.x, 22.0)
	for index in range(2, labels.size()):
		y = _place_detail_line(labels[index], x, y + RELIC_DETAIL_GAP, width)
	panel.size.y = y + 20.0


func _place_detail_line(label: Label, x: float, y: float, width: float) -> float:
	label.position = Vector2(x, y)
	label.size = Vector2(width, 0)
	label.size.y = label.get_line_height() * label.get_line_count()
	return y + label.size.y


func _set_reward_message(message: String) -> void:
	for label in _reward_labels:
		label.text = ""
	var effect := _reward_labels[3]
	effect.text = message
	var x := RELIC_DETAIL_PADDING
	_reward_detail.size.y = _place_detail_line(effect, x, 20.0, _reward_detail.size.x - x * 2.0) + 20.0
	_position_reward_confirm()


func _position_reward_confirm() -> void:
	_reward_detail.position.y = 325.0
	var y := maxf(492.0, _reward_detail.position.y + _reward_detail.size.y + 7.0)
	var width := _reward_confirm.size.x
	if _reward_cancel.visible:
		width += 12.0 + _reward_cancel.size.x
	_reward_confirm.position = Vector2((_reward_overlay.size.x - width)*0.5, y)
	_reward_cancel.position = _reward_confirm.position + Vector2(_reward_confirm.size.x + 12.0,0)
	_reward_reroll.position.y = y+50


func _can_offer_relic(id: StringName) -> bool:
	return id != RelicCatalog.IMPERIAL_CROWN or _has_jewelry_synergy()


func _seed_relic_weight(id: StringName) -> int:
	var group := RelicCatalog.synergy_group(id)
	var weight := 1
	for owned in _owned_relics:
		if RelicCatalog.synergy_group(owned) == group:
			weight += 1
	return weight


func _pick_reward_relic(candidates: Array[StringName], weighted: bool) -> StringName:
	if not weighted:
		return candidates.pick_random()
	var total := 0
	for id in candidates:
		total += _seed_relic_weight(id)
	var ticket := randi_range(1, total)
	for id in candidates:
		ticket -= _seed_relic_weight(id)
		if ticket <= 0:
			return id
	return candidates.back()


func _show_relic_reward(title: String, option_count: int, next: Callable, scar_reward := false, starter_reward := false) -> void:
	_reward_source = title
	_reward_scar = scar_reward
	_reward_starter = starter_reward
	var candidates: Array = _starter_relics() if starter_reward else RelicCatalog.ITEMS.keys()
	var options: Array[StringName] = []
	for id in candidates:
		if _owned_relics.has(id) or not _can_offer_relic(id):
			continue
		if scar_reward:
			if id not in RelicCatalog.SCAR_RELICS:
				continue
		elif RelicCatalog.is_reverse(id):
			if id != &"reverse_key" or not _owned_relics.has(&"reverse_lock"):
				continue
		options.append(id)
	var chosen: Array[StringName] = []
	var fragments: Array = DestinyFragments.ITEMS.keys()
	var weighted := title == "세계수 씨앗" or title.begins_with("레벨")
	if scar_reward and REVERSE_LOCK in _owned_relics and REVERSE_KEY not in _owned_relics:
		options.append(REVERSE_KEY)
	if not starter_reward and REVERSE_LOCK in _owned_relics and REVERSE_KEY in options:
		chosen.append(REVERSE_KEY)
		options.erase(REVERSE_KEY)
	for index in range(chosen.size(),option_count):
		if not starter_reward and not scar_reward and index > 0 and randf() < DestinyFragments.REWARD_OPTION_CHANCE and not fragments.is_empty():
			var fragment: StringName = fragments.pick_random()
			chosen.append(fragment)
			fragments.erase(fragment)
		elif not options.is_empty():
			var relic := _pick_reward_relic(options, weighted)
			chosen.append(relic)
			options.erase(relic)
	if chosen.is_empty():
		_reward_overlay.hide()
		next.call()
		return
	_show_item_reward(title, chosen, next, RewardKind.RELIC)


func _reroll_reward() -> void:
	if _run.rerolls <= 0 or not _reward_overlay.visible or _reward_kind != RewardKind.RELIC or _reward_scar:
		return
	_run.rerolls -= 1
	_music.cue(&"open")
	_show_relic_reward(_reward_source,3,_reward_next,false,_reward_starter)


func _show_item_reward(title: String, options: Array[StringName], next: Callable, kind: RewardKind) -> void:
	_phase = Phase.CHOICE
	_refresh_ui()
	_hide_relic_popup()
	_modal.hide()
	if _reward_tween:
		_reward_tween.kill()
	for tween in _reward_hover_tweens.values():
		tween.kill()
	_reward_hover_tweens.clear()
	for child in _reward_cards.get_children():
		_reward_cards.remove_child(child)
		child.queue_free()
	_reward_ids.assign(options)
	_reward_kind = kind
	_reward_title.text = title
	_reward_cancel.visible = kind == RewardKind.RELIC and is_instance_valid(_event_prop)
	_selected_reward = &""
	_reward_confirm.text = "선택 확정   Enter"
	_reward_confirm.disabled = true
	_reward_next = next
	_reward_reroll.visible = kind == RewardKind.RELIC and not _reward_scar
	_reward_reroll.disabled = _run.rerolls == 0
	_reward_reroll.text = "다시 뽑기  ·  %d회 남음   [Tab]" % _run.rerolls
	if kind == RewardKind.RELIC:
		_reward_subhead.text = "하나를 선택하세요. 같은 계열의 유물을 모으면 시너지가 생깁니다."
	else:
		_reward_subhead.text = "서로 다른 조각 3개로 최대 체력 +5   /   5개로 운명 파동 위력 +6"
	_music.cue(&"open")
	_show_reward_detail(_reward_ids[0])
	_reward_overlay.show()
	_reward_tween = create_tween()
	for id in _reward_ids:
		var is_fragment := DestinyFragments.ITEMS.has(id)
		var item: Dictionary = DestinyFragments.ITEMS[id] if is_fragment else RelicCatalog.ITEMS[id]
		var name_text: String = "%s 운명 조각" % item.name if is_fragment else item.name
		var card := Button.new()
		card.custom_minimum_size = Vector2(235, 166)
		card.focus_mode = Control.FOCUS_NONE
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_reward_cards.add_child(card)
		var id_index := _reward_cards.get_child_count()
		UI.center(card,str(id_index),Rect2(9,9,23,22),15,UI.GOLD)
		var kind_label := DestinyFragments.bonus_text(id) if is_fragment else _synergy_text(id)
		UI.center(card,kind_label,Rect2(7,128,221,26),14,UI.MINT)
		card.add_theme_stylebox_override("normal",UI.skin(Color("#1a263ded"), Color("#53667c"),2,6))
		card.add_theme_stylebox_override("hover",UI.skin(Color("#2b3c53"),UI.GOLD,2,6))
		card.add_theme_stylebox_override("pressed",UI.skin(Color("#443142"),UI.GOLD,3,6))
		card.add_theme_stylebox_override("hover_pressed",card.get_theme_stylebox("pressed"))
		var icon := _add_relic_icon(card, item.icon, Rect2(80, 11, 76, 76))
		icon.pivot_offset = icon.size * 0.5
		var label := _add_label(card, name_text, Rect2(6, 90, 223, 38), 16, Color("#fff0c4"))
		label.add_theme_color_override("font_outline_color", Color("#242019"))
		label.add_theme_constant_override("outline_size", 4)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		card.mouse_entered.connect(_show_reward_detail.bind(id))
		card.focus_entered.connect(_show_reward_detail.bind(id))
		card.mouse_entered.connect(_animate_reward_icon.bind(icon, true))
		card.mouse_exited.connect(_animate_reward_icon.bind(icon, false))
		var refresh_caption := func() -> void: _refresh_reward_caption(card, label)
		card.focus_entered.connect(refresh_caption)
		card.focus_exited.connect(refresh_caption)
		card.toggled.connect(func(_pressed: bool) -> void: refresh_caption.call())
		card.toggle_mode = true
		card.pressed.connect(_toggle_reward.bind(id))
		card.mouse_exited.connect(_restore_selected_reward)
		card.modulate.a = 0.0
		card.disabled = true
		_reward_tween.tween_property(card, "modulate:a", 1.0, 0.08)
		_reward_tween.tween_callback(card.set_disabled.bind(false))


func _synergy_text(id: StringName) -> String:
	var group := RelicCatalog.synergy_group(id)
	var count := 0
	for owned in _owned_relics:
		if RelicCatalog.synergy_group(owned) == group:
			count += 1
	var need := 2 if RelicCatalog.is_reverse(id) else 3
	return "%s  ·  %d/%d" % [group, count, need]


func _restore_selected_reward() -> void:
	if _reward_overlay.visible and not _reward_ids.is_empty():
		_show_reward_detail(_selected_reward if _selected_reward != &"" else _reward_ids.front())


func _animate_reward_icon(icon: TextureRect, hovered: bool) -> void:
	if _reward_hover_tweens.has(icon):
		_reward_hover_tweens[icon].kill()
	var scale_target := Vector2.ONE * (1.12 if hovered else 1.0)
	var animation := icon.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_reward_hover_tweens[icon] = animation
	animation.tween_property(icon, "scale", scale_target, 0.13)


func _refresh_reward_caption(card: Button, label: Label) -> void:
	var color := Color("#fff0c4")
	if card.button_pressed:
		color = Color("#ffe078")
	elif card.has_focus():
		color = Color.WHITE
	label.add_theme_color_override("font_color", color)


func _show_reward_detail(id: StringName) -> void:
	if not DestinyFragments.ITEMS.has(id):
		_fill_relic_detail(_reward_detail, _reward_labels, id)
		_position_reward_confirm()
	else:
		var item: Dictionary = DestinyFragments.ITEMS[id]
		var message := "%s 운명 조각 · 보유 %d개" % [item.name, _fragments.get(id, 0)]
		_set_reward_message("%s\n1개당 %s" % [message, DestinyFragments.bonus_text(id)])


func _toggle_reward(id: StringName) -> void:
	if not _reward_overlay.visible or not _reward_ids.has(id):
		return
	_music.cue(&"select")
	_selected_reward = &"" if _selected_reward == id else id
	for index in _reward_ids.size():
		var card := _reward_cards.get_child(index) as Button
		card.button_pressed = _reward_ids[index] == _selected_reward
	_reward_confirm.disabled = _selected_reward == &""
	_show_reward_detail(id)


func _cancel_event_reward() -> void:
	if _reward_overlay.visible and is_instance_valid(_event_prop):
		_reward_ids.clear()
		_reward_tween.kill()
		_reward_overlay.hide()
		_show_map()


func _confirm_reward() -> void:
	if not _reward_overlay.visible or not _reward_ids.has(_selected_reward):
		return
	_music.cue(&"loot")
	match _reward_kind:
		RewardKind.RELIC:
			if DestinyFragments.ITEMS.has(_selected_reward):
				_collect_fragment(_selected_reward)
			elif not _grant_relic(_selected_reward):
				_set_reward_message("가방에 빈 유물 칸이 없습니다.")
				return
		RewardKind.FRAGMENT_CHOICE:
			_collect_fragment(_selected_reward)
	_selected_reward = &""
	_reward_ids.clear()
	_reward_tween.kill()
	_reward_overlay.hide()
	_reward_next.call()


func _show_modal(title: String, description: String) -> void:
	_modal.color.a = 0.83
	_place(_modal_frame, 303, 82, 546, 484)
	_place(_modal_content, 31, 30, 484, 424)
	for child in _modal_content.get_children():
		_modal_content.remove_child(child)
		child.queue_free()
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 29)
	heading.add_theme_color_override("font_color", GOLD)
	_modal_content.add_child(heading)
	var detail := Label.new()
	detail.text = description
	detail.custom_minimum_size = Vector2(0, 62)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_content.add_child(detail)
	_modal.show()


func _add_modal_button(title: String, action: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(250, 38)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_modal_content.add_child(button)
	button.pressed.connect(action)


func _replace_hud_control(old: Control, replacement: Control) -> void:
	# 기존 씬의 노드 이름과 순서를 유지하면서 표시용 노드를 교체한다.
	var parent := old.get_parent()
	var index := old.get_index()
	var old_name := old.name
	parent.remove_child(old)
	old.queue_free()
	replacement.name = old_name
	parent.add_child(replacement)
	parent.move_child(replacement, index)


func _place(control: Control, x: float, y: float, width: float, height: float) -> void:
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = Vector2(x, y)
	control.size = Vector2(width, height)


func _surface(background: String, border: String, frame_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(background)
	style.border_color = Color(border)
	style.set_border_width_all(frame_width)
	style.content_margin_left = 8
	style.content_margin_right = 8
	return style


func _choice_button_style(tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = preload("res://art/ui/choice_button.png")
	# 가져온 이미지의 투명 여백을 제외하고, 테두리를 고정해 늘린다.
	style.region_rect = Rect2(3, 15, 186, 34)
	style.set_texture_margin(SIDE_LEFT, 7)
	style.set_texture_margin(SIDE_RIGHT, 7)
	style.set_texture_margin(SIDE_TOP, 5)
	style.set_texture_margin(SIDE_BOTTOM, 5)
	style.content_margin_left = 13
	style.content_margin_right = 13
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	style.modulate_color = tint
	return style


func _rounded_surface(background: String, border: String, radius: int) -> StyleBoxFlat:
	var style := _surface(background, border, 2)
	style.set_corner_radius_all(radius)
	style.shadow_color = Color(0.07, 0.10, 0.05, 0.45)
	style.shadow_size = 3
	style.shadow_offset = Vector2(0, 2)
	style.content_margin_left = 13
	style.content_margin_right = 13
	return style


func _leather_frame() -> StyleBoxTexture:
	var bag := StyleBoxTexture.new()
	bag.texture = preload("res://ATUS_Final_Assets/assets/ui/inventory/panel_body.png")
	for side in [SIDE_TOP, SIDE_BOTTOM, SIDE_LEFT, SIDE_RIGHT]:
		bag.set_texture_margin(side, 20.0)
	bag.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return bag


func _add_surface(parent: Control, rect: Rect2) -> Panel:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _leather_frame())
	parent.add_child(panel)
	_place(panel, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	return panel


func _add_label(parent: Control, value: String, rect: Rect2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	_place(label, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	return label
