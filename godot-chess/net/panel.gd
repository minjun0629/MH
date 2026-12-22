extends RefCounted
## One flow for private matches, quick play and spectators. The player never
## needs a host IP when both devices can receive the same LAN broadcasts.
const S = preload("res://ui/style.gd")
const Board = preload("res://battle/board.gd")
const Battle = preload("res://battle/panel.gd")
const Pace = preload("res://scripts/pace.gd")
const C = HORIZONTAL_ALIGNMENT_CENTER
const R = HORIZONTAL_ALIGNMENT_RIGHT
const TABS = ["방 만들기", "코드 참가", "관전", "빠른 대전"]
var h
var online
var entry: LineEdit
var tab := 0
var location := 0
var typed := ""
var address := ""
var message := ""
var table := []
var progress := ""
var notice: Control


func setup(owner):
	online = owner
	h = owner.app.hud


func menu(reason := ""):
	message = reason
	var war: bool = online.kind == "war"
	var remote: bool = not online.url().is_empty()
	h._modal("net_menu", "친구와 대전" if war else "친구와 대국", "players", 678, 565)
	h._choose(112, TABS, "net_tab_", tab, 36, 612)
	if tab in [0, 3]:
		S.caption(h.pop, Rect2(37, 182, 400, 32), "전장 선택" if war else "제한 시간", 18, S.GOLD, S.STRONG)
		if war:
			for k in 3:
				var row = h.button(
					h.pop,
					Rect2(36 + 205 * k, 228, 195, 77),
					"net_map_" + str(k),
					Board.STAGES[k],
					Battle.SYMBOL[k],
					"choice",
					"",
					21,
					34
				)
				row.make_active(k == location)
		else:
			h._choose(236, Pace.LABELS, "net_time_", Pace.IDS.find(h.prefs.duration), 36, 612)
		var line = "친구에게 방 코드 여섯 자리를 알려 주세요."
		if tab == 3:
			line = "같은 조건으로 대기 중인 상대를 찾습니다."
			if remote:
				line = "비슷한 실력의 상대와 대전하고 Elo 점수를 얻으세요."
		S.caption(h.pop, Rect2(37, 316, 604, 40), line, 17, S.GREY)
	else:
		S.caption(h.pop, Rect2(37, 181, 604, 34), "방 코드   ·   숫자 6자리", 18, S.GOLD, S.STRONG)
		entry = h.field(h.pop, Rect2(36, 226, 606, 75), typed, "000 000", 12)
		entry.add_theme_font_size_override("font_size", 31)
		entry.add_theme_font_override("font", S.face(S.STRONG, 6))
		entry.alignment = C
		entry.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		entry.text_changed.connect(func(value): typed = value)
		entry.text_submitted.connect(func(_t): online.action("go"))
		entry.grab_focus()
		S.caption(
			h.pop,
			Rect2(37, 316, 602, 40),
			"대전이 시작된 방에 관전자로 입장합니다." if tab == 2 else "친구에게 받은 코드를 입력하세요.",
			17,
			S.GREY
		)
	S.block(h.pop, Rect2(36, 370, 606, 1), S.LINE)
	h.button(
		h.pop,
		Rect2(34, 379, 239, 50),
		"net_settings",
		"개인 서버" if remote else "같은 Wi-Fi · LAN",
		"globe",
		"choice",
		"연결 설정",
		17,
		20
	)
	if remote:
		h.button(h.pop, Rect2(460, 379, 182, 50), "net_ranks", "서버 순위", "award", "link", "", 17, 21)
	else:
		S.caption(h.pop, Rect2(277, 382, 365, 41), "같은 공유기에 연결해 주세요.", 16, S.GREY, S.BODY, R)
	if reason:
		S.caption(h.pop, Rect2(15, 431, 648, 34), reason, 16, S.ROSE, S.BODY, C)
	h.button(
		h.pop,
		Rect2(36, 469, 606, 60),
		"net_go",
		["방 열기", "방 참가", "관전 시작", "상대 찾기"][tab],
		["add", "play", "eye", "shuffle"][tab],
		"gold",
		"",
		21,
		24
	)


func settings(reason := ""):
	message = reason
	h._modal("net_settings", "연결 설정", "globe", 698, 506)
	S.caption(h.pop, Rect2(38, 108, 620, 44), "같은 Wi-Fi에서 플레이", 21, S.TEXT, S.STRONG)
	S.caption(h.pop, Rect2(38, 147, 620, 38), "두 기기가 같은 공유기에 연결돼 있으면 방 코드만 있으면 됩니다.", 17, S.GREY)
	S.block(h.pop, Rect2(38, 207, 622, 1), S.LINE)
	S.caption(h.pop, Rect2(38, 225, 622, 40), "개인 서버에서 플레이", 21, S.TEXT, S.STRONG)
	S.caption(h.pop, Rect2(38, 263, 622, 36), "다른 네트워크에서는 양쪽에 같은 Aurum 서버 주소를 입력하세요.", 17, S.GREY)
	entry = h.field(h.pop, Rect2(38, 310, 622, 57), address, "wss://…  또는  ws://192.168.0.10:24682", 255)
	entry.text_changed.connect(func(value): address = value)
	entry.text_submitted.connect(func(_t): online.action("server"))
	if reason:
		S.caption(h.pop, Rect2(20, 370, 658, 31), reason, 16, S.ROSE, S.BODY, C)
	h.button(h.pop, Rect2(38, 407, 302, 60), "net_lan", "같은 Wi-Fi 사용", "players")
	h.button(h.pop, Rect2(356, 407, 304, 60), "net_server", "서버 주소 저장", "globe", "gold")


