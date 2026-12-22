extends RefCounted
## Battle HUD. All rectangles use the same 1600×900 logical canvas as chess.
const S = preload("res://ui/style.gd")
const Board = preload("res://battle/board.gd")
const Duel = preload("res://battle/duel.gd")
const Health = preload("res://battle/health.gd")
const C = HORIZONTAL_ALIGNMENT_CENTER
const L = HORIZONTAL_ALIGNMENT_LEFT
const R = HORIZONTAL_ALIGNMENT_RIGHT
const BLUE = Color("76e8e2")
const RED = Color("ff8b75")
const INK = Color("07111ced")
const TEAM = {1: BLUE, -1: RED}
const NAMES = {1: "여명 기사단", -1: "적월 기사단"}
const SYMBOL = ["rampart", "snow", "volcano"]
const STORY = [
	"세 거점이 나란히 있습니다. 어느 쪽을 먼저 노릴까요?", "가운데 길이 끊겨 있습니다. 기사로 틈을 뛰어넘으세요.", "바위 사이 좁은 길에 적이 모이면 유성우를 써 보세요."
]
var h
var model: Duel
var health: Health
var dock: Control
var flyout: Control
var focus_panel: Control
var feedback: Control
var map_id := 0
var mode_select := 0
var rank_select := 1
var guide_page := 0
var info_page := 1
var show_hp := true
var title_name: Label


func bind(hud, duel: Duel):
	h = hud
	model = duel


func title():
	h._surface("title")
	h.theme_title = null
	var f: Control = h.front
	var w: float = h.w
	var y := roundf(h.h * .5 - 338.)
	var x := roundf(clampf(w * .244, 367, 570) - 300.)
	S.gradient(
		f,
		Rect2(0, 0, w, h.h),
		[Color("040c18fe"), Color("061321ed"), Color("0713229a"), Color("0b152200")],
		[0, .24, .432, .7]
	)
	S.gradient(
		f,
		Rect2(0, 0, w, h.h),
		[Color("06121bb0"), Color("040a1400"), Color("030a1000"), Color("030910eb")],
		[0, .219, .62, 1.],
		true
	)
	h._profile_chip()
	h._top_controls(false)
	var slab := S.place(f, Control.new(), Rect2(x, y, 600, 692))
	S.icon(slab, Rect2(239, -5, 122, 114), "citadel", S.GOLD)
	title_name = S.caption(slab, Rect2(1, 93, 600, 136), "AURUM", 109, S.TEXT, S.DISPLAY, C, 6)
	var gleam := ShaderMaterial.new()
	gleam.shader = h.FOIL
	gleam.set_shader_parameter("bounds", Vector2(16, 126))
	title_name.material = gleam
	S.caption(slab, Rect2(3, 225, 600, 46), "왕좌의 결투", 29, S.GOLD, S.STRONG, C, 9)
	for signum in [-1, 1]:
		var edge = 300 + signum * 112
		S.block(slab, Rect2(edge if signum == 1 else edge - 103, 247, 103, 1), Color("ebc58688"))
		S.block(slab, Rect2(edge - 2, 245, 5, 5), S.GOLD, 3)
	h.button(slab, Rect2(79, 300, 442, 72), "war_solo", "원정 시작", "blades", "gold", "세 전장을 정복하세요", 24, 30)
	h.button(slab, Rect2(79, 386, 442, 65), "war_friends", "친구와 대전", "globe", "outline", "방 코드로 함께 플레이", 22, 26)
	h.button(
		slab, Rect2(79, 463, 442, 65), "classic", "클래식 체스", "p2", "outline", "기본 체스, 오늘의 퍼즐, 기보 분석", 22, 26
	)
	h.button(slab, Rect2(72, 547, 150, 53), "war_guide", "전투 안내", "book", "link", "이동과 스킬", 18, 21)
	S.block(slab, Rect2(223, 565, 1, 19), S.LINE)
	h.button(slab, Rect2(226, 547, 150, 53), "war_units", "부대 도감", "p6", "link", "기물과 기술 살펴보기", 18, 22)
	S.block(slab, Rect2(377, 565, 1, 19), S.LINE)
	h.button(slab, Rect2(381, 547, 151, 53), "exit", "게임 종료", "power", "link", "", 18, 21)
	if not model.saved.is_empty():
		h.button(
			slab,
			Rect2(79, 613, 442, 52),
			"war_resume",
			"전투 이어하기   ·   " + Board.STAGES[int(model.saved.map)],
			"play",
			"regular",
			"자동 저장한 전투 계속하기",
			18,
			20
		)
	var info := S.place(f, Control.new(), Rect2(w - 392, h.h - 110, 350, 78))
	if not model.latest.is_empty():
		h.button(info, Rect2(87, 11, 255, 50), "war_review", "지난 전투 다시보기", "history", "regular", "", 17, 20)
	else:
		S.caption(info, Rect2(0, 14, 295, 36), "여명 기사단", 22, S.TEXT, S.STRONG, R)
		S.caption(info, Rect2(0, 46, 295, 26), "ORDER OF DAWN", 14, S.GOLD, S.DISPLAY, R, 3)
		S.icon(info, Rect2(303, 15, 52, 55), "dawn", S.GOLD)


