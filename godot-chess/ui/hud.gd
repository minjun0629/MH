extends CanvasLayer
const Challenge = preload("res://scripts/challenge.gd")
const Armory = preload("res://scripts/armory.gd")
const Profile = preload("res://scripts/profile.gd")
const PORTRAIT = preload("res://shaders/portrait.gdshader")
const Laurels = preload("res://ui/laurels.gd")
const Graph = preload("res://ui/graph.gd")
const Pace = preload("res://scripts/pace.gd")
const S = preload("res://ui/style.gd")
const Action = preload("res://ui/action.gd")
const FOIL = preload("res://shaders/foil.gdshader")
const THEMES = ["청록 대리석", "월넛", "보라 대리석"]
const ROOMS = ["서재", "왕궁", "비 오는 서재", "산장", "벚꽃 정원"]
const C = HORIZONTAL_ALIGNMENT_CENTER
const R = HORIZONTAL_ALIGNMENT_RIGHT
const L = HORIZONTAL_ALIGNMENT_LEFT
signal requested(key: String)
signal size_update
signal audio_level(channel: String, value: int)
var option_tab := 0
var last_activity := 0
var base := Control.new()
var overlay := Control.new()
var notice := Control.new()
var front: Control
var pop: Control
var controls := {}
var w := 1600.
var h := 900.
var prefs := {}
var journal
var player: Profile
var war_home := true
var war
var draft_name := ""
var draft_avatar := 0
var draft_title := 0
var pending_image: Image
var name_entry: LineEdit
var scene_name := ""
var dialog := ""
var theme_title: Label
var ip_entry: LineEdit
var error_label: Label
var toast_tween: Tween
var hidden := false
var timeline := false
var seat := 0
var player_clocks := {}
var history_scroll: ScrollContainer
var review_graph: Graph
var review_stats: Control
var review_focus: Control
var review_progress: Label
var review_source: Label
var return_report := false


func _ready():
	for n in [base, overlay, notice]:
		add_child(n)
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_resize)
	_resize()


func _resize():
	var rect := get_viewport().get_visible_rect()
	w = rect.size.x
	h = rect.size.y
	size_update.emit()


func _clear(node: Control):
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func button(
	parent: Control,
	rect: Rect2,
	key: String,
	caption: String,
	icon := "",
	type := "regular",
	hint := "",
	fs := 19,
	gs := 23
) -> Button:
	var btn = Action.new()
	btn.name = "Action_" + key
	S.place(parent, btn, rect)
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.font_size = fs
	btn.graphic_size = gs
	btn.setup(caption, icon, type, func(): requested.emit(key), hint)
	controls[key] = btn
	return btn


func _surface(name: String):
	scene_name = name
	_clear(base)
	player_clocks.clear()
	controls.clear()
	front = S.place(base, Control.new(), Rect2(0, 0, w, h))


func _top_controls(game: bool):
	var x = w - 94.
	var y = 34.
	var volume = "mute" if prefs.muted else "speaker"
	var size_icon = "restore" if prefs.fullscreen else "fullscreen"
	button(front, Rect2(x - 116, y, 46, 46), "volume", "", volume, "circle", "소리 켜기 / 끄기   M", 17, 21)
	button(front, Rect2(x - 58, y, 46, 46), "fullscreen", "", size_icon, "circle", "전체 화면   F11", 17, 20)
	button(
		front,
		Rect2(x, y, 46, 46),
		"menu" if game else "settings",
		"",
		"menu" if game else "gear",
		"circle",
		"대국 메뉴   Esc" if game else "설정",
		17,
		22
	)


func update_icons():
	if is_instance_valid(controls.get("volume")):
		controls.volume.symbol = "mute" if prefs.muted else "speaker"
		controls.volume.queue_redraw()
	if is_instance_valid(controls.get("fullscreen")):
		controls.fullscreen.symbol = "restore" if prefs.fullscreen else "fullscreen"
		controls.fullscreen.queue_redraw()
	if is_instance_valid(theme_title):
		theme_title.text = THEMES[prefs.finish]
		theme_icon.texture = S.glyph(["moon", "sun", "crown"][prefs.finish])


func title():
	if war_home and war:
		war.screen.title()
		return
	_surface("title")
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("050b13fa"), Color("07101be7"), Color("08121ba0"), Color("08121b00")],
		[0., .24, .415, .685]
	)
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("04091067"), Color("070b1200"), Color("070b1200"), Color("050a12bb")],
		[0., .185, .67, 1.],
		true
	)
	_top_controls(false)
	_profile_chip()
	button(
		front,
		Rect2(w - 326, h - 174, 273, 55),
		"war_title",
		"왕좌의 결투으로",
		"blades",
		"outline",
		"새 전술 게임으로 돌아가기",
		18,
		21
	)
	var center = clampf(w * .237, 365., 540.)
	var left = round(center - 300.)
	var y = round(h * .5 - 335.)
	var stack := S.place(front, Control.new(), Rect2(left, y, 600, 680))
	S.icon(stack, Rect2(232, 10, 136, 119), "crest", S.GOLD)
	var title_label = S.caption(stack, Rect2(0, 112, 600, 136), "AURUM", 113, S.TEXT, S.DISPLAY, C, 5)
	var gleam = ShaderMaterial.new()
	gleam.shader = FOIL
	gleam.set_shader_parameter("bounds", Vector2(16, 126))
	title_label.material = gleam
	S.caption(stack, Rect2(5, 240, 600, 38), "CHESS", 23, S.GOLD, S.DISPLAY, C, 12)
	for signum in [-1, 1]:
		var edge = 300 + signum * 104
		var start = edge if signum == 1 else edge - 109
		S.block(stack, Rect2(start, 258, 109, 1), Color("ebc58691"))
		S.block(stack, Rect2(edge - 2, 256, 5, 5), S.GOLD, 3)
	button(stack, Rect2(85, 311, 430, 66), "online", "친구와 대국", "globe", "gold", "방 코드로 함께 두기", 22, 27)
	button(stack, Rect2(85, 389, 430, 66), "cpu", "AI 대국", "cpu", "outline", "10단계 컴퓨터 대전", 22, 27)
	button(stack, Rect2(85, 467, 430, 66), "local", "로컬 대국", "players", "outline", "한 기기에서 두 사람", 22, 27)
	var solved := player.solved_day == Challenge.today()
	button(
		stack,
		Rect2(85, 550, 209, 56),
		"puzzle",
		"오늘의 퍼즐",
		"star" if solved else "puzzle",
		"regular",
		"완료한 퍼즐 다시 풀기" if solved else "매일 바뀌는 체크메이트 문제",
		18,
		22
	)
	button(stack, Rect2(306, 550, 209, 56), "archive", "대국 보관함", "archive", "regular", "이어두기와 지난 대국", 18, 22)
	button(stack, Rect2(84, 620, 132, 54), "catalog", "기물 도감", "p2", "link", "3D로 기물 살펴보기", 17, 21)
	S.block(stack, Rect2(219, 637, 1, 19), S.LINE)
	button(stack, Rect2(222, 620, 154, 54), "guide", "플레이 방법", "book", "link", "조작법과 특수 규칙", 17, 19)
	S.block(stack, Rect2(379, 637, 1, 19), S.LINE)
	button(stack, Rect2(382, 620, 130, 54), "exit", "게임 종료", "power", "link", "", 17, 19)
	var deck := S.place(front, Control.new(), Rect2(w - 340., h - 105, 301, 68))
	S.block(deck, Rect2(2, 4, 277, 55), Color("07121cc2"), 28, Color("ebca8a44"))
	button(deck, Rect2(9, 9, 44, 44), "prev_theme", "", "left", "bare", "이전 보드", 16, 18)
	button(deck, Rect2(228, 9, 44, 44), "next_theme", "", "right", "bare", "다음 보드", 16, 18)
	theme_icon = S.icon(
		deck,
		Rect2(69, 20, 22, 22),
		"moon" if prefs.finish == 0 else ("sun" if prefs.finish == 1 else "crown"),
		S.GOLD
	)
	theme_title = S.caption(deck, Rect2(98, 10, 118, 42), THEMES[prefs.finish], 18, S.TEXT, S.BODY, C)


func toast(message: String):
	if toast_tween:
		toast_tween.kill()
	_clear(notice)
	var width = maxf(S.BODY.get_string_size(message, L, -1, 18).x + 68., 216.)
	var item = S.block(
		notice, Rect2(w * .5 - width * .5, h * .805, width, 52), Color("0a1520f2"), 26, S.LINE, 8
	)
	S.caption(item, Rect2(0, 0, width, 52), message, 18, S.TEXT, S.BODY, C)
	toast_tween = create_tween()
	toast_tween.tween_interval(2.25)
	toast_tween.tween_property(item, "modulate:a", 0., .28)
	toast_tween.tween_callback(item.queue_free)