func loading(text: String):
	progress = text
	h._modal("net_loading", "연결 중", "globe", 570, 315, true)
	S.caption(h.pop, Rect2(26, 114, 518, 57), text, 20, S.TEXT, S.STRONG, C)
	h.button(h.pop, Rect2(36, 216, 498, 59), "net_cancel", "취소")


func wait_for_player(packet: Dictionary):
	var quick: bool = packet.quick
	h._modal("net_wait", "상대 찾는 중" if quick else "친구 기다리는 중", "shuffle" if quick else "players", 620, 494, true)
	var field: String = (
		Board.STAGES[packet.map] if packet.kind == "war" else "체스   ·   " + Pace.describe(packet.map)
	)
	var place = "같은 Wi-Fi" if not online.url() else ("랭크 대전" if packet.ranked else "개인 서버")
	S.caption(h.pop, Rect2(25, 110, 570, 42), field + "     ·     " + place, 18, S.GOLD, S.STRONG, C)
	var plate = S.block(h.pop, Rect2(36, 163, 548, 136), Color("06111a"), 14, S.LINE)
	S.caption(plate, Rect2(0, 10, 548, 34), "대기 중" if quick else "방 코드", 16, S.GREY, S.BODY, C)
	if quick:
		S.caption(plate, Rect2(0, 46, 548, 66), "상대를 만나면 시작합니다.", 22, S.TEXT, S.STRONG, C)
	else:
		S.caption(
			plate,
			Rect2(32, 33, 438, 86),
			packet.code.left(3) + " " + packet.code.right(3),
			55,
			S.TEXT,
			S.STRONG,
			C,
			6
		)
		h.button(plate, Rect2(456, 43, 64, 59), "net_copy", "", "copy", "choice", "코드 복사", 17, 25)
	var hint = "같은 조건을 선택한 상대를 기다립니다." if quick else "친구가 ‘코드 참가’에 이 숫자를 입력하면 시작합니다."
	S.caption(h.pop, Rect2(26, 311, 568, 48), hint, 17, S.GREY, S.BODY, C)
	h.button(h.pop, Rect2(36, 395, 548, 59), "net_cancel", "검색 취소" if quick else "방 닫기")


func ranking(rows: Array):
	table = rows
	h._modal("net_ranking", "서버 순위", "award", 606, 709)
	S.caption(h.pop, Rect2(39, 106, 350, 37), "플레이어", 17, S.GOLD, S.STRONG)
	S.caption(h.pop, Rect2(298, 106, 147, 37), "대전 수", 17, S.GOLD, S.STRONG, R)
	S.caption(h.pop, Rect2(455, 106, 109, 37), "Elo", 17, S.GOLD, S.STRONG, R)
	if not rows:
		S.caption(h.pop, Rect2(0, 270, 606, 50), "아직 랭크 대전 기록이 없습니다.", 19, S.GREY, S.BODY, C)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var y := 150 + 44 * i
		if not i % 2:
			S.block(h.pop, Rect2(33, y, 540, 43), Color("122332"), 7)
		S.caption(h.pop, Rect2(43, y, 46, 42), str(i + 1), 17, S.GOLD if i < 3 else S.GREY, S.STRONG, C)
		S.caption(h.pop, Rect2(104, y, 248, 42), row.name, 18, S.TEXT)
		S.caption(h.pop, Rect2(326, y, 119, 42), str(row.played), 17, S.GREY, S.BODY, R)
		S.caption(h.pop, Rect2(453, y, 109, 42), str(row.elo), 19, S.TEXT, S.STRONG, R)
	h.button(h.pop, Rect2(36, 615, 534, 55), "back", "돌아가기")


func connection(text: String):
	if is_instance_valid(notice):
		notice.queue_free()
	notice = null
	if text.is_empty():
		return
	notice = S.block(h.front, Rect2(h.w * .5 - 237, 112, 474, 50), Color("20151af5"), 12, Color("dc87797a"))
	S.caption(notice, Rect2(0, 0, 474, 50), text, 18, S.ROSE, S.STRONG, C)


func redraw(dia: String):
	match dia:
		"net_menu":
			menu(message)
		"net_settings":
			settings(message)
		"net_wait":
			wait_for_player(online.link.active)
		"net_ranking":
			ranking(table)
		"net_loading":
			loading(progress)