func deploy():
	h.dismiss()
	h.dialog = "war_deploy"
	var x := clampf(h.w * .07, 46, 195)
	var y: float = h.h * .5 - 357
	var curtain = S.block(h.overlay, Rect2(0, 0, h.w, h.h), Color("03091107"))
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	S.gradient(
		h.overlay,
		Rect2(0, 0, h.w, h.h),
		[Color("040912fe"), Color("09111fee"), Color("08101d00")],
		[0, .31, .672]
	)
	var parent = S.block(h.overlay, Rect2(x, y, 548, 714), INK, 22, S.LINE, 18)
	parent.mouse_filter = Control.MOUSE_FILTER_STOP
	h.pop = parent
	S.icon(parent, Rect2(31, 28, 34, 34), "blades", S.GOLD)
	S.caption(parent, Rect2(82, 17, 371, 54), "원정 시작", 27, S.TEXT, S.STRONG)
	h.button(parent, Rect2(470, 22, 51, 47), "back", "", "close", "bare", "메인으로", 16, 21)
	h._choose(86, ["AI 원정", "한 기기 2인"], "war_style_", mode_select, 32, 490)
	for k in 3:
		var row = h.button(
			parent, Rect2(32, 153 + 81 * k, 484, 70), "war_map_%d" % k, "", "", "choice", Board.STAGES[k]
		)
		row.make_active(k == map_id)
		var tone: Color = Color(["e5c289", "9ddfee", "ff8960"][k])
		S.icon(row, Rect2(18, 16, 38, 38), SYMBOL[k], tone)
		S.caption(row, Rect2(73, 11, 262, 46), Board.STAGES[k], 21, S.TEXT, S.STRONG)
		if mode_select == 0:
			for star in 3:
				S.icon(
					row,
					Rect2(343 + 33 * star, 23, 24, 24),
					"star",
					S.GOLD if star < model.stars[k] else Color("44515e")
				)
		if map_id == k:
			S.icon(row, Rect2(453, 26, 18, 18), "check", S.GOLD)
	S.caption(parent, Rect2(32, 399, 484, 42), STORY[map_id], 17, S.GREY, S.BODY, C)
	S.block(parent, Rect2(32, 460, 484, 1), S.LINE)
	if mode_select == 0:
		S.caption(parent, Rect2(32, 477, 484, 35), "상대 난이도", 18, S.GOLD, S.STRONG)
		h._choose(526, Duel.LEVELS, "war_level_", rank_select, 32, 490)
	else:
		S.caption(parent, Rect2(32, 477, 484, 41), "한 기기에서 번갈아 지휘합니다.", 19, S.GOLD, S.STRONG, C)
		S.caption(parent, Rect2(32, 526, 484, 42), "여명 기사단이 먼저 명령 한 번으로 시작합니다.", 17, S.GREY, S.BODY, C)
	h.button(parent, Rect2(32, 614, 484, 65), "war_march", "전투 시작", "blades", "gold", "", 21, 26)
	var flag := S.block(h.overlay, Rect2(h.w - 382, h.h - 110, 335, 70), INK, 15, S.LINE)
	S.icon(flag, Rect2(18, 16, 36, 36), SYMBOL[map_id], S.GOLD)
	S.caption(flag, Rect2(74, 6, 236, 55), Board.STAGES[map_id], 23, S.TEXT, S.STRONG)
	S.caption(flag, Rect2(213, 11, 92, 46), "%02d / 03" % (map_id + 1), 17, S.GOLD, S.STRONG, R)


