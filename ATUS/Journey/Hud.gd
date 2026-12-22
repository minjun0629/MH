extends Control
const UI := preload("res://Journey/UI.gd")
const Map := preload("res://PlainsMap.gd")
const Tactics := preload("res://Journey/Tactics.gd")
const SlotFrame := preload("res://ATUS_Final_Assets/assets/ui/inventory/slot.png")
const Attack := preload("res://ATUS_MapScroll/icons/event_battle.png")
const Guard := preload("res://ATUS_Final_Assets/assets/destiny_fragments/guardian.png")
const KEYS := ["Q","E","R","F"]
const TITLES := ["기본 공격","강공격","운명 파동","별빛 방어"]
var g
var fast: Array[Button] = []
var buttons: Array[BaseButton] = []
var estimates: Array[Label] = []
var badges: Array[Button] = []
var feedback: Label
var step_label: Label
var row_tip: Label
var speed: Button
var bag: Button
var arrange: Button
var stats: Button
var stars: Button
var notes: Button
var frame: Panel
var _last := ""
var _turn_text := ""
var _parents: Array[Panel] = []


func build(game) -> void:
	g = game
	name = "CombatHUD"
	size = Vector2(1152,648)
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	for pos in [Rect2(20,10,288,77),Rect2(319,10,514,77),Rect2(844,10,288,77)]:
		var top := UI.panel(g._top,pos,Color("#0d192fdd"),Color("#61727b"))
		g._top.move_child(top,0)
		_parents.append(top)
	step_label = UI.center(self,"",Rect2(312,95,528,34),17,UI.GOLD)
	step_label.add_theme_color_override("font_outline_color",UI.INK)
	step_label.add_theme_constant_override("outline_size",6)
	frame = UI.panel(self,Rect2(14,467,1124,168),Color("#101a30fa"),Color("#ae9365"),true)
	UI.rect(frame,Rect2(411,14,1,140),UI.LINE)
	var q := _skill(0,Attack,"기본 공격   다음 턴 추가 속도 +6")
	var f := _skill(3,Guard,"선공보다 먼저 피해를 막고, 막은 피해 +2만큼 한 적에게 반격합니다. 재사용 대기 1턴.")
	g._attack_menu.reparent(frame,false)
	g._attack_menu.position = Vector2(124,39)
	g._attack_menu.add_theme_constant_override("separation",36)
	buttons.assign([q,g._heavy_button,g._ultimate_button,f])
	for i in 4:
		UI.center(frame,TITLES[i],Rect2(6+100*i,8,100,27),16)
		var stat := UI.center(frame,"",Rect2(4+100*i,128,104,25),15,UI.MINT)
		estimates.append(stat)
		stat.tooltip_text = "선택한 적 기준 예상 기본 피해. 치명타와 추가 발동은 제외합니다."
	row_tip = UI.label(frame,"",Rect2(433,10,669,25),15,UI.GOLD)
	for index in 8:
		var slot := UI.button(frame,"",Rect2(433+58*index,43,52,52))
		UI.icon(slot,SlotFrame,Rect2(0,0,52,52))
		UI.icon(slot,null,Rect2(5,5,42,42))
		var charge := UI.label(slot,"",Rect2(12,0,37,19),14,UI.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
		var count := UI.center(slot,"",Rect2(1,32,50,20),15,UI.GOLD)
		for l in [charge,count]:
			l.add_theme_constant_override("outline_size",5)
			l.add_theme_color_override("font_outline_color",Color("#110c1a"))
		slot.gui_input.connect(_reserve.bind(index))
		slot.mouse_entered.connect(_inspect.bind(index))
		slot.mouse_exited.connect(game._hide_relic_popup)
		fast.append(slot)
	bag = UI.button(frame,"B  가방",Rect2(907,43,91,52),game._toggle_bag)
	arrange = UI.button(frame,"I  정리",Rect2(1007,43,97,52),game._toggle_relic_arrangement)
	stats = UI.button(frame,"C  능력치",Rect2(433,114,103,37),game._toggle_stats_panel,false,15)
	stars = UI.button(frame,"V  조각",Rect2(545,114,96,37),game._toggle_fragment_collection,false,15)
	speed = UI.button(frame,"",Rect2(650,114,101,37),game._change_speed,false,15)
	notes = UI.button(frame,"Esc  수첩",Rect2(760,114,108,37),game._open_settings,false,15)
	UI.button(frame,"전투 기록",Rect2(877,114,106,37),_log,false,15)
	UI.button(frame,"Tab  목표",Rect2(992,114,112,37),game._cycle_target,false,15)
	feedback = UI.center(self,"",Rect2(42,431,1068,30),16,UI.PAPER)
	feedback.add_theme_constant_override("outline_size",6)
	feedback.add_theme_color_override("font_outline_color",UI.INK)
	for i in 3:
		var badge := UI.button(self,"",Rect2(0,0,161,47),_target.bind(i),false,15)
		badge.add_theme_constant_override("line_spacing",2)
		badges.append(badge)
	hide()


func _skill(index: int, tex: Texture2D, hint: String) -> Button:
	var b := UI.button(frame,"",Rect2(24+index*100,39,64,84),g._act.bind(Tactics.ACTIONS[index]))
	b.tooltip_text = hint
	UI.icon(b,SlotFrame,Rect2(0,0,64,64))
	UI.icon(b,tex,Rect2(9,9,46,46))
	UI.center(b,"[ %s ]" % KEYS[index],Rect2(0,64,64,20),16)
	for state in ["normal","hover","pressed","disabled"]:
		b.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): b.modulate = Color(1.32,1.32,1.18) if not b.disabled else Color("#807f93"))
	b.mouse_exited.connect(func(): b.modulate = Color.WHITE if not b.disabled else Color("#807f93"))
	return b