var session
var turn_panel: Control
var players: Control
var log_box: Control
var tools: Control
var offer_bar: Control
var connection_light: Control
var current_view := "free"
var flip := 1
var replay_ply := -1
var hint_strip: Control


func game_view(live, angle_name: String, eye: int):
	session = live
	seat = live.seat
	current_view = angle_name
	flip = eye
	_surface("game")
	theme_title = null
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("030810b8"), Color("03071000"), Color("03071000"), Color("030810df")],
		[0., .18, .8, 1.],
		true
	)
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("02081374"), Color("03101c00"), Color("03101c00"), Color("02081370")],
		[0., .22, .78, 1.]
	)
	_top_controls(true)
	S.icon(front, Rect2(36, 27, 62, 57), "crest", S.GOLD)
	S.caption(front, Rect2(109, 30, 157, 48), "AURUM", 29, S.GOLD, S.DISPLAY, L, 2)
	S.block(front, Rect2(265, 44, 1, 24), S.LINE)
	var identity = "로컬 대국" if not seat else ("호스트" if seat == 1 else "참가자")
	if session.puzzle:
		identity = "오늘의 퍼즐" if session.puzzle.daily else "퍼즐 연습"
	elif session.archived:
		identity = "지난 대국"
	elif session.bot:
		identity = "AI 대국  ·  Lv. %d" % session.bot_level
	if session.wire:
		identity = ("관전  " if seat == 2 else "방  ") + session.join_code
	S.caption(front, Rect2(284, 31, 180, 48), identity, 17, S.TEXT, S.BODY)
	if seat != 0:
		connection_light = S.block(front, Rect2(411 if session.wire else 352, 52, 8, 8), Color.WHITE, 4)
		if session.wire:
			button(front, Rect2(430, 33, 43, 43), "net_copy", "", "copy", "bare", "방 코드 복사", 16, 20)
	turn_panel = S.place(front, Control.new(), Rect2(w * .5 - 234, 24, 468, 62))
	players = S.place(front, Control.new(), Rect2(39, h * .5 - 152, 221, 304))
	log_box = S.place(front, Control.new(), Rect2(w - 259, h * .5 - 174, 220, 348))
	tools = S.place(front, Control.new(), Rect2(w * .5 - 337, h - 86, 674, 60))
	offer_bar = S.place(front, Control.new(), Rect2(w * .5 - 217, 98, 434, 62))
	hint_strip = S.place(front, Control.new(), Rect2(46, h - 78, 375, 44))
	S.icon(hint_strip, Rect2(0, 9, 22, 24), "mouse", S.GREY)
	S.caption(hint_strip, Rect2(33, 0, 320, 42), "우클릭 드래그로 회전    ·    휠로 확대", 16, Color("c5cbd0"))
	var side_buttons := S.place(front, Control.new(), Rect2(w - 234, h - 82, 194, 52))
	if seat == 0:
		button(side_buttons, Rect2(-62, 2, 47, 47), "hint", "", "hint", "circle", "힌트 보기   I", 17, 21)
		button(side_buttons, Rect2(0, 2, 47, 47), "undo", "", "undo", "circle", "한 수 무르기   Ctrl+Z", 17, 21)
	elif seat != 2:
		button(side_buttons, Rect2(0, 2, 47, 47), "draw", "", "handshake", "circle", "무승부 제안", 17, 21)
	button(side_buttons, Rect2(62, 2, 47, 47), "history", "", "history", "circle", "기보 열기 / 닫기   H", 17, 22)
	button(side_buttons, Rect2(124, 2, 47, 47), "zen", "", "hide", "circle", "화면 숨기기   Tab", 17, 22)
	_draw_tools()
	refresh_game()
	front.visible = not hidden


func _draw_tools():
	_clear(tools)
	S.block(tools, Rect2(0, 0, 674, 60), Color("08131dec"), 29, S.LINE, 8)
	button(tools, Rect2(10, 7, 99, 46), "free", "입체", "cube", "tool", "기본 카메라   R", 17, 21)
	button(tools, Rect2(111, 7, 99, 46), "front", "정면", "focus", "tool", "정면 보기   V", 17, 21)
	button(tools, Rect2(215, 7, 99, 46), "top", "탑뷰", "overhead", "tool", "위에서 보기   T", 17, 19)
	button(tools, Rect2(317, 7, 101, 46), "close", "근접", "camera", "tool", "선택한 기물 또는 마지막 수 따라가기   C", 17, 21)
	button(tools, Rect2(421, 7, 102, 46), "flip", "반전", "flip", "tool", "반대편 시점   F", 17, 21)
	S.block(tools, Rect2(535, 16, 1, 28), S.LINE)
	button(tools, Rect2(552, 7, 49, 46), "minus", "", "zoom_out", "tool", "축소", 17, 21)
	button(tools, Rect2(608, 7, 49, 46), "plus", "", "zoom_in", "tool", "확대", 17, 21)
	set_camera(current_view)


func set_camera(view_name: String):
	current_view = view_name
	if scene_name == "game":
		controls.free.make_active(current_view == "free")
		controls.front.make_active(current_view == "front")
		controls.top.make_active(current_view == "top")
		controls.close.make_active(current_view == "close")


func _draw_turn():
	_clear(turn_panel)
	var game = session.game
	var is_check: bool = game.in_check() and not game.result
	var tone = S.ROSE if is_check else S.GOLD
	var caption_text = ("백" if game.turn == 1 else "흑") + " 차례"
	if replay_ply >= 0:
		caption_text = "복기  ·  %d / %d" % [replay_ply, game.moves.size()]
	elif session.state == session.State.LOST:
		caption_text = "연결 종료"
	elif game.result:
		caption_text = game.result.get_slice(" · ", 0)
	elif is_check:
		caption_text += "   ·   체크"
	elif session.bot == game.turn:
		caption_text += "   ·   AI 생각 중"
	elif seat == game.turn:
		caption_text += "   ·   나"
	var extent = S.STRONG.get_string_size(caption_text, C, -1, 24).x
	var inner = extent * .5 + 47.
	for edge in [-1, 1]:
		var tip = 234. + edge * inner
		var span = 62.
		var line = tip if edge > 0 else tip - span
		S.block(turn_panel, Rect2(line, 30, span, 1), Color(tone, .67))
		S.block(turn_panel, Rect2(tip - 2, 28, 5, 5), tone, 3)
	S.icon(turn_panel, Rect2(234. - extent * .5 - 26., 16, 26, 28), "p6", tone)
	S.caption(turn_panel, Rect2(17, 0, 434, 61), caption_text, 24, S.TEXT, S.STRONG, C)


func _player_card(signum: int, y: int):
	var game = session.game
	var active = (
		signum == game.turn and not game.result and replay_ply < 0 and session.state == session.State.LIVE
	)
	var ink = Color("0d1c27ed") if active else Color("08121bca")
	var edge = Color("d4b579ba") if active else Color("aabfda34")
	var panel = S.block(players, Rect2(0, y, 221, 129), ink, 16, edge, 10)
	var white := signum == 1
	var mine: bool = signum == seat or (session.bot and session.bot == -signum)
	var marker := "백" if white else "흑"
	var who := marker
	if mine and not session.archived:
		_badge(panel, Rect2(16, 19, 52, 52), player.avatar, player.portrait)
		who += "  ·  " + player.nickname
	elif seat and session.players.has(signum):
		var card: Dictionary = session.players[signum]
		_badge(panel, Rect2(16, 19, 52, 52), card.avatar)
		who += "  ·  " + card.name
	else:
		var badge = S.block(
			panel, Rect2(18, 20, 49, 49), Color("f4e2bf") if white else Color("1e3041"), 25, Color("d5bb814d")
		)
		S.icon(
			badge,
			Rect2(10, 10, 29, 30),
			"cpu" if session.bot == signum else "p6",
			S.INK if white else Color("dac79f")
		)
		if session.bot == signum:
			who += "  ·  AI"
	var name_tag = S.caption(panel, Rect2(80, 14, 105, 28), who, 17, S.GOLD if active else S.GREY, S.STRONG)
	name_tag.clip_text = true
	name_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	player_clocks[signum] = S.caption(
		panel, Rect2(79, 38, 134, 43), session.time_label(signum), 29, S.TEXT, S.STRONG, L, 1
	)
	if active:
		S.block(panel, Rect2(186, 20, 18, 18), Color("eacf8732"), 9)
		S.block(panel, Rect2(191, 25, 8, 8), S.GOLD, 4)
	S.block(panel, Rect2(19, 84, 183, 1), Color("ded5bc21"))
	var list: Array = game.taken[signum].duplicate()
	list.sort()
	list.reverse()
	if list.is_empty():
		S.caption(panel, Rect2(19, 88, 183, 37), "잡은 기물 없음", 15, Color("95a5b3"))
	else:
		var gain = signum * game.advantage()
		var available = 132. if gain > 0 else 167.
		var dx = minf(20., available / maxi(1, list.size() - 1))
		for k in list.size():
			S.icon(
				panel, Rect2(15. + k * dx, 95, 21, 22), "p%d" % list[k], Color("ead9bd") if active else S.GREY
			)
		if gain > 0:
			S.caption(panel, Rect2(164, 87, 40, 38), "+%d" % gain, 17, S.GOLD, S.STRONG, R)