func guide():
	h._modal("war_guide", "전투 안내", "book", 732, 673)
	h._choose(111, ["승리 조건", "명령과 공격", "기술과 조작"], "war_help_", guide_page, 36., 666.)
	var topics = [
		[
			["crown", "거점 점수 7점", "턴을 마칠 때 아군이 올라선 황금 거점마다 1점을 얻습니다."],
			["blades", "군주 격파", "상대 군주의 체력을 0으로 만들면 즉시 승리합니다."],
			["seals", "중립 거점 3개", "황금 왕관이 뜬 칸에 올라서세요. 기물이 이탈하면 중립으로 돌아갑니다."],
			["time", "최대 50턴", "50번째 턴이 끝나면 점수가 높은 쪽이 이깁니다. 동점은 무승부입니다."]
		],
		[
			["bolt", "한 턴에 명령 두 번", "서로 다른 두 기물을 지휘하세요. 첫 번째 턴에만 한 번 움직입니다."],
			["move", "이동과 공격", "아군을 고르고 이동할 칸이나 공격할 상대를 선택하세요."],
			["heart", "체력과 격파", "공격을 버틴 적은 자리를 지킵니다. 격파하면 그 칸으로 전진합니다."],
			["peak", "지형과 승격", "기사는 바위와 틈을 뛰어넘습니다. 끝줄에 닿은 병사는 여왕이 됩니다."]
		],
		[
			["mana", "마나와 기술", "세 번째 턴부터 자기 턴 시작과 적 격파마다 마나 1을 얻습니다. 최대 5입니다."],
			["spark", "기술 선택   ·   Q", "기물 선택 후 기술을 켜고 목표를 고르세요. 기술 한 번에 명령 하나를 씁니다."],
			["camera", "카메라", "우클릭 드래그로 회전하고 휠로 확대합니다. R로 기본 시점에 돌아옵니다."],
			["check", "턴 종료   ·   Space", "남은 명령을 포기합니다. Esc는 선택 취소 또는 전투 메뉴입니다."]
		]
	]
	for i in 4:
		var item: Array = topics[guide_page][i]
		var y := 179 + i * 96
		S.icon(h.pop, Rect2(41, y + 19, 34, 35), item[0], S.GOLD)
		S.caption(h.pop, Rect2(96, y + 3, 579, 35), item[1], 20, S.TEXT, S.STRONG)
		paragraph(h.pop, Rect2(96, y + 38, 592, 51), item[2], 16, S.GREY)
	h.button(
		h.pop,
		Rect2(36, 583, 660, 55),
		"war_help_%d" % (guide_page + 1) if guide_page < 2 else "back",
		"다음" if guide_page < 2 else "확인",
		"",
		"gold"
	)


func paragraph(parent: Control, box: Rect2, text: String, px := 17, ink := S.GREY) -> Label:
	var label := S.caption(parent, box, "", px, ink, S.BODY)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.clip_text = true
	label.text = text
	label.size = box.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label


