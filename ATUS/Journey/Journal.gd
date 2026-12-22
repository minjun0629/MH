extends CanvasLayer
const UI := preload("res://Journey/UI.gd")
const Catalogue := preload("res://RelicCatalog.gd")
const RUN := preload("res://Journey/RunData.gd")
const SWORD := preload("res://ATUS_MapScroll/icons/event_battle.png")
var g
var sheet: Panel
var _page := ""
var _shop_ids: Array[StringName] = []
var _bought := {}
var _receipt := ""


func build(game) -> void:
	g = game
	name = "Journal"
	layer = 22
	hide()


func close() -> void:
	var reopen: bool = visible and g._phase in [g.Phase.ATTACK,g.Phase.RELICS]
	_page = ""
	hide()
	UI.clear_children(self)
	if reopen:
		g._refresh_ui()


func _page_title(page: String, title: String, tagline: String, width := 806) -> void:
	close()
	_page = page
	show()
	var cover := UI.rect(self, Rect2(0,0,1152,648),Color("#050b1cc9"))
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	cover.mouse_force_pass_scroll_events = false
	sheet = UI.panel(cover, Rect2((1152-width)/2,51,width,546),Color("#101a2f"),Color("#9e8160"),true)
	sheet.texture_filter = Control.TEXTURE_FILTER_NEAREST
	for x in [10, width-18]:
		for y in [10, 528]:
			UI.rect(sheet, Rect2(x,y,8,8),UI.GOLD)
	UI.center(sheet,title,Rect2(25,25,width-50,40),27,UI.GOLD)
	UI.center(sheet,tagline,Rect2(20,69,width-40,28),16,UI.MUTED)
	UI.rect(sheet,Rect2(50,111,width-100,1),UI.LINE)


func notice(title: String, body: String) -> void:
	_page_title("notice",title,body)
	UI.button(sheet,"확인",Rect2(303,407,200,46),close,true)


func difficulty(has_save: bool) -> void:
	_page_title("difficulty", "새로운 여정", "새 여정의 첫 지도를 열면 이전 저장을 덮어씁니다." if has_save else "별빛 평원에서 거울숲까지  ·  이번 여정의 난이도를 고르세요.")
	var cards := [
		["산책","체력 40  ·  공격 11","약한 적과 넉넉한 회복으로 유물의 조합을 익힙니다."],
		["모험","체력 30  ·  공격 9","표준 난이도입니다. 적의 예고와 유물의 위치를 살펴보세요."],
		["시련","체력 26  ·  공격 9","적의 체력과 공격력이 높아집니다. 최종 점수 1.5배."],
	]
	for i in cards.size():
		var y := 136 + i*102
		var row := UI.panel(sheet,Rect2(39,y,728,88),Color("#1c2a41"),UI.GOLD if i==1 else UI.LINE)
		UI.button(row,"%d  %s" % [i+1,cards[i][0]],Rect2(16,17,142,54),g._start_adventure.bind(i),i==1,20)
		UI.label(row,cards[i][1],Rect2(184,13,520,28),17,UI.MINT)
		UI.label(row,cards[i][2],Rect2(184,46,534,25),15)
	UI.button(sheet,"돌아가기   Esc",Rect2(288,464,230,44),close)


func handle(key: int) -> void:
	if _page == "difficulty" and key in [KEY_1,KEY_2,KEY_3]:
		g._start_adventure(key-KEY_1)
	elif key == KEY_ESCAPE:
		match _page:
			"help","log": settings()
			"settings","difficulty","notice": close()
			"shop": _leave_shop()
	elif key == KEY_ENTER and _page == "chapter":
		g._begin_mirror()