func clocks():
	if scene_name != "game" or hidden or replay_ply >= 0:
		return
	for color in [1, -1]:
		if player_clocks.has(color):
			var text: String = session.time_label(color)
			if player_clocks[color].text != text:
				player_clocks[color].text = text
				if session.seconds and session.seconds - session.elapsed[color] < 15.:
					player_clocks[color].add_theme_color_override("font_color", S.ROSE)


func _draw_score():
	_clear(players)
	player_clocks.clear()
	_player_card(-flip, 0)
	_player_card(flip, 175)
	S.icon(players, Rect2(28, 142, 19, 19), "time", S.GREY)
	var pace = Pace.describe(session.control)
	S.caption(players, Rect2(58, 130, 138, 44), pace, 16, S.GREY, S.BODY, L)


func _draw_log():
	_clear(log_box)
	controls.history.make_active(timeline)
	log_box.visible = timeline
	if not timeline:
		return
	var game = session.game
	var bg = S.block(log_box, Rect2(0, 0, 220, 348), Color("08131dec"), 16, S.LINE, 12)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	S.icon(bg, Rect2(18, 19, 21, 21), "list", S.GOLD)
	S.caption(bg, Rect2(51, 10, 90, 40), "기보", 19, S.TEXT, S.STRONG)
	button(bg, Rect2(168, 9, 41, 41), "history_close", "", "close", "bare", "기보 닫기", 16, 18)
	S.block(bg, Rect2(17, 59, 186, 1), S.LINE)
	S.caption(bg, Rect2(47, 65, 72, 26), "백", 15, S.GREY, S.BODY, C)
	S.caption(bg, Rect2(124, 65, 72, 26), "흑", 15, S.GREY, S.BODY, C)
	history_scroll = ScrollContainer.new()
	S.place(bg, history_scroll, Rect2(10, 95, 200, 190))
	history_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	history_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var count: int = game.notation.size()
	var body := Control.new()
	body.custom_minimum_size = Vector2(186, maxi(187, ((count + 1) / 2) * 37))
	history_scroll.add_child(body)
	if not count:
		S.caption(body, Rect2(0, 28, 186, 55), "첫 수를 기다리는 중", 16, S.GREY, S.BODY, C)
	for k in count:
		var y := k / 2 * 37
		var x := 37 + 76 * (k % 2)
		if k % 2 == 0:
			S.caption(body, Rect2(3, y, 27, 34), str(k / 2 + 1), 15, S.GREY, S.BODY, C)
		var hot: bool = k + 1 == replay_ply if replay_ply >= 0 else k == count - 1
		var text: String = game.notation[k]
		if seat == 0 or session.state != session.State.LIVE:
			var move = button(
				body,
				Rect2(x, y, 72, 34),
				"ply_%d" % (k + 1),
				text,
				"",
				"tool",
				"이 수의 국면 보기",
				16 if text.length() > 5 else 18
			)
			move.make_active(hot)
		else:
			if hot:
				S.block(body, Rect2(x, y, 72, 34), Color("caab702b"), 6)
			S.caption(body, Rect2(x, y, 72, 34), text, 17, S.GOLD if hot else S.TEXT, S.STRONG, C)
	history_scroll.set_deferred(
		"scroll_vertical", maxi(0, ((replay_ply if replay_ply >= 0 else count) + 1) / 2 * 37 - 188)
	)
	S.block(bg, Rect2(17, 292, 186, 1), S.LINE)
	if session.state == session.State.FINISHED and not game.records.is_empty():
		button(log_box, Rect2(0, 361, 220, 51), "report", "분석으로" if return_report else "대국 분석", "chart")
	if replay_ply >= 0:
		button(bg, Rect2(8, 298, 41, 43), "past", "", "left", "bare", "이전 수", 16, 19)
		button(bg, Rect2(48, 298, 123, 43), "present", "복기 종료", "", "link", "현재 국면으로 돌아가기", 16)
		button(bg, Rect2(171, 298, 41, 43), "future", "", "right", "bare", "다음 수", 16, 19)
	else:
		button(bg, Rect2(14, 298, 192, 43), "copy_moves", "기보 복사", "copy", "link", "표준 기보 복사", 16, 17).disabled = (
			count == 0
		)


func draw_offer():
	if scene_name != "game":
		return
	_clear(offer_bar)
	if not session.offer or seat == 2:
		return
	var bg = S.block(offer_bar, Rect2(0, 0, 434, 62), Color("0c1823f9"), 13, S.LINE, 8)
	if session.offer == seat:
		S.caption(bg, Rect2(23, 0, 265, 62), "무승부를 제안했습니다", 18, S.TEXT, S.BODY)
		button(bg, Rect2(310, 9, 112, 44), "decline", "취소", "", "choice", "", 17)
	else:
		S.caption(bg, Rect2(21, 0, 204, 62), "상대가 무승부를 제안했습니다", 16, S.TEXT, S.BODY)
		button(bg, Rect2(234, 9, 89, 44), "accept", "수락", "", "gold", "", 17)
		button(bg, Rect2(331, 9, 89, 44), "decline", "거절", "", "choice", "", 17)


func refresh_game():
	if scene_name != "game":
		return
	_draw_turn()
	if session.puzzle:
		_puzzle_card()
		return
	_draw_score()
	_draw_log()
	draw_offer()
	if not seat:
		controls.undo.disabled = (
			session.archived or session.game.records.size() < (2 if session.bot == 1 else 1) or replay_ply >= 0
		)
		controls.hint.disabled = not session.can_move() or replay_ply >= 0
	else:
		if seat != 2:
			controls.draw.disabled = session.state != session.State.LIVE
		connection_light.modulate = S.ROSE if session.state == session.State.LOST else S.MINT
	if replay_ply >= 0:
		players.visible = false
	else:
		players.visible = true


func set_hidden(value: bool):
	hidden = value
	front.visible = not hidden


var theme_icon: TextureRect
var last_input := ""
var room_ip := ""
var dialog_error := ""


func dismiss():
	if is_instance_valid(ip_entry):
		last_input = ip_entry.text
	ip_entry = null
	error_label = null
	dialog_error = ""
	dialog = ""
	_clear(overlay)


func _modal(key: String, title_text: String, symbol: String, width: float, height: float, locked := false):
	var fresh := dialog != key
	if fresh and notice.get_child_count():
		if toast_tween:
			toast_tween.kill()
		_clear(notice)
	dismiss()
	dialog = key
	var shade = S.block(overlay, Rect2(0, 0, w, h), Color("02070ed2"))
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	pop = S.block(
		overlay,
		Rect2(round((w - width) * .5), round((h - height) * .5), width, height),
		Color("0c1722fd"),
		21,
		Color("ac8d5cbb"),
		22
	)
	pop.mouse_filter = Control.MOUSE_FILTER_STOP
	S.gradient(pop, Rect2(2, 3, width - 4, 100), [Color("a5c6c913"), Color("36455300")], [0, 1], true)
	S.icon(pop, Rect2(35, 31, 31, 31), symbol, S.GOLD)
	S.caption(pop, Rect2(83, 18, width - 160, 55), title_text, 27, S.TEXT, S.STRONG)
	if not locked:
		button(pop, Rect2(width - 74, 24, 44, 44), "back", "", "close", "bare", "닫기   Esc", 17, 22)
	S.block(pop, Rect2(35, 88, width - 70, 1), S.LINE)
	if fresh and prefs.motion:
		pop.pivot_offset = pop.size * .5
		pop.scale = Vector2(.97, .97)
		pop.modulate.a = 0.
		var tween = pop.create_tween().set_parallel(true)
		tween.tween_property(pop, "modulate:a", 1., .165)
		tween.tween_property(pop, "scale", Vector2.ONE, .19).set_trans(Tween.TRANS_QUART).set_ease(
			Tween.EASE_OUT
		)


