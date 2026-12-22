extends RefCounted

const DEFENSE_LOSS := 5
const ACCURACY_LOSS := 0.30

const EFFECTS := {
	&"defense_down": ["방어력 감소", "방", "#eab27a", "고정 방어력 -5. 중첩은 남은 효과가 끝날 때 이어진다."],
	&"accuracy_down": ["명중률 감소", "명", "#e6a8a8", "명중률 -30%p. 중첩은 남은 효과가 끝날 때 이어진다."],
	&"poison": ["중독", "독", "#b9e881", "매 턴 최대 체력의 (100 ÷ (원소 내성 × 2))%만큼 피해"],
	&"burn": ["화상", "화", "#ffae78", "턴 종료 시 중첩당 현재 잃은 체력의 10%만큼 불 피해"],
	&"freeze": ["빙결", "빙", "#9be1ff", "행동 불가. 턴 종료 시 33% 확률로 해제"],
	&"submerged": ["수중", "수", "#98bdff", "주는 피해 33% 감소"],
	&"sleep": ["잠듦", "잠", "#c9baff", "행동 불가. 체력을 회복하지 않는다."],
	&"dream": ["몽상", "몽", "#f5a9dc", "주는 피해와 받는 피해 각각 50% 증가"],
	&"bind": ["바인드", "속", "#ffcf90", "공격 행동 불가"],
}
const DEFAULT_DURATION := {&"sleep": 1, &"submerged": 3, &"bind": 3, &"dream": 1}
const REPEATED_DAMAGE := [&"burn", &"poison"]

var active: Dictionary[StringName, int] = {}
var _stacks: Dictionary[StringName, int] = {}
var _queued_durations: Dictionary[StringName, Array] = {}


func apply(id: StringName, turn: int, duration := -1, added_stacks := 1) -> void:
	if not EFFECTS.has(id) or added_stacks <= 0:
		return
	var previous := stack_count(id)
	_stacks[id] = previous + added_stacks
	var turns: int = DEFAULT_DURATION.get(id, 0) if duration < 0 else duration
	var until := turn + turns if turns > 0 else 0
	if previous == 0:
		active[id] = until
		_queued_durations.erase(id)
	if id in REPEATED_DAMAGE:
		# 피해 효과는 최초 만료 시점을 유지하고 발동 횟수만 늘어난다.
		return
	var pending: Array = _queued_durations.get(id, [])
	for index in added_stacks - (1 if previous == 0 else 0):
		pending.append(turns)
	_queued_durations[id] = pending


func stack_count(id: StringName) -> int:
	return _stacks.get(id, 1) if active.has(id) else 0


func total_stacks() -> int:
	var count := 0
	for id in active:
		count += stack_count(id)
	return count


func remove(id: StringName) -> void:
	active.erase(id)
	_stacks.erase(id)
	_queued_durations.erase(id)


func clear() -> void:
	active.clear()
	_stacks.clear()
	_queued_durations.clear()


func extend_timed_effects(turns: int) -> void:
	for id in active:
		if active[id] > 0:
			active[id] += turns


func flat_defense(base: int) -> int:
	return base - DEFENSE_LOSS if active.has(&"defense_down") else base


func accuracy() -> float:
	return 1.0 - ACCURACY_LOSS if active.has(&"accuracy_down") else 1.0


func remaining(id: StringName, turn: int) -> int:
	return maxi(0, int(active.get(id, 0)) - turn)


func finish_turn(turn: int) -> void:
	for id in active.keys():
		var expired := active[id] > 0 and active[id] <= turn + 1
		var thawed: bool = id == &"freeze" and randf() < 0.33
		if not expired and not thawed:
			continue
		var pending: Array = _queued_durations.get(id, [])
		if pending.is_empty():
			remove(id)
		else:
			var duration: int = pending.pop_front()
			_stacks[id] -= 1
			active[id] = turn + 1 + duration if duration > 0 else 0


func blocks_attack() -> bool:
	return blocks_action() or active.has(&"bind")


func blocks_action() -> bool:
	return active.has(&"freeze") or active.has(&"sleep")


func damage_multiplier() -> float:
	var multiplier := 0.67 if active.has(&"submerged") else 1.0
	return multiplier * incoming_multiplier()


func incoming_multiplier() -> float:
	return 1.5 if active.has(&"dream") else 1.0


func poison_damage(max_hp: int, resistance: int) -> int:
	return int(max_hp / (2.0 * maxi(1, resistance))) if active.has(&"poison") else 0


func burn_damage(missing_hp: int) -> int:
	return int(missing_hp * 0.1) if active.has(&"burn") else 0


static func create_row(parent: Control, row_name: String, separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = row_name
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", separation)
	parent.add_child(row)
	return row


func show_in_row(row: HBoxContainer, turn: int, compact: bool) -> void:
	# 상태와 남은 시간이 바뀔 때만 뱃지를 갱신한다.
	var labels := {}
	for id in EFFECTS:
		if active.has(id):
			labels[id] = [remaining(id, turn), stack_count(id)]
	if row.get_meta(&"status_labels", {}) == labels:
		return
	row.set_meta(&"status_labels", labels)
	for child in row.get_children():
		row.remove_child(child)
		child.queue_free()
	for id in labels:
		var effect: Array = EFFECTS[id]
		var panel := PanelContainer.new()
		var abbreviate := compact or labels.size() > 5
		panel.custom_minimum_size.x = 16 if abbreviate else 33
		var heading := "%s · %d중첩" % [effect[0], labels[id][1]]
		if labels[id][0] > 0:
			heading += " · %d턴" % labels[id][0]
		panel.tooltip_text = "%s\n%s" % [heading, effect[3]]
		var frame := StyleBoxFlat.new()
		frame.bg_color = Color("#292331")
		frame.border_color = Color(effect[2])
		frame.set_border_width_all(1)
		frame.content_margin_left = 2
		frame.content_margin_right = 2
		panel.add_theme_stylebox_override("panel", frame)
		var title := Label.new()
		title.text = effect[1] if abbreviate else effect[0]
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 12)
		title.add_theme_color_override("font_color", Color(effect[2]))
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(panel)
		panel.add_child(title)