func settings() -> void:
	var menu: bool = g._phase == g.Phase.MENU
	var info := "두 장의 모험과 유물 조합, 전투 규칙을 살펴보세요."
	if not menu:
		info = "훈련 내용은 저장된 여정에 영향을 주지 않습니다." if g._training else "지도를 열 때마다 자동 저장합니다. 전투 중 나가면 직전 지도에서 다시 시작합니다."
	_page_title("settings", "모험 수첩" if menu else "잠시 쉬기", info)
	var left := 55
	for i in 2:
		var y := 142+i*55
		UI.label(sheet,["배경음악","효과음"][i],Rect2(left,y,153,39),17)
		var value := UI.center(sheet,"",Rect2(293,y,95,39),17,UI.GOLD)
		var key: String = ["music","effects"][i]
		value.text = "%d%%" % roundi(g._run.get(key)*100)
		for d in [-1,1]:
			UI.button(sheet,"-" if d<0 else "+",Rect2(243 if d<0 else 395,y,46,38),_level.bind(key,d,value))
	UI.label(sheet,"전투 속도",Rect2(left,254,147,39),17)
	var speed := UI.button(sheet,"%d배속" % g._run.speed,Rect2(243,254,198,39))
	speed.pressed.connect(func():
		g._change_speed()
		speed.text = "%d배속" % g._run.speed
	)
	UI.label(sheet,"피격 시 화면 효과",Rect2(left,308,180,39),17)
	var fx := UI.button(sheet,"켜짐" if g._run.flash else "꺼짐",Rect2(243,308,198,39))
	fx.pressed.connect(func():
		g._run.flash = not g._run.flash
		g._run.save_profile()
		fx.text = "켜짐" if g._run.flash else "꺼짐"
	)
	UI.rect(sheet,Rect2(475,138,1,218),UI.LINE)
	UI.button(sheet,"전투와 유물",Rect2(506,142,244,52),help_page)
	UI.button(sheet,"전체 화면   F11",Rect2(506,211,244,52),_fullscreen)
	if not menu:
		UI.button(sheet,"전투 기록",Rect2(506,280,244,52),log_page)
	else:
		UI.center(sheet,"완주 %d회  /  최고 %d점" % [g._run.record.wins,g._run.record.best],Rect2(492,279,274,52),16,UI.MINT)
	UI.rect(sheet,Rect2(50,380,706,1),UI.LINE)
	UI.center(sheet,"지도  1~3  경로 선택      전투  Tab  목표 변경      V  운명 조각      I  유물 정리",Rect2(26,392,754,42),15,UI.MUTED)
	if menu:
		UI.button(sheet,"돌아가기   Esc",Rect2(273,457,260,48),close,true)
	else:
		UI.button(sheet,"타이틀로",Rect2(143,457,244,48),g._restart)
		UI.button(sheet,"계속하기   Esc",Rect2(419,457,244,48),close,true)


func _fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _level(key: String, delta: int, label: Label) -> void:
	var level := clampf(snappedf(g._run.get(key)+delta*0.1,0.1),0,1)
	g._run.set(key, level)
	if key == "music":
		g._music.set_music_level(level)
	else:
		g._music.effects = level
		g._music.cue(&"select")
	g._run.save_profile()
	label.text = "%d%%" % roundi(level*100)


func help_page() -> void:
	_page_title("help","전투와 유물","적을 클릭해 목표를 바꾸고, 이번 턴에 쓸 유물과 행동을 정하세요.",914)
	var lines := [
		["Q   기본 공격", "한 적을 베고 다음 턴에 추가 속도 6을 얻습니다."],
		["E   강공격", "최대 두 적에게 위력 130%. 한 턴을 쉬거나 적을 처치하면 다시 쓸 수 있습니다."],
		["R   운명 파동", "전투당 한 번 모든 적을 공격합니다. 원소 공격력 합계의 25%를 더합니다."],
		["F   별빛 방어", "선공과 무관하게 먼저 막고, 흡수한 피해에 2를 더해 한 적에게 반격합니다."],
		["유물 예약", "아래 유물을 좌클릭해 예약하고 우클릭해 취소합니다. 행동을 고르면 먼저 발동합니다."],
		["B   가방", "유물만 먼저 쓸 수도 있습니다. 발동 후에는 그 턴의 유물 예약이 끝납니다."],
		["I   유물 정리", "원래 칸과 옮길 칸을 차례로 누릅니다. 기계공장과 피아노는 배치가 중요합니다."],
		["적의 예고", "생존한 적이 명중시킬 피해입니다. 보호막, 처치, 빗나감에 따라 결과가 달라집니다."],
		["운명의 별", "세 종류를 모으면 최대 체력 +5, 다섯 종류를 모으면 운명 파동 위력 +6."],
	]
	for i in lines.size():
		UI.label(sheet,lines[i][0],Rect2(38,130+36*i,146,28),16,UI.MINT)
		UI.label(sheet,lines[i][1],Rect2(185,130+36*i,713,28),15)
	UI.button(sheet,"돌아가기   Esc",Rect2(347,470,220,44),settings)