func _choose(y: float, labels: Array, prefix: String, index: int, x: float, width: float):
	var step: float = width / labels.size()
	for k in labels.size():
		var b = button(
			pop, Rect2(x + step * k, y, step - 6, 46), prefix + str(k), labels[k], "", "choice", "", 17
		)
		b.make_active(k == index)


func _times(y: float):
	_choose(y, Pace.LABELS, "limit_", Pace.IDS.find(prefs.duration), 37., pop.size.x - 68.)


func update_dock(dt: float):
	if scene_name != "game" or not is_instance_valid(tools):
		return
	var quiet: bool = Time.get_ticks_msec() - last_activity > 3300 and dialog.is_empty() and prefs.fade
	var value := .18 if quiet else 1.
	tools.modulate.a = move_toward(tools.modulate.a, value, dt * (1.5 if quiet else 9.))
	hint_strip.modulate.a = maxf(0., (tools.modulate.a - .18) / .82)


func _volume(y: float, channel: String, label: String):
	S.caption(pop, Rect2(40, y, 395, 40), label, 19, S.TEXT, S.STRONG)
	var display = S.caption(pop, Rect2(477, y, 162, 40), "%d%%" % prefs[channel], 19, S.GOLD, S.STRONG, R)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.value = prefs[channel]
	var rail := S.frame(Color("293b4a"), 6)
	rail.content_margin_top = 3
	rail.content_margin_bottom = 3
	var fill := S.frame(S.GOLD, 6)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", rail)
	for key in ["grabber_area", "grabber_area_highlight"]:
		slider.add_theme_stylebox_override(key, fill)
	S.place(pop, slider, Rect2(40, y + 48, 600, 39))
	slider.mouse_filter = Control.MOUSE_FILTER_STOP
	slider.value_changed.connect(
		func(amount):
			display.text = "%d%%" % int(amount)
			audio_level.emit(channel, int(amount))
	)


func options():
	_modal("settings", "설정", "gear", 682., 688.)
	_choose(112, ["그래픽", "오디오", "플레이"], "tab_", option_tab, 37., 614.)
	match option_tab:
		0:
			S.caption(pop, Rect2(39, 183, 222, 47), "그래픽 품질", 19, S.TEXT, S.STRONG)
			_choose(183, ["기본", "높음"], "gfx_", int(prefs.high), 352., 299.)
			var sections = ["왕좌의 결투   ·   부대 외형", "클래식 체스   ·   기물", "클래식 체스   ·   보드", "클래식 체스   ·   배경"]
			var keys = ["army", "skin", "theme", "ambience"]
			var labels = [Armory.SETS, Armory.SETS, THEMES, ROOMS]
			for k in 4:
				var y := 235 + 84 * k
				S.caption(pop, Rect2(39, y, 605, 34), sections[k], 17, S.GOLD, S.STRONG)
				_choose(y + 34, labels[k], keys[k] + "_", prefs["finish" if k == 2 else keys[k]], 37., 614.)
		1:
			S.caption(pop, Rect2(39, 183, 222, 47), "전체 소리", 19, S.TEXT, S.STRONG)
			_choose(183, ["끄기", "켜기"], "audio_", int(not prefs.muted), 352., 299.)
			_volume(260, "effects", "기물과 전투 효과음")
			_volume(389, "musicvol", "배경 음악")
			S.caption(pop, Rect2(40, 514, 600, 38), "M 키로 모든 소리를 끄거나 켤 수 있습니다.", 17, S.GREY)
		2:
			var cols = ["카메라와 기물 애니메이션", "카메라 도구 자동 숨김", "로컬 대국 자동 반전"]
			var keys = ["motion", "fade", "auto"]
			for k in 3:
				var y := 193. + k * 75.
				S.caption(pop, Rect2(39, y, 316, 46), cols[k], 19, S.TEXT, S.STRONG)
				_choose(y, ["끄기", "켜기"], keys[k] + "_", int(prefs[keys[k]]), 352., 299.)
			S.caption(pop, Rect2(39, 424, 605, 38), "클래식 체스   ·   다음 대국 제한 시간", 18, S.GOLD, S.STRONG)
			_times(478)
			S.caption(pop, Rect2(39, 533, 605, 37), "3+2와 5+3은 수를 둘 때마다 2초와 3초가 추가됩니다.", 16, S.GREY)
	S.block(pop, Rect2(37, 579, 608, 1), S.LINE)
	button(pop, Rect2(37, 601, 608, 54), "back", "완료", "", "gold", "", 19)


func guide():
	_modal("guide", "플레이 방법", "book", 646, 691)
	var rows = [
		["mouse", "기물 이동", "기물과 목적지를 차례로 클릭하거나 드래그하세요."],
		["cube", "자유 시점", "오른쪽 드래그로 회전하고 휠로 확대합니다."],
		["move", "화면 이동", "가운데 버튼으로 드래그합니다. R로 시점을 복원합니다."],
		["overhead", "빠른 조작", "C  근접     T  탑뷰     F  반전     Tab  화면 숨김     H  기보"],
		["crown", "특수 이동", "킹을 두 칸 옮겨 캐슬링합니다. 앙파상과 승격도 가능합니다."],
		["history", "기보와 복기", "로컬 대국이나 종료한 대국의 기보를 눌러 수를 복기합니다."],
		["globe", "네트워크", "같은 Wi-Fi에서 친구가 알려 준 6자리 방 코드를 입력하세요."]
	]
	for i in rows.size():
		var y = 110. + i * 68
		S.icon(pop, Rect2(39, y + 13, 28, 28), rows[i][0], S.GOLD)
		S.caption(pop, Rect2(86, y, 504, 26), rows[i][1], 18, S.TEXT, S.STRONG)
		S.caption(pop, Rect2(86, y + 24, 528, 27), rows[i][2], 16, S.GREY)
	button(pop, Rect2(37, 601, 572, 54), "back", "확인", "", "gold")


func _focus_ip():
	if is_instance_valid(ip_entry) and ip_entry.is_inside_tree():
		ip_entry.grab_focus()


func network(joining: bool, reason := ""):
	_modal("join" if joining else "host", "친구와 대국", "globe", 572, 538)
	button(
		pop,
		Rect2(37, 460, 498, 51),
		"net_classic",
		"관전 · 빠른 대전 · 개인 서버",
		"players",
		"link",
		"실시간 관전과 자동 매칭이 있는 방",
		18,
		22
	)
	_choose(112, ["방 만들기", "참가하기"], "room_", int(joining), 37., 504.)
	if joining:
		S.caption(pop, Rect2(38, 183, 495, 28), "방 코드   ·   6자리", 18, S.GOLD, S.STRONG)
		ip_entry = LineEdit.new()
		S.place(pop, ip_entry, Rect2(37, 224, 351, 58))
		button(
			pop, Rect2(398, 224, 137, 58), "find", "방 찾기", "globe", "regular", "같은 네트워크에서 열린 방을 찾습니다", 17, 20
		)
		ip_entry.mouse_filter = Control.MOUSE_FILTER_STOP
		ip_entry.add_theme_font_override("font", S.BODY)
		ip_entry.add_theme_font_size_override("font_size", 21)
		ip_entry.add_theme_color_override("font_color", S.TEXT)
		ip_entry.add_theme_color_override("caret_color", S.GOLD)
		ip_entry.add_theme_color_override("font_placeholder_color", Color("6a7b8b"))
		var style = S.frame(Color("061019"), 8, Color("b9c4c952"))
		style.content_margin_left = 18.
		style.content_margin_right = 18.
		ip_entry.add_theme_stylebox_override("normal", style)
		ip_entry.add_theme_stylebox_override("focus", S.frame(Color.TRANSPARENT, 8, S.HONEY))
		ip_entry.placeholder_text = "000 000  또는  호스트 IP"
		ip_entry.text = last_input
		ip_entry.max_length = 48
		ip_entry.text_submitted.connect(func(_t): requested.emit("connect"))
		_focus_ip.call_deferred()
		S.caption(pop, Rect2(38, 294, 495, 28), "같은 Wi-Fi의 친구에게 받은 코드를 입력하세요.", 17, S.GREY)
	else:
		S.caption(pop, Rect2(38, 183, 495, 28), "플레이어별 제한 시간", 18, S.GOLD, S.STRONG)
		_times(226)
		S.caption(pop, Rect2(38, 294, 495, 28), "신뢰하는 로컬 네트워크에서 백으로 방을 엽니다.", 17, S.GREY)
	error_label = S.caption(
		pop,
		Rect2(38, 333, 490, 34),
		reason if reason else "직접 연결   ·   UDP 24680",
		16,
		S.ROSE if reason else S.GREY
	)
	dialog_error = reason
	button(
		pop,
		Rect2(37, 389, 498, 60),
		"connect" if joining else "create",
		"대국 참가" if joining else "방 열기",
		"",
		"gold",
		"",
		21
	)