func units():
	h.dismiss()
	h.dialog = "war_units"
	var back = S.block(h.overlay, Rect2(0, 0, h.w, h.h), Color("07121c07"))
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	S.gradient(
		back, Rect2(0, 0, h.w, h.h), [Color("06111afc"), Color("06121bf7"), Color("07121b00")], [0, .27, .65]
	)
	var slab := S.place(back, Control.new(), Rect2(h.w * .065, h.h * .5 - 320, 542, 640))
	h.pop = slab
	h.button(slab, Rect2(0, 4, 150, 44), "back", "부대 도감", "left", "link", "메인으로", 20, 26)
	var k := info_page
	S.caption(slab, Rect2(16, 64, 436, 96), Board.TITLES[k], 56, S.TEXT, S.STRONG)
	S.caption(
		slab,
		Rect2(15, 163, 471, 41),
		"체력   %d      공격력   %d      기술 비용   %d" % [Board.LIFE[k], Board.ATTACK[k], Board.COST[k]],
		19,
		S.GOLD,
		S.STRONG
	)
	S.block(slab, Rect2(14, 236, 431, 1), S.LINE)
	S.caption(slab, Rect2(16, 260, 445, 44), "기본 이동", 18, S.GREY, S.STRONG)
	S.caption(slab, Rect2(16, 303, 439, 47), Board.MOVE[k], 21, S.TEXT, S.STRONG)
	S.icon(slab, Rect2(16, 387, 32, 33), "spark", BLUE)
	S.caption(slab, Rect2(61, 379, 429, 47), Board.SKILL[k], 25, BLUE, S.STRONG)
	paragraph(slab, Rect2(16, 442, 434, 75), Board.EFFECT[k], 20, S.TEXT)
	for i in 6:
		var tile = h.button(
			slab,
			Rect2(14 + i * 77, 549, 67, 70),
			"war_piece_%d" % (i + 1),
			"",
			"p%d" % (i + 1),
			"choice",
			Board.TITLES[i + 1],
			17,
			37
		)
		tile.make_active(i + 1 == k)


func field(studio):
	h._surface("battle")
	h.theme_title = null
	h.hidden = false
	var f: Control = h.front
	S.gradient(
		f,
		Rect2(0, 0, h.w, h.h),
		[Color("040912b5"), Color("050c1400"), Color("03081100"), Color("030912ce")],
		[0, .21, .78, 1.],
		true
	)
	S.gradient(
		f,
		Rect2(0, 0, h.w, h.h),
		[Color("0209149b"), Color("050c1400"), Color("03081100"), Color("03091270")],
		[0, .226, .8, 1.]
	)
	health = Health.new()
	health.game = model.game
	health.studio = studio
	health.show_all = show_hp
	S.place(f, health, Rect2(0, 0, h.w, h.h))
	flyout = S.place(f, Control.new(), Rect2(0, 0, h.w, h.h))
	focus_panel = S.place(f, Control.new(), Rect2(36, h.h * .5 - 176, 260, 345))
	feedback = S.place(f, Control.new(), Rect2(0, 0, h.w, h.h))
	S.icon(f, Rect2(34, 20, 73, 69), "citadel", S.GOLD)
	S.caption(f, Rect2(118, 20, 225, 37), Board.STAGES[model.stage], 22, S.TEXT, S.STRONG)
	var subtitle: String = (
		Duel.LEVELS[model.level] + "   ·   AI 원정" if model.mode == Duel.Mode.SOLO else "한 기기 대전"
	)
	if model.mode == Duel.Mode.ONLINE:
		subtitle = "방  " + model.online_code + ("   ·   관전" if model.side == 2 else "   ·   대전")
	if model.mode == Duel.Mode.REPLAY:
		subtitle = "전투 다시보기"
	S.caption(f, Rect2(118, 57, 263, 25), subtitle, 15, S.GOLD)
	h._top_controls(true)
	dock = S.block(f, Rect2(h.w * .5 - 238, h.h - 83, 476, 55), Color("081522d9"), 27, S.LINE, 6)
	for i in 7:
		var entry: Array = [
			["free", "cube", "기본 시점   R"],
			["front", "focus", "정면   V"],
			["top", "overhead", "탑뷰   T"],
			["flip", "flip", "시점 반전   F"],
			["close", "camera", "근접   C"],
			["minus", "zoom_out", "축소"],
			["plus", "zoom_in", "확대"]
		][i]
		h.button(
			dock, Rect2(14 + 65 * i, 5, 55, 45), "war_cam_" + entry[0], "", entry[1], "tool", entry[2], 16, 22
		)
	camera(studio)
	update(-1, false, false)


func camera(_studio):
	for name in ["free", "front", "top", "close"]:
		var tool = h.controls.get("war_cam_" + name)
		if is_instance_valid(tool):
			tool.make_active(h.current_view == name)


func redraw_positions():
	if is_instance_valid(health):
		health.queue_redraw()