func log_page() -> void:
	_page_title("log", "전투 기록", "마지막 전투의 최근 기록  ·  마지막 행동이 위에 표시됩니다.")
	if g._history.is_empty():
		UI.center(sheet, "아직 기록된 행동이 없습니다.",Rect2(50,145,706,210),17)
	else:
		for i in mini(11,g._history.size()):
			UI.label(sheet,g._history[-1-i],Rect2(49,126+i*29,710,27),15,UI.PAPER if i%2==0 else UI.MUTED)
	UI.button(sheet,"돌아가기   Esc",Rect2(293,468,220,44),settings)


func chapter_break() -> void:
	_page_title("chapter","판다 대장의 마지막 경례","제1장  ·  별빛 평원 완료")
	UI.icon(sheet,preload("res://ATUS_MapScroll/icons/event_boss.png"),Rect2(346,129,114,114))
	UI.center(sheet,"대장이 대나무 창을 거두자 숲의 물결이 멎었다.\n수면에 비친 고양이가 나보다 한 발 먼저 검을 뽑았다.",Rect2(53,244,700,78),19)
	UI.center(sheet,"체력 모두 회복   ·   충전 가능한 유물 +1   ·   다시 뽑기 +1회",Rect2(40,356,726,42),16,UI.MINT)
	UI.button(sheet,"거울숲으로    Enter",Rect2(252,437,302,54),g._begin_mirror,true,19)


func results(won: bool, score: int) -> void:
	var title := "마지막 별이 돌아왔다" if won else "별빛이 사그라졌다"
	var tip := "분신이 건넨 검 끝에서 작은 빛이 흘러나와, 마침내 평원의 별자리를 채웠다." if won else "위험한 턴에는 F로 먼저 막거나, 선목 찻잎으로 공격 순서를 바꿔 보세요."
	_page_title("results", title, tip)
	UI.center(sheet,"여정 점수   %d" % score,Rect2(44,124,718,70),32,UI.GOLD)
	var stats := [
		["난이도",RUN.MODES[g._run.difficulty]],["도달 위치","%d장 %d층" % [g._chapter,g._map.current_room.floor_number]],
		["승리한 전투","%d회" % g._run.wins],["처치","%d마리" % g._run.kills],
		["최고 타격","%d" % g._run.best_strike],["방어로 흡수","%d" % g._run.blocked],
		["유물","%d종" % g._owned_relics.size()],["운명 조각","%d종" % g._fragments.size()],
	]
	for i in stats.size():
		var x := 72 + (i%2)*355
		var y := 209 + (i/2)*46
		UI.label(sheet,stats[i][0],Rect2(x,y,164,34),16,UI.MUTED)
		UI.label(sheet,stats[i][1],Rect2(x+169,y,140,34),17,UI.MINT)
	UI.center(sheet,"최고 기록  %d점    ·    완주  %d회" % [g._run.record.best,g._run.record.wins],Rect2(45,395,716,34),16)
	UI.button(sheet,"타이틀로",Rect2(273,451,260,53),g._restart,true,20)