func browse(lan):
	_modal("find", "같은 네트워크의 방", "globe", 572, 548)
	var total: int = lan.rooms.size()
	var status = (
		"열린 방을 찾고 있습니다…" if lan.searching else ("%d개의 방을 찾았습니다." % total if total else "열린 방을 찾지 못했습니다.")
	)
	S.caption(pop, Rect2(38, 105, 500, 35), status, 19, S.GOLD, S.STRONG)
	S.caption(pop, Rect2(38, 144, 500, 29), "친구의 방 코드를 확인한 뒤 선택하면 흑으로 참가합니다.", 16, S.GREY)
	var panel = S.block(pop, Rect2(37, 190, 498, 242), Color("07101a"), 11, S.LINE)
	var view = ScrollContainer.new()
	S.place(panel, view, Rect2(10, 8, 478, 225))
	view.mouse_filter = Control.MOUSE_FILTER_STOP
	view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body = Control.new()
	body.custom_minimum_size = Vector2(460, maxi(total * 57, 224))
	view.add_child(body)
	if not total:
		S.icon(body, Rect2(213, 53, 43, 43), "globe", S.GOLD if lan.searching else S.GREY)
		var detail = (
			"같은 네트워크에서 친구가 방을 열면\n여기에 호스트 주소가 표시됩니다."
			if lan.searching
			else "친구가 방을 열었는지 확인하거나\n호스트 IP를 직접 입력하세요."
		)
		S.caption(body, Rect2(0, 108, 468, 63), detail, 17, S.GREY, S.BODY, C)
	for n in total:
		var room = lan.rooms[n]
		var pace = Pace.describe(room.seconds)
		button(
			body,
			Rect2(1, n * 57 + 1, 458, 51),
			"near_%d" % n,
			"%s    ·    %s" % [room.code, pace],
			"globe",
			"outline",
			"이 방에 흑으로 참가",
			18,
			20
		)
	button(pop, Rect2(37, 457, 239, 56), "back", "코드 입력")
	button(pop, Rect2(289, 457, 246, 56), "find", "다시 찾기", "", "gold", "", 19).disabled = lan.searching


func lookup(code: String):
	_modal("lookup", "방 찾는 중", "globe", 540, 330, true)
	S.caption(pop, Rect2(30, 103, 480, 64), code, 38, S.GOLD, S.STRONG, C, 6)
	S.caption(pop, Rect2(30, 178, 480, 36), "같은 네트워크에 있는 방을 찾고 있습니다.", 18, S.GREY, S.BODY, C)
	button(pop, Rect2(45, 243, 450, 54), "back", "취소")


func waiting(host: bool, address: String, code := ""):
	room_ip = address
	var has_code = host and not code.is_empty()
	_modal(
		"waiting",
		"친구 초대" if has_code else ("참가 대기 중" if host else "연결 중"),
		"globe",
		574,
		449 if has_code else 348,
		true
	)
	if has_code:
		S.caption(pop, Rect2(36, 106, 502, 36), "같은 네트워크의 친구에게 방 코드를 알려주세요.", 18, S.TEXT, S.BODY, C)
		var frame = S.block(pop, Rect2(45, 161, 484, 96), Color("07101a"), 12, S.LINE)
		S.caption(frame, Rect2(17, 0, 385, 95), code.left(3) + " " + code.right(3), 49, S.GOLD, S.STRONG, C, 6)
		button(frame, Rect2(405, 24, 48, 48), "copy_code", "", "copy", "circle", "방 코드 복사")
		S.caption(pop, Rect2(47, 273, 414, 38), "호스트 IP      " + address, 17, S.GREY, S.BODY, C)
		button(pop, Rect2(454, 269, 46, 46), "copy_ip", "", "copy", "bare", "주소 복사", 16, 19)
		S.caption(pop, Rect2(37, 314, 500, 29), "호스트 백   ·   참가자 흑   ·   참가 대기 중", 16, S.GOLD, S.BODY, C)
	else:
		S.caption(
			pop,
			Rect2(36, 106, 502, 36),
			"방 검색을 사용할 수 없습니다. 호스트 IP를 공유하세요." if host else "호스트의 응답을 기다립니다.",
			18,
			S.TEXT,
			S.BODY,
			C
		)
		S.caption(pop, Rect2(44, 153, 481, 57), address, 23, S.GOLD, S.STRONG, C)
		if host:
			button(pop, Rect2(466, 154, 45, 45), "copy_ip", "", "copy", "bare", "주소 복사")
		S.caption(pop, Rect2(35, 218, 504, 28), "UDP 24680   ·   호스트 백 / 참가자 흑", 16, S.GREY, S.BODY, C)
	button(pop, Rect2(45, pop.size.y - 85, 484, 51), "cancel_wait", "취소")


func pause_screen():
	if session.puzzle:
		if session.state == session.State.FINISHED:
			puzzle_result()
			return
		_modal("menu", "체스 퍼즐", "puzzle", 526, 426)
		S.caption(pop, Rect2(34, 101, 458, 49), "매일 한국 시간 자정에 새 문제가 열립니다.", 17, S.GREY, S.BODY, C)
		button(pop, Rect2(36, 163, 454, 59), "resume", "계속 풀기", "", "gold")
		button(pop, Rect2(36, 239, 219, 54), "puzzle_reset", "다시 풀기", "restart")
		button(pop, Rect2(271, 239, 219, 54), "settings", "설정", "gear")
		button(pop, Rect2(36, 319, 454, 55), "home", "메인으로", "home", "link")
		return
	if session.state == session.State.FINISHED:
		outcome()
		return
	if session.state == session.State.LOST:
		disconnected()
		return
	_modal("menu", "대국 메뉴", "menu", 532, 581)
	S.caption(
		pop,
		Rect2(36, 103, 460, 34),
		"네트워크 대국의 시계는 계속 흐릅니다." if seat else "로컬 대국이 일시 정지되었습니다.",
		18,
		S.GREY,
		S.BODY,
		C
	)
	button(pop, Rect2(36, 157, 460, 61), "resume", "대국 계속하기", "", "gold", "", 21)
	button(pop, Rect2(36, 235, 222, 55), "settings", "설정", "gear")
	button(pop, Rect2(274, 235, 222, 55), "guide", "플레이 방법", "book")
	button(
		pop,
		Rect2(36, 304, 222, 55),
		"draw_menu",
		("제안 취소" if session.offer == seat else ("제안 수락" if session.offer else "무승부 제안")) if seat else "무승부 합의",
		"handshake"
	)
	button(pop, Rect2(274, 304, 222, 55), "resign", "기권", "flag", "danger")
	if seat == 2:
		controls.draw_menu.disabled = true
		controls.resign.disabled = true
	if seat:
		button(pop, Rect2(36, 373, 460, 53), "history_menu", "기보 보기", "history")
	else:
		button(pop, Rect2(36, 373, 222, 53), "save", "대국 저장", "save")
		button(pop, Rect2(274, 373, 222, 53), "restart", "새로 시작", "restart")
	S.block(pop, Rect2(36, 452, 460, 1), S.LINE)
	button(pop, Rect2(36, 475, 460, 59), "home" if seat == 2 else "leave", "메인으로 돌아가기", "home", "link")


func confirm(what: String):
	var names = {
		"restart": ["새 대국", "restart", "현재 판을 정리하고 다시 시작할까요?", "다시 시작"],
		"leave": ["대국 나가기", "home", "연결과 현재 대국을 종료할까요?" if seat else "현재 대국을 종료하고 메인으로 갈까요?", "나가기"],
		"resign": ["기권", "flag", "기권하면 상대가 승리합니다. 기권할까요?", "기권"],
		"draw":
		["무승부", "handshake", "상대에게 무승부를 제안할까요?" if seat else "두 사람 모두 무승부에 동의하나요?", "제안" if seat else "동의"],
		"exit": ["게임 종료", "power", "Aurum Chess를 종료할까요?", "종료"]
	}
	var line = names[what]
	_modal("confirm_" + what, line[0], line[1], 520, 298)
	S.caption(pop, Rect2(25, 106, 470, 59), line[2], 19, S.TEXT, S.BODY, C)
	button(pop, Rect2(36, 201, 216, 58), "back", "취소")
	button(pop, Rect2(268, 201, 216, 58), "yes_" + what, line[3], "", "gold")