func impacts(event: Dictionary):
	if not is_instance_valid(feedback) or h.scene_name != "battle":
		return
	var view: Vector2 = health.studio.get_viewport().get_visible_rect().size
	for change in event.changes:
		var coord: Vector3 = health.studio.square(change[0]) + Vector3.UP * 1.35
		if health.studio.cam.is_position_behind(coord):
			continue
		var focus: Vector2 = health.studio.cam.unproject_position(coord) * health.size / view
		var color := S.ROSE if change[1] < 0 else (S.MINT if change[1] > 0 else Color("9edbff"))
		var line: String = "%+d" % change[1] if change[1] else ("방어" if change[3] else "방패")
		var text := S.caption(feedback, Rect2(focus.x - 39, focus.y - 17, 78, 33), line, 25, color, S.STRONG, C)
		text.add_theme_color_override("font_outline_color", Color("06121e"))
		text.add_theme_constant_override("outline_size", 6)
		var rise := text.create_tween().set_parallel(true)
		(
			rise
			. tween_property(text, "position:y", text.position.y - 64., .71)
			. set_trans(Tween.TRANS_QUAD)
			. set_ease(Tween.EASE_OUT)
		)
		rise.tween_property(text, "modulate:a", 0., .26).set_delay(.45)
		rise.chain().tween_callback(text.queue_free)


func update_dock(dt: float):
	if not is_instance_valid(dock):
		return
	var quiet: bool = h.prefs.fade and Time.get_ticks_msec() - h.last_activity > 3400
	dock.modulate.a = move_toward(dock.modulate.a, .21 if quiet else 1., dt * (1.6 if quiet else 10.))