func _log() -> void:
	if g._phase in [g.Phase.RELICS,g.Phase.ATTACK] and not g._arranging and not g._bag_open:
		g._journal.log_page()


func _reserve(event: InputEvent,index: int) -> void:
	if event is InputEventMouseButton and event.pressed and not g._bag_open and not g._arranging:
		g._on_relic_input(event,g._relics[index])


func _inspect(index: int) -> void:
	var slot = g._relics[index]
	if not slot.relic_id.is_empty() and not g._arranging and not g._bag_open:
		g._fill_relic_detail(g._relic_popup,g._relic_popup_labels,StringName(slot.relic_id), slot.charges)
		g._position_relic_popup(get_global_mouse_position())
		g._relic_popup.show()


func _target(index: int) -> void:
	if g._phase in [g.Phase.RELICS,g.Phase.ATTACK] and index < g._enemies.size() and not g._arranging:
		g._pick_enemy(g._enemies[index])


func message(text: String) -> void:
	_last = text
	if feedback:
		feedback.text = text


func _process(_delta: float) -> void:
	if not visible:
		return
	for i in mini(g._enemies.size(),badges.size()):
		if badges[i].visible:
			var box: Rect2 = g._enemies[i].image.get_global_rect()
			badges[i].position = Vector2(box.get_center().x-80,156).round()