func altar() -> void:
	_page_title("altar","운명 기억대","낡은 별자리에서 하나의 기억만 꺼낼 수 있습니다.")
	for i in 2:
		var x := 60+351*i
		var card := UI.panel(sheet,Rect2(x,158,334,302),Color("#1b2b43"))
		UI.icon(card,preload("res://destiny_star/frame.png") if i==0 else preload("res://ATUS_MapScroll/icons/event_world_tree.png"),Rect2(118,24,98,98))
		UI.center(card,"새로운 조각 세 개 중 하나를 골라\n운명의 별을 채웁니다." if i==0 else "체력을 12 회복하고 충전 가능한\n모든 유물을 한 번씩 충전합니다.",Rect2(17,140,300,65),16)
		UI.button(card,"별 읽기" if i==0 else "숨 고르기",Rect2(56,226,222,47),_altar_choice.bind(i),i==0)


func _altar_choice(index: int) -> void:
	close()
	if index == 0:
		g._offer_fragments("기억 속의 운명 조각",g._show_map)
	else:
		g._last_loot = "기억대  ·  체력 +%d   유물 충전 +1" % g._rest(12)
		g._recharge_all(1)
		g._show_map()


func market() -> void:
	_shop_ids.clear()
	_bought.clear()
	_receipt = "이곳에서만 살 수 있는 물건입니다. 같은 상품은 한 번만 구매할 수 있습니다."
	var pool: Array[StringName] = []
	for id in Catalogue.ITEMS:
		if not Catalogue.is_reverse(id) and id not in g._owned_relics and g._can_offer_relic(id):
			if g._chapter == 2 and g._map.current_room.floor_number >= 5 and "각인" in Catalogue.ITEMS[id].tags:
				continue
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = g._run.map_seed + g._map.current_room.id*101
	while _shop_ids.size()<2 and not pool.is_empty():
		_shop_ids.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	_render_shop()


func _render_shop() -> void:
	_page_title("shop","별빛 상점     ·     별가루 %d" % g._run.coins,"현재 체력  %d / %d      ·      전투에서 모은 별가루로 정비하세요." % [g._player.hp,g._player.max_hp],910)
	for i in 2+_shop_ids.size():
		var item := {}
		var cost: int = [5,8,12,12][i]
		var icon: Texture2D = Catalogue.ITEMS[&"leaf"].icon if i == 0 else SWORD
		var title := "따뜻한 차" if i==0 else "검 손질"
		var effect := "체력을 14 회복합니다." if i==0 else "이번 여정에서 물리 공격력이 2 오릅니다."
		if i>=2:
			item = Catalogue.ITEMS[_shop_ids[i-2]]
			icon = item.icon
			title = item.name
			effect = item.detail
		var row := UI.panel(sheet,Rect2(36,126+81*i,838,75),Color("#1b2b43"))
		UI.icon(row,icon,Rect2(13,11,52,52))
		UI.label(row,title,Rect2(82,5,576,21),16,UI.GOLD)
		var detail := UI.label(row,effect,Rect2(82,26,591,43),14,UI.PAPER)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var buy := UI.button(row,"구매 완료" if _bought.has(i) else "별가루 %d" % cost,Rect2(684,16,138,43),_buy.bind(i,cost))
		buy.disabled = _bought.has(i) or g._run.coins<cost or (i==0 and g._player.hp==g._player.max_hp)
	UI.label(sheet,_receipt,Rect2(39,466,635,47),15,UI.MINT)
	UI.button(sheet,"나가기   Esc",Rect2(703,468,170,46),_leave_shop,true)


func _buy(i: int, cost: int) -> void:
	if _bought.has(i) or g._run.coins<cost:
		return
	match i:
		0:
			var amount: int = g._rest(14)
			if amount == 0:
				return
			_receipt = "체력을 %d 회복했습니다." % amount
		1:
			g._player.physical_attack += 2
			_receipt = "검날이 날카로워졌습니다. 물리 공격력 +2"
		_:
			var id := _shop_ids[i-2]
			if not g._grant_relic(id):
				_receipt = "가방에 빈자리가 없습니다."
				_render_shop()
				return
			_receipt = "%s 획득!" % Catalogue.ITEMS[id].name
	_bought[i] = true
	g._run.spent += cost
	g._run.coins -= cost
	g._music.cue(&"loot")
	_render_shop()


func _leave_shop() -> void:
	g._last_loot = "별빛 상점  ·  구매 %d건" % _bought.size()
	close()
	g._show_map()