func update(selected: int, skill: bool, busy: bool):
	if not is_instance_valid(flyout):
		return
	h._clear(flyout)
	h._clear(focus_panel)
	var g = model.game
	health.game = g
	health.selected = selected
	health.preview = []
	health.show_all = show_hp
	health.active = not busy
	health.queue_redraw()
	var mid: int = roundi(h.w * .5)
	var turn = g.turn
	var banner = S.block(flyout, Rect2(mid - 409, 19, 818, 77), Color("06111bed"), 19, S.LINE, 10)
	for team in [1, -1]:
		var offset := 18 if team == 1 else 520
		var color: Color = TEAM[team]
		var name: String = NAMES[team]
		if model.players.has(team):
			name = model.players[team].name
		elif model.mode == Duel.Mode.SOLO and team == -1:
			name = "AI  ·  " + Duel.LEVELS[model.level]
		S.icon(banner, Rect2(offset, 15, 39, 42), "dawn" if team == 1 else "eclipse", color)
		var label := S.caption(
			banner, Rect2(offset + 52, 6, 177, 31), name, 17, S.TEXT if team == turn else S.GREY, S.STRONG
		)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		S.caption(banner, Rect2(offset + 219, 6, 58, 31), "%d / 7" % g.score[team], 18, color, S.STRONG, R)
		for mark in 7:
			var hot: bool = mark < g.score[team]
			S.block(banner, Rect2(offset + 52 + mark * 32, 42, 29, 6), color if hot else Color("364252"), 3)
		for gem in 5:
			S.block(
				banner,
				Rect2(offset + 53 + gem * 16, 58, 9, 9),
				Color("a4c3ff") if gem < g.mana[team] else Color("334258"),
				5
			)
		S.caption(
			banner, Rect2(offset + 150, 49, 126, 23), "거점   +%d" % g.occupying(team), 14, S.GOLD, S.BODY, R
		)
	var center := S.block(banner, Rect2(318, 0, 182, 77), Color(TEAM[turn], .085), 15, Color(TEAM[turn], .38))
	S.caption(center, Rect2(0, 5, 182, 29), "%02d 턴" % g.round_id, 15, S.GREY, S.STRONG, C)
	var active = "여명" if turn > 0 else "적월"
	if model.mode == Duel.Mode.SOLO:
		active = "내 차례" if turn == model.side else "AI 차례"
	elif model.mode == Duel.Mode.ONLINE and model.side != 2:
		active = "내 차례" if turn == model.side else "상대 차례"
	S.caption(center, Rect2(0, 29, 182, 40), "전투 종료" if g.result else active, 21, TEAM[turn], S.STRONG, C)
	_order_card(selected, skill, busy)
	var tools = S.place(flyout, Control.new(), Rect2(h.w - 285, h.h - 105, 248, 76))
	if model.mode == Duel.Mode.REPLAY:
		h.button(tools, Rect2(0, 12, 54, 55), "war_prev", "", "left", "regular", "이전 명령").disabled = (
			model.replay_step == 0
		)
		h.button(tools, Rect2(194, 12, 54, 55), "war_next", "", "right", "regular", "다음 명령").disabled = (
			model.replay_step == model.replay_line.size()
		)
		S.caption(
			tools,
			Rect2(57, 9, 134, 60),
			"%d / %d" % [model.replay_step, model.replay_line.size()],
			19,
			S.TEXT,
			S.STRONG,
			C
		)
	elif g.result:
		h.button(tools, Rect2(28, 10, 220, 62), "war_result", "전투 결과", "crown", "gold")
	elif model.side == 2:
		h.button(tools, Rect2(28, 10, 220, 62), "war_leave", "관전 종료", "", "outline")
	else:
		var can := model.is_human() and not busy
		var text: String = "턴 종료" if can else ("상대 차례" if not model.is_human() else "명령 실행 중")
		h.button(tools, Rect2(19, 10, 229, 62), "war_pass", text, "check", "gold", "남은 명령 포기   Space", 20, 24).disabled = not can
	var action_bar := S.place(flyout, Control.new(), Rect2(38, h.h - 88, 310, 60))
	h.button(action_bar, Rect2(0, 2, 51, 51), "war_guide", "", "book", "circle", "전투 안내", 17, 23)
	(
		h
		. button(action_bar, Rect2(62, 2, 51, 51), "war_hp", "", "heart", "circle", "전체 체력 표시   H", 17, 22)
		. make_active(show_hp)
	)
	if model.mode in [Duel.Mode.SOLO, Duel.Mode.HOTSEAT]:
		h.button(action_bar, Rect2(124, 2, 51, 51), "war_undo", "", "undo", "circle", "명령 무르기   Ctrl+Z", 17, 23).disabled = (
			not model.can_undo() or busy
		)
	if model.mode == Duel.Mode.ONLINE:
		h.button(action_bar, Rect2(124, 2, 51, 51), "war_copy", "", "copy", "circle", "방 코드 복사", 17, 23)
		S.caption(action_bar, Rect2(190, 6, 154, 46), "관전 %d명" % model.watch_count, 17, S.GOLD, S.STRONG)
	if not g.last.is_empty():
		var text := "턴 종료"
		if g.last.from >= 0:
			text = (
				Board.TITLES[g.last.kind]
				+ "   ·   "
				+ (
					Board.SKILL[g.last.kind]
					if g.last.skill
					else Board.coord(g.last.from) + " → " + Board.coord(g.last.target)
				)
			)
		var event = S.block(
			flyout, Rect2(h.w - 268, 116, 231, 56), Color("07111cc5"), 12, Color(TEAM[g.last.side], .33)
		)
		S.icon(event, Rect2(12, 15, 25, 25), "p%d" % g.last.kind if g.last.kind else "check", TEAM[g.last.side])
		S.caption(event, Rect2(47, 6, 175, 44), text, 16, S.TEXT, S.STRONG)
		if g.last.gain:
			S.caption(event, Rect2(0, 58, 231, 36), "거점 점수  +%d" % g.last.gain, 18, S.GOLD, S.STRONG, C)