func promotion():
	_modal("promotion", "폰 승격", "crown", 568, 305)
	S.caption(pop, Rect2(37, 104, 491, 39), "승격할 기물을 선택하세요.", 19, S.GREY, S.BODY, C)
	for i in 4:
		var k = 5 - i
		button(
			pop,
			Rect2(36 + i * 126, 167, 116, 87),
			"promote_%d" % k,
			["퀸", "룩", "비숍", "나이트"][i],
			"p%d" % k,
			"regular",
			"",
			18,
			27
		)


func outcome(celebrate := false):
	var game = session.game
	_modal("result", "대국 종료", "crown", 574, 560)
	var words = game.result.split(" · ")
	if session.ranked and seat != 2:
		words.append("Elo  %+d" % session.rating_change)
	if game.winner:
		var laurel := Laurels.new()
		S.place(pop, laurel, Rect2(0, 106, 574, 108))
		if celebrate and prefs.motion:
			laurel.play()
	S.caption(pop, Rect2(0, 110, 574, 63), words[0], 41, S.GOLD, S.STRONG, C)
	S.caption(pop, Rect2(0, 175, 574, 40), " · ".join(words.slice(1)), 20, S.TEXT, S.BODY, C)
	var stats = S.block(pop, Rect2(36, 235, 502, 89), Color("08121c"), 12, S.LINE)
	var times := maxf(
		0., session.elapsed[1] + session.elapsed[-1] + Pace.increment(session.control) * game.records.size()
	)
	var items = [
		["전체 수", str((game.records.size() + 1) / 2)],
		["대국 시간", "%02d:%02d" % [int(times) / 60, int(times) % 60]],
		["잡힌 기물", str(game.taken[1].size() + game.taken[-1].size())]
	]
	for k in 3:
		if k:
			S.block(stats, Rect2(167 * k, 17, 1, 55), S.LINE)
		S.caption(stats, Rect2(167 * k, 8, 167, 31), items[k][0], 16, S.GREY, S.BODY, C)
		S.caption(stats, Rect2(167 * k, 35, 167, 42), items[k][1], 25, S.TEXT, S.STRONG, C)
	var text = "다시 대국"
	if seat:
		if session.rematch == seat:
			text = "상대 응답 대기 중"
		elif session.rematch == -seat:
			text = "재대국 수락"
		else:
			text = "재대국 요청"
	if session.archived or seat == 2 or not session.can_again:
		button(pop, Rect2(36, 350, 502, 61), "report", "대국 분석", "chart", "gold").disabled = (
			game.records.is_empty()
		)
		button(pop, Rect2(36, 427, 244, 55), "review", "복기하기", "history")
		button(pop, Rect2(294, 427, 244, 55), "copy_moves", "기보 복사", "copy")
		button(pop, Rect2(82, 487, 410, 51), "home", "메인으로", "home", "link", "", 18)
		return
	var again = button(pop, Rect2(36, 350, 502, 61), "again", text, "", "gold", "", 21)
	again.disabled = (seat != 0 and session.rematch == seat)
	var report_button = button(pop, Rect2(36, 427, 244, 55), "report", "대국 분석", "chart")
	report_button.disabled = game.records.is_empty()
	button(pop, Rect2(294, 427, 244, 55), "review", "복기하기", "history")
	button(pop, Rect2(82, 487, 410, 51), "home", "메인으로", "home", "link", "", 18)


func report(data, source: String):
	_modal("report", "대국 분석", "chart", 808, 726)
	review_progress = S.caption(pop, Rect2(362, 22, 354, 48), "", 17, S.GOLD, S.STRONG, R)
	review_source = S.caption(pop, Rect2(342, 101, 429, 32), "", 15, S.GREY, S.BODY, R)
	S.caption(pop, Rect2(37, 101, 268, 32), "백의 예상 승률", 18, S.TEXT, S.STRONG)
	for k in 3:
		S.caption(pop, Rect2(30, 140 + 79 * k, 51, 26), ["100%", "50%", "0%"][k], 15, S.GREY, S.BODY, R)
	review_graph = Graph.new()
	review_graph.data = data
	S.place(pop, review_graph, Rect2(97, 153, 670, 158))
	review_graph.mouse_filter = Control.MOUSE_FILTER_STOP
	review_graph.picked.connect(func(index): requested.emit("focus_%d" % index))
	review_focus = S.place(pop, Control.new(), Rect2(36, 335, 736, 85))
	review_stats = S.place(pop, Control.new(), Rect2(36, 438, 736, 142))
	S.caption(
		pop, Rect2(36, 580, 736, 40), "그래프를 눌러 한 수씩 살펴보세요. 정확도는 예상 승률의 하락 폭을 바탕으로 계산합니다.", 16, S.GREY, S.BODY, C
	)
	button(pop, Rect2(36, 635, 210, 55), "back_result", "대국 결과", "crown")
	button(pop, Rect2(259, 635, 222, 55), "report_next", "다음 실수", "right")
	button(pop, Rect2(494, 635, 278, 55), "show_best", "추천 수 보기", "hint", "gold")
	update_report(data, source)


func update_report(data, source: String):
	if dialog != "report":
		return
	review_progress.text = (
		"분석 완료  ·  %d수" % ((data.length + 1) / 2)
		if data.complete()
		else "분석 중   %d / %d" % [data.grades.size(), data.length]
	)
	review_source.text = source + ("   ·   기물 점수 기반 간이 분석" if source == "Aurum" else "   ·   엔진 평가 기준 추정치")
	review_graph.queue_redraw()
	_clear(review_focus)
	_clear(review_stats)
	var band = S.block(review_focus, Rect2(0, 0, 736, 85), Color("172633"), 10, S.LINE)
	var k: int = data.cursor
	controls.show_best.disabled = k < 0 or data.suggestions[k].length() < 4
	controls.report_next.disabled = data.grades.size() < 2 or data.grades.max() < 2
	if k < 0:
		S.caption(band, Rect2(0, 10, 736, 65), "첫 번째 국면을 분석하고 있습니다.", 18, S.GOLD, S.BODY, C)
	else:
		var grade: int = data.grades[k]
		var move: String = "%d%s  %s" % [k / 2 + 1, "." if k % 2 == 0 else "...", session.game.notation[k]]
		var uci: String = data.suggestions[k]
		var suggested: String = (
			uci.left(2)
			+ " → "
			+ uci.substr(2, 2)
			+ (" = " + uci.right(1).to_upper() if uci.length() == 5 else "")
		)
		S.caption(band, Rect2(64, 9, 151, 67), move, 24, S.TEXT, S.STRONG)
		S.caption(band, Rect2(215, 9, 110, 67), data.NAMES[grade], 20, Graph.TONES[grade], S.STRONG)
		S.caption(band, Rect2(327, 7, 154, 30), "백 예상 승률", 15, S.GREY)
		S.caption(
			band,
			Rect2(327, 34, 175, 40),
			"%.0f%% → %.0f%%" % [data.probabilities[k], data.probabilities[k + 1]],
			20,
			S.TEXT,
			S.STRONG
		)
		S.caption(band, Rect2(519, 7, 152, 30), "추천 수", 15, S.GREY)
		S.caption(band, Rect2(519, 34, 165, 40), suggested, 20, S.GOLD, S.STRONG)
		button(band, Rect2(7, 16, 45, 53), "focus_%d" % (k - 1), "", "left", "bare", "이전 수").disabled = k == 0
		button(band, Rect2(684, 16, 45, 53), "focus_%d" % (k + 1), "", "right", "bare", "다음 수").disabled = (
			k + 1 == data.grades.size()
		)
	S.block(review_stats, Rect2(0, 39, 736, 1), S.LINE)
	S.block(review_stats, Rect2(0, 89, 736, 1), Color("ffffff10"))
	S.caption(review_stats, Rect2(111, 0, 120, 32), "정확도", 16, S.GREY, S.BODY, C)
	for i in 5:
		S.caption(review_stats, Rect2(249 + 96 * i, 0, 96, 32), data.NAMES[i], 16, Graph.TONES[i], S.BODY, C)
	for side in 2:
		var y := 44 + 50 * side
		S.icon(review_stats, Rect2(10, y + 9, 24, 24), "crown", S.TEXT if not side else S.GREY)
		S.caption(review_stats, Rect2(45, y, 52, 40), ["백", "흑"][side], 18, S.TEXT, S.STRONG)
		S.caption(review_stats, Rect2(111, y, 120, 40), data.accuracy(side), 21, S.GOLD, S.STRONG, C)
		for i in 5:
			S.caption(
				review_stats, Rect2(249 + 96 * i, y, 96, 40), str(data.totals[side][i]), 20, S.TEXT, S.STRONG, C
			)