func refresh() -> void:
	var combat: bool = g._phase in [g.Phase.RELICS,g.Phase.ATTACK,g.Phase.RESOLVE]
	for bg in _parents:
		bg.visible = combat
	visible = combat
	if not combat:
		return
	var idle: bool = g._phase != g.Phase.RESOLVE
	var choosing: bool = g._phase == g.Phase.RELICS
	var obstructed: bool = g._bag_open or g._arranging
	var player_first: bool = g._get_turn_actions()[0].enemy == null
	var turn: String = "훈련소" if g._training else "%s  %d층" % ["평원" if g._chapter==1 else "거울숲",g._map.current_room.floor_number]
	step_label.visible = not g._training
	var danger := 0
	for i in 3:
		var show_badge: bool = i < g._enemies.size() and g._enemies[i].hp > 0
		badges[i].visible = show_badge and idle and not obstructed
		if not show_badge:
			continue
		var enemy = g._enemies[i]
		var intent := Tactics.forecast(g,enemy)
		var selected: bool = enemy == g._selected_enemy
		danger += int(intent.total)
		badges[i].text = "%s%s   %d\n%s" % ["◆ " if selected else "",enemy.enemy_name,enemy.hp,intent.text]
		var color: Color = g.CombatHpBar.ELEMENT_COLORS.get(intent.kind,UI.RED)
		if intent.total <= 0:
			color = UI.MINT
		badges[i].add_theme_color_override("font_color",color)
		badges[i].add_theme_stylebox_override("normal",UI.skin(Color("#201e33f5"),UI.GOLD if selected else UI.LINE,2,4))
		var extra := "  ·  명중 시 수중" if Tactics.plan(g,enemy).get("drench",false) else ""
		badges[i].tooltip_text = "예고   %s 피해 %d%s   /   체력 %d · 방어 %d · 원소 내성 %d" % [Tactics.ELEMENT[intent.kind],intent.total,extra,enemy.hp,enemy.defense,enemy.elemental_resistance]
	var order := "내 선공" if player_first else "적 선공"
	if g._player_statuses.blocks_attack():
		order = "공격 불가"
	step_label.text = "%s    ·    %d턴    ·    %s    ·    예상 피해 %d" % [turn,g._turn,order,danger] if idle else "%s    ·    %d턴" % [turn,g._turn]
	feedback.visible = not obstructed
	feedback.text = _last
	if idle and not g._training:
		if danger >= g._player.hp:
			feedback.text = "위험!  모든 공격이 명중하면 쓰러집니다.  방어 또는 선제 처치를 노리세요."
		elif g._map.current_room.kind == Map.Kind.BOSS:
			feedback.text = "본체를 쓰러뜨리면 지원군도 사라집니다." if g._boss_roared else "체력이 절반이 되면 지원군 두 명을 부릅니다."
		elif g._turn == 1 and g._run.wins == 0:
			feedback.text = "유물을 클릭해 예약한 뒤 행동을 고르세요. 유물 없이 바로 공격해도 됩니다."
	for i in 4:
		var id: StringName = Tactics.ACTIONS[i]
		var enabled: bool = g._action_ready(id)
		buttons[i].disabled = not enabled
		if i in [0,3]:
			buttons[i].modulate = Color.WHITE if enabled else Color("#807f93")
		var caption := ""
		if id == &"guard":
			caption = "흡수 %d" % g._guard_strength()
		else:
			caption = "피해 %d" % Tactics.estimate(g,id)
		if id == &"heavy" and g._heavy_ready_turn > g._turn:
			caption = "대기 %d턴" % (g._heavy_ready_turn-g._turn)
		elif id == &"guard" and g._guard_ready_turn > g._turn:
			caption = "대기 %d턴" % (g._guard_ready_turn-g._turn)
		elif id == &"ultimate" and g._ultimate_used:
			caption = "사용 완료"
		estimates[i].text = caption if idle else ""
		estimates[i].add_theme_color_override("font_color",UI.MINT if enabled else UI.MUTED)
	for i in fast.size():
		var s = g._relics[i]
		var button := fast[i]
		var count := int(g._reserved.get(s,0))
		var usable: bool = choosing and g._can_use_relic(s)
		button.get_child(1).texture = s._relic_icon.texture
		button.get_child(2).text = "" if s.relic_id.is_empty() else str(s.charges)
		button.get_child(3).text = "×%d" % count if count>0 else ""
		button.get_child(0).modulate = Color(1.56,1.48,1.35) if count>0 else Color.WHITE
		button.modulate = Color.WHITE if usable else Color("#9997a3")
		button.mouse_default_cursor_shape = CURSOR_POINTING_HAND if usable else CURSOR_ARROW
	speed.text = "속도  ×%d" % g._run.speed
	arrange.disabled = not idle
	bag.disabled = not idle
	notes.disabled = not idle
	stars.disabled = not idle
	if choosing:
		var n := 0
		for c in g._reserved.values():
			n += int(c)
		row_tip.text = "유물 예약 %d회   ·   좌클릭 추가 / 우클릭 취소   ·   행동을 고르면 발동" % n
	elif idle:
		row_tip.text = "유물 사용 완료   ·   이제 이번 턴의 행동을 고르세요."
	else:
		row_tip.text = "전투 진행 중"