func _order_card(selected: int, skill: bool, busy: bool):
	var g = model.game
	var team: int = g.turn
	var current: bool = selected >= 0 and g.b[selected] != 0
	var color: Color = TEAM[team]
	var box = S.block(focus_panel, Rect2(0, 0, 248, 340 if current else 288), INK, 17, Color(color, .35), 11)
	S.icon(box, Rect2(19, 20, 24, 26), "bolt", S.GOLD)
	S.caption(box, Rect2(52, 12, 102, 42), "남은 명령", 17, S.TEXT, S.STRONG)
	for i in 2:
		var chip = S.block(box, Rect2(165 + i * 33, 20, 23, 23), Color(S.GOLD, .094), 6, S.LINE)
		S.block(chip, Rect2(6, 6, 11, 11), S.GOLD if i < g.ap else Color("3e4c5b"), 6)
	S.block(box, Rect2(18, 61, 212, 1), S.LINE)
	if not current:
		S.icon(box, Rect2(20, 80, 32, 34), "seals", S.GOLD)
		S.caption(box, Rect2(63, 75, 171, 43), "거점 쟁탈전", 21, S.TEXT, S.STRONG)
		paragraph(box, Rect2(20, 131, 209, 72), "거점 점수 7점을 모으거나\n상대 군주를 쓰러뜨리세요.", 17, S.TEXT)
		S.block(box, Rect2(18, 202, 212, 1), S.LINE)
		var tip = "지휘할 아군 기물을 선택하세요."
		if model.mode == Duel.Mode.REPLAY:
			tip = "화살표로 명령을 하나씩 살펴보세요."
		elif not model.is_human():
			tip = "상대의 명령을 기다리는 중입니다."
		elif g.round_id == 1:
			tip = "첫 턴은 명령 1회입니다.\n아군 기물을 선택하세요."
		paragraph(box, Rect2(20, 219, 210, 60), tip, 16, color)
		return
	var kind := absi(g.b[selected])
	var price: int = Board.COST[kind]
	var ready := model.is_human() and not busy and g.ready(selected)
	var allowed := ready and not g.targets(selected, true).is_empty()
	S.icon(box, Rect2(18, 79, 43, 44), "p%d" % kind, TEAM[signi(g.b[selected])])
	S.caption(
		box, Rect2(72, 70, 152, 41), Board.TITLES[kind] + "   " + Board.coord(selected), 22, S.TEXT, S.STRONG
	)
	S.caption(
		box,
		Rect2(72, 106, 163, 27),
		"체력 %d/%d   공격 %d" % [g.hp[selected], Board.LIFE[kind], Board.ATTACK[kind]],
		15,
		S.GREY,
		S.STRONG
	)
	paragraph(box, Rect2(20, 145, 210, 63), Board.MOVE[kind], 16, S.TEXT)
	var button = h.button(
		box,
		Rect2(17, 198, 214, 51),
		"war_skill",
		Board.SKILL[kind] + "   ·   " + str(price),
		"mana",
		"choice",
		"기술 사용   Q",
		18,
		21
	)
	button.disabled = not allowed
	button.make_active(skill)
	var description: String = Board.EFFECT[kind]
	if ready and not allowed:
		description = "마나가 부족합니다." if price > g.mana[team] else "현재 기술을 사용할 대상이 없습니다."
	paragraph(box, Rect2(19, 263, 211, 66), description, 16, color if skill else S.GREY)


func pause():
	h._modal("war_menu", "전투 메뉴", "menu", 534, 487)
	var note = "진행 상황은 명령마다 저장됩니다."
	if model.mode == Duel.Mode.ONLINE:
		note = "다른 플레이어의 전투는 계속됩니다."
	elif model.mode == Duel.Mode.REPLAY:
		note = "명령을 다시 보며 전장을 자유롭게 살펴보세요."
	S.caption(h.pop, Rect2(33, 108, 468, 43), note, 17, S.GREY, S.BODY, C)
	h.button(h.pop, Rect2(36, 165, 462, 60), "back", "계속하기", "", "gold")
	h.button(h.pop, Rect2(36, 243, 224, 53), "war_guide", "전투 안내", "book")
	h.button(h.pop, Rect2(274, 243, 224, 53), "settings", "설정", "gear")
	if model.mode == Duel.Mode.ONLINE and model.side != 2:
		h.button(h.pop, Rect2(36, 311, 462, 54), "war_surrender", "항복", "flag", "danger")
	elif model.mode in [Duel.Mode.SOLO, Duel.Mode.HOTSEAT]:
		h.button(h.pop, Rect2(36, 311, 462, 54), "war_reset", "다시 시작", "restart")
	else:
		h.button(h.pop, Rect2(36, 311, 462, 54), "war_hp", "체력 표시 전환", "heart")
	h.button(h.pop, Rect2(36, 386, 462, 57), "war_leave", "메인으로", "home", "link")