func disconnected():
	_modal("lost", "연결 종료", "globe", 516, 308)
	S.caption(pop, Rect2(20, 103, 476, 72), "상대와의 연결이 끊겼습니다.\n마지막 국면과 기보를 확인할 수 있습니다.", 19, S.GREY, S.BODY, C)
	button(pop, Rect2(36, 211, 214, 57), "review", "기보 보기")
	button(pop, Rect2(266, 211, 214, 57), "home", "메인으로", "", "gold")


func catalog(book):
	_surface("catalog")
	theme_title = null
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("050d17fc"), Color("06131df3"), Color("07121bd7"), Color("07121b00")],
		[0., .205, .321, .521]
	)
	S.gradient(
		front,
		Rect2(0, 0, w, h),
		[Color("080f184d"), Color("060c1400"), Color("060c1400"), Color("030812ed")],
		[0., .17, .75, 1.],
		true
	)
	button(front, Rect2(47, 37, 140, 50), "home", "메인으로", "left", "link", "메인으로   Esc", 18, 21)
	button(front, Rect2(w - 100, 33, 48, 48), "home_exit", "", "close", "circle", "도감 닫기   Esc", 18, 23)
	var origin = roundi(w * .078)
	var box = S.place(front, Control.new(), Rect2(origin, h * .49 - 284, 500, 570))
	S.icon(box, Rect2(0, 0, 29, 29), "book", S.GOLD)
	S.caption(box, Rect2(43, -4, 319, 36), "기물 도감   /   0%d  —  06" % book.kind, 18, S.GOLD, S.STRONG, L, 1)
	S.caption(box, Rect2(-3, 48, 510, 116), book.EN[book.kind].to_upper(), 82, S.TEXT, S.DISPLAY, L, 3)
	S.caption(box, Rect2(0, 161, 280, 53), book.KR[book.kind], 34, S.GOLD, S.STRONG, L)
	S.block(box, Rect2(1, 237, 390, 1.5), S.LINE)
	var text = S.caption(box, Rect2(0, 257, 445, 110), book.NOTES[book.kind], 21, Color("dce1e9"), S.BODY, L)
	text.add_theme_constant_override("line_spacing", 9)
	for i in 2:
		var toggle = button(
			box, Rect2(i * 179., 392, 168, 51), "stone_%d" % i, ["백", "흑"][i], "p6", "choice", "", 19, 22
		)
		toggle.make_active((i == 0) == (book.side == 1))
	button(
		box,
		Rect2(0, 464, 347, 62),
		"diagram",
		"기물 크게 보기" if book.diagram else "이동 범위 보기",
		"cube" if book.diagram else "overhead",
		"outline",
		"",
		20,
		23
	)
	var guide_line = "빈 판에서 이동할 수 있는 칸입니다." if book.diagram else "드래그로 회전   ·   휠로 확대"
	if book.kind == 1 and book.diagram:
		guide_line = "민트색은 전진, 붉은색은 잡는 칸입니다."
	S.caption(box, Rect2(0, 548, 418, 31), guide_line, 17, S.GREY, S.BODY, L)
	var group = S.place(front, Control.new(), Rect2(w * .5 - 452, h - 113, 904, 74))
	S.block(group, Rect2(0, 0, 904, 74), Color("08131df5"), 16, S.LINE, 11)
	for i in 6:
		var tab = button(
			group,
			Rect2(12 + i * 148, 10, 140, 54),
			"figure_%d" % (i + 1),
			book.KR[i + 1],
			"p%d" % (i + 1),
			"tool",
			"",
			18,
			26
		)
		tab.make_active(book.kind == i + 1)


func computer():
	_modal("cpu", "AI 대국", "cpu", 688, 602)
	S.caption(pop, Rect2(38, 106, 300, 38), "난이도", 20, S.TEXT, S.STRONG)
	var label = ["입문", "초급", "초급", "중급", "중급", "고급", "고급", "상급", "전문가", "마스터"][prefs.level - 1]
	S.caption(
		pop, Rect2(332, 106, 316, 38), "Lv. %02d   ·   %s" % [prefs.level, label], 19, S.GOLD, S.STRONG, R
	)
	_choose(158, ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"], "level_", prefs.level - 1, 37, 620)
	S.caption(pop, Rect2(38, 223, 427, 39), "내 기물", 19, S.TEXT, S.STRONG)
	_choose(269, ["백으로 시작", "흑으로 시작", "무작위"], "color_", prefs.color, 37, 620)
	S.caption(
		pop, Rect2(38, 333, 530, 37), "제한 시간    ·    " + Pace.describe(prefs.duration), 19, S.TEXT, S.STRONG
	)
	_times(386)
	S.caption(pop, Rect2(38, 445, 608, 32), "대국 중 I 키를 누르면 추천 수를 체스판에 표시합니다.", 17, S.GREY, S.BODY, C)
	button(pop, Rect2(37, 505, 614, 62), "cpu_start", "대국 시작", "play", "gold", "", 21, 22)


func archive(tab: int, page: int):
	_modal("archive", "대국 보관함", "archive", 744, 716)
	_choose(110, ["이어두기", "지난 대국"], "shelf_", tab, 36., 678.)
	var list: Array = journal.list_for(tab)
	var note = "종료한 최근 20판을 복기하거나 엔진으로 분석할 수 있습니다." if tab else "로컬과 AI 대국은 매 수 자동 저장됩니다. 직접 저장한 5판도 보관합니다."
	S.caption(pop, Rect2(36, 162, 672, 41), note, 16, S.GREY)
	if list.is_empty():
		S.icon(pop, Rect2(336, 304, 72, 72), "archive", S.HONEY)
		S.caption(
			pop,
			Rect2(36, 398, 672, 41),
			"아직 종료한 대국이 없습니다." if tab else "저장된 대국이 없습니다.",
			21,
			S.TEXT,
			S.STRONG,
			C
		)
	for i in 5:
		var index := page * 5 + i
		if index >= list.size():
			break
		var item: Dictionary = list[index]
		var row = S.block(pop, Rect2(36, 212 + i * 81, 672, 71), Color("12212f"), 10, S.LINE)
		var icon = "globe" if item.side else ("cpu" if item.bot else "players")
		var mode = "친구 대국" if item.side else ("AI  ·  Lv. %d" % item.level if item.bot else "로컬 대국")
		S.icon(row, Rect2(19, 20, 31, 31), icon, S.GOLD)
		S.caption(
			row, Rect2(68, 5, 255, 34), mode + "    ·    " + Pace.label(int(item.control)), 18, S.TEXT, S.STRONG
		)
		S.caption(
			row, Rect2(68, 36, 288, 26), item.date + "   ·   %d수" % ((item.moves.size() + 1) / 2), 15, S.GREY
		)
		var detail: String = (
			item.result.get_slice(" · ", 0)
			if tab
			else ("자동 저장" if index == 0 and not journal.recent.is_empty() else "직접 저장")
		)
		S.caption(
			row, Rect2(359, 15, 155, 42), detail, 17, S.MINT if detail == "자동 저장" else S.GOLD, S.STRONG, C
		)
		button(row, Rect2(529, 12, 128, 47), "load_%d" % index, "복기" if tab else "이어두기", "", "outline", "", 17)
	var pages := maxi(1, ceili(list.size() / 5.))
	if pages > 1:
		button(pop, Rect2(247, 628, 60, 54), "page_%d" % (page - 1), "", "left", "bare", "이전 페이지").disabled = (
			page <= 0
		)
		S.caption(pop, Rect2(313, 628, 118, 54), "%d / %d" % [page + 1, pages], 18, S.GOLD, S.STRONG, C)
		button(pop, Rect2(437, 628, 60, 54), "page_%d" % (page + 1), "", "right", "bare", "다음 페이지").disabled = (
			page + 1 >= pages
		)
	else:
		button(pop, Rect2(262, 628, 220, 54), "back", "돌아가기", "", "link")


func _badge(parent: Control, box: Rect2, choice: int, image: Texture2D = null):
	var d := box.size.x
	var inks = [
		Color("183347"), Color("593428"), Color("184444"), Color("383157"), Color("334723"), Color("473c31")
	]
	var rim := S.block(parent, box, inks[maxi(0, choice)], ceili(d * .5), S.HONEY)
	var inside := Rect2(3, 3, d - 6, d - 6)
	if choice < 0 and image:
		var photo := TextureRect.new()
		photo.texture = image
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.material = ShaderMaterial.new()
		photo.material.shader = PORTRAIT
		S.place(rim, photo, inside)
	else:
		S.block(rim, inside, Color.TRANSPARENT, ceili(d * .5), S.LINE)
		S.icon(rim, Rect2(d * .24, d * .23, d * .52, d * .52), Profile.EMBLEMS[maxi(0, choice)], S.GOLD)


func _profile_chip():
	var chip = button(front, Rect2(44, 27, 282, 68), "profile", "", "", "circle", "내 프로필과 업적")
	_badge(chip, Rect2(8, 8, 52, 52), player.avatar, player.portrait)
	var nick := S.caption(chip, Rect2(75, 4, 171, 32), player.nickname, 19, S.TEXT, S.STRONG)
	nick.clip_text = true
	nick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	S.caption(
		chip,
		Rect2(75, 32, 199, 28),
		Profile.MEDALS[player.title][0] + "   ·   Elo %d" % player.rating,
		15,
		S.GOLD
	)
	S.icon(chip, Rect2(241, 20, 23, 26), "award", S.GOLD)
	if not player.earned.is_empty():
		S.block(chip, Rect2(263, 9, 9, 9), S.MINT, 5)


func field(parent: Control, rect: Rect2, text: String, hint: String, limit: int) -> LineEdit:
	var line := LineEdit.new()
	S.place(parent, line, rect)
	line.mouse_filter = Control.MOUSE_FILTER_STOP
	line.add_theme_font_override("font", S.BODY)
	line.add_theme_font_size_override("font_size", 20)
	line.add_theme_color_override("font_color", S.TEXT)
	line.add_theme_color_override("caret_color", S.GOLD)
	line.add_theme_color_override("font_placeholder_color", Color("788896"))
	var style := S.frame(Color("061019"), 8, Color("b9c4c952"))
	style.content_margin_left = 16
	style.content_margin_right = 16
	line.add_theme_stylebox_override("normal", style)
	line.add_theme_stylebox_override("focus", S.frame(Color.TRANSPARENT, 8, S.HONEY))
	line.max_length = limit
	line.placeholder_text = hint
	line.text = text
	return line


func profile_view(fresh := false):
	if fresh:
		draft_name = player.nickname
		draft_avatar = player.avatar
		draft_title = player.title
		pending_image = null
		player.earned.clear()
	_modal("profile", "내 프로필", "user", 928, 706)
	var left := S.block(pop, Rect2(36, 112, 300, 468), Color("08131e"), 14, S.LINE)
	var photo := ImageTexture.create_from_image(pending_image) if pending_image else player.portrait
	_badge(left, Rect2(101, 22, 98, 98), draft_avatar, photo)
	S.caption(left, Rect2(0, 124, 300, 37), Profile.MEDALS[draft_title][0], 20, S.GOLD, S.STRONG, C)
	name_entry = field(left, Rect2(18, 173, 264, 51), draft_name, "닉네임", 12)
	name_entry.text_changed.connect(func(value): draft_name = value)
	name_entry.text_submitted.connect(func(_value): requested.emit("profile_save"))
	for i in 6:
		var emblem = button(
			left,
			Rect2(18 + 44 * i, 242, 41, 46),
			"avatar_%d" % i,
			"",
			Profile.EMBLEMS[i],
			"choice",
			"문장 선택",
			17,
			23
		)
		emblem.make_active(i == draft_avatar)
	button(left, Rect2(18, 305, 264, 50), "pick_photo", "사진 가져오기", "user", "regular", "PNG나 JPG 열기", 17)
	S.caption(left, Rect2(0, 356, 300, 40), "사진은 내 기기에서만 보입니다.", 15, S.GREY, S.BODY, C)
	S.block(left, Rect2(18, 402, 264, 1), S.LINE)
	S.caption(
		left,
		Rect2(18, 406, 264, 54),
		"Elo  %d     ·     %d판     ·     퍼즐 %d" % [player.rating, player.matches, player.puzzles],
		17,
		S.GOLD,
		S.STRONG,
		C
	)
	S.caption(pop, Rect2(363, 108, 343, 40), "업적과 칭호", 22, S.TEXT, S.STRONG)
	S.caption(
		pop,
		Rect2(698, 108, 193, 40),
		"%d / %d" % [player.medals.size(), Profile.MEDALS.size()],
		18,
		S.GOLD,
		S.STRONG,
		R
	)
	for n in Profile.MEDALS.size():
		var item: Array = Profile.MEDALS[n]
		var unlock := n in player.medals
		var x := 361 + 270 * (n % 2)
		var y := 159 + 85 * (n / 2)
		var tile := button(pop, Rect2(x, y, 260, 76), "medal_%d" % n, "", "", "choice")
		tile.disabled = not unlock
		tile.make_active(draft_title == n)
		S.icon(tile, Rect2(17, 23, 31, 31), item[2], S.GOLD if unlock else Color("526373"))
		S.caption(tile, Rect2(62, 8, 189, 33), item[0], 18, S.TEXT if unlock else S.GREY, S.STRONG)
		S.caption(tile, Rect2(62, 39, 187, 26), item[1], 15, S.MINT if unlock else Color("81919e"))
		if draft_title == n:
			S.icon(tile, Rect2(228, 12, 20, 20), "check", S.GOLD)
	S.block(pop, Rect2(36, 603, 856, 1), S.LINE)
	S.caption(pop, Rect2(38, 623, 531, 51), "달성한 업적을 선택하면 칭호를 바꿀 수 있습니다.", 17, S.GREY)
	button(pop, Rect2(626, 624, 266, 53), "profile_save", "프로필 저장", "save", "gold", "", 19, 22)


func _puzzle_card():
	var task = session.puzzle
	_clear(players)
	controls.undo.visible = false
	controls.history.visible = false
	if is_instance_valid(controls.get("hint")):
		controls.hint.visible = false
	var bg = S.block(players, Rect2(0, 14, 224, 277), Color("091622f4"), 17, S.LINE, 10)
	var tag = "오늘의 퍼즐" if task.daily else "퍼즐 연습"
	S.icon(bg, Rect2(21, 20, 23, 23), "puzzle", S.GOLD)
	S.caption(bg, Rect2(55, 12, 146, 40), tag + "   %02d" % (task.index + 1), 17, S.GOLD, S.STRONG)
	S.block(bg, Rect2(19, 64, 185, 1), S.LINE)
	S.caption(bg, Rect2(0, 73, 224, 49), "%d수 메이트" % task.length(), 26, S.TEXT, S.STRONG, C)
	var label = "백으로 두세요" if task.side == 1 else "흑으로 두세요"
	if session.state == session.State.FINISHED:
		label = "해결 완료"
	elif task.side != session.game.turn:
		label = "상대의 응수"
	S.caption(bg, Rect2(0, 118, 224, 37), label, 18, S.GREY, S.BODY, C)
	for k in task.length():
		var span = 180. / task.length()
		S.block(bg, Rect2(24 + k * span, 169, span - 4, 5), S.MINT if task.step > k * 2 else Color("384657"), 3)
	if session.state == session.State.FINISHED:
		button(bg, Rect2(20, 198, 184, 54), "puzzle_more", "다음 퍼즐", "play", "regular", "", 18)
	else:
		button(bg, Rect2(20, 198, 184, 54), "hint", "힌트 보기", "hint", "regular", "추천 수 보기   I", 18).disabled = not (
			session.can_move()
		)


func puzzle_result():
	var task = session.puzzle
	_modal("solved", "퍼즐 완료", "puzzle", 570, 532)
	var daily: bool = task.daily
	S.icon(pop, Rect2(250, 109, 70, 70), "award" if daily else "star", S.GOLD)
	S.caption(pop, Rect2(36, 189, 498, 57), "체크메이트!", 35, S.GOLD, S.STRONG, C)
	S.caption(pop, Rect2(36, 249, 498, 45), task.notation(), 24, S.TEXT, S.STRONG, C)
	S.caption(
		pop,
		Rect2(36, 295, 498, 42),
		"다시 시도 %d회      ·      힌트 %d회" % [task.misses, task.hints],
		17,
		S.GREY,
		S.BODY,
		C
	)
	S.caption(
		pop,
		Rect2(36, 336, 498, 38),
		"%d일 연속 해결   ·   내일 다시 만나요" % player.streak if daily else "오늘의 퍼즐과 별도로 연습하는 문제입니다.",
		17,
		S.MINT,
		S.STRONG,
		C
	)
	button(pop, Rect2(36, 393, 498, 57), "puzzle_more", "다른 퍼즐 연습하기", "", "gold")
	button(pop, Rect2(40, 457, 245, 55), "puzzle_reset", "다시 풀기", "restart", "link", "", 18)
	button(pop, Rect2(291, 457, 237, 55), "home", "메인으로", "home", "link", "", 18)