func confirm(verb: String):
	var words = {
		"reset": ["다시 시작", "현재 전투를 처음부터 다시 시작할까요?"],
		"surrender": ["항복", "이번 전투에서 패배를 인정할까요?"],
		"quit": ["대전 나가기", "전투 중 나가면 패배로 처리됩니다. 나갈까요?"],
		"replace": ["새 전투", "새 전투를 시작하면 기존 자동 저장이 교체됩니다."]
	}
	h._modal("war_confirm_" + verb, words[verb][0], "flag", 580, 302)
	S.caption(h.pop, Rect2(26, 111, 528, 58), words[verb][1], 18, S.TEXT, S.BODY, C)
	h.button(h.pop, Rect2(35, 202, 242, 58), "back", "취소")
	h.button(h.pop, Rect2(294, 202, 251, 58), "war_yes_" + verb, words[verb][0], "", "gold")


func outcome():
	var g = model.game
	var text := "무승부"
	var tone = S.GOLD
	if g.winner:
		text = NAMES[g.winner] + " 승리"
		if model.side in [-1, 1]:
			text = "승리" if model.side == g.winner else "패배"
		tone = TEAM[g.winner]
	h._modal("war_result", "전투 종료", "crown", 624, 619)
	S.caption(h.pop, Rect2(30, 104, 564, 78), text, 45, tone, S.STRONG, C)
	S.caption(h.pop, Rect2(30, 181, 564, 38), g.result + "    ·    %d턴" % g.round_id, 19, S.TEXT, S.BODY, C)
	var plate = S.block(h.pop, Rect2(37, 244, 550, 157), Color("08131d"), 13, S.LINE)
	S.caption(plate, Rect2(179, 8, 115, 34), "점수", 16, S.GREY, S.BODY, C)
	S.caption(plate, Rect2(299, 8, 115, 34), "격파", 16, S.GREY, S.BODY, C)
	S.caption(plate, Rect2(418, 8, 115, 34), "기술", 16, S.GREY, S.BODY, C)
	for team in [1, -1]:
		var y := 43 if team == 1 else 97
		S.icon(plate, Rect2(19, y + 10, 25, 25), "dawn" if team == 1 else "eclipse", TEAM[team])
		S.caption(plate, Rect2(52, y, 125, 45), NAMES[team], 18, TEAM[team], S.STRONG)
		var stats = [g.score[team], g.kills[team], g.casts[team]]
		for j in 3:
			S.caption(plate, Rect2(179 + 119 * j, y, 115, 45), str(stats[j]), 23, S.TEXT, S.STRONG, C)
	var line: String = Board.STAGES[model.stage]
	if model.mode == Duel.Mode.SOLO:
		line += "     ·     " + Duel.LEVELS[model.level] + "     ·     최고 기록  %d / 3" % model.stars[model.stage]
	if model.mode == Duel.Mode.ONLINE and model.ranked and model.side != 2:
		line += "      Elo  %+d" % model.rating_change
	S.caption(h.pop, Rect2(35, 403, 554, 55), line, 17, S.GOLD, S.STRONG, C)
	var primary = "다시 대전"
	if model.mode == Duel.Mode.ONLINE:
		primary = "재대전 요청" if not model.rematch else ("상대 응답 대기" if model.rematch == model.side else "재대전 수락")
		if not model.can_again:
			primary = "상대가 나갔습니다"
	if model.side == 2:
		h.button(h.pop, Rect2(37, 466, 550, 57), "war_leave", "관전 종료", "", "gold")
	else:
		h.button(h.pop, Rect2(37, 466, 550, 57), "war_again", primary, "", "gold").disabled = (
			model.mode == Duel.Mode.ONLINE and (model.rematch == model.side or not model.can_again)
		)
	h.button(h.pop, Rect2(37, 535, 267, 51), "war_review", "다시보기", "history", "link", "", 18).disabled = (
		g.logbook.is_empty()
	)
	if model.side != 2:
		h.button(h.pop, Rect2(321, 535, 266, 51), "war_leave", "메인으로", "home", "link", "", 18)
