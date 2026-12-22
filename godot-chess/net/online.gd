extends Node
## UI orchestration is separate from the authority and the connection. Only
## a validated state message can start or advance an online game.
const Hub = preload("res://net/hub.gd")
const Link = preload("res://net/link.gd")
const Beacon = preload("res://net/beacon.gd")
const PanelUI = preload("res://net/panel.gd")
const Rooms = preload("res://scripts/rooms.gd")
const Pace = preload("res://scripts/pace.gd")
var app
var ui := PanelUI.new()
var hub := Hub.new()
var link := Link.new()
var lan := Beacon.new()
var request: Dictionary = {}
var kind := "war"
var hosting := false
var entered := false
var number := 0
var notice := ""
var leaving := ""
var retry_until := 0
var dropped := 0
var server_played := 0
var scored := false


func setup(main):
	app = main
	ui.setup(self)
	add_child(hub)
	add_child(link)
	link.state_received.connect(_state)
	link.clock_received.connect(_clock)
	link.lost.connect(func(seconds): _status("연결이 끊겨 다시 접속 중입니다.   %d초" % seconds))
	link.rejected.connect(func(text): app.hud.toast(text))
	link.failure.connect(failed)
	link.departed.connect(_departed)
	link.leaders.connect(_leaders)
	link.rated.connect(_rating)
	set_process(false)


func url() -> String:
	return app.prefs.server


func menu(category: String):
	kind = category
	ui.tab = 0
	ui.location = app.war.screen.map_id
	ui.menu()


func back():
	match app.hud.dialog:
		"net_menu":
			if kind == "chess":
				app.hud.network(false)
			else:
				app.hud.dismiss()
		"net_loading", "net_wait":
			exit("cancel")
		_:
			ui.menu()


func action(key: String):
	match key:
		"classic":
			menu("chess")
		"settings":
			ui.address = url()
			ui.settings()
		"lan", "server":
			var address = "" if key == "lan" else ui.address.strip_edges()
			if key == "server" and not Link.valid_url(address):
				ui.settings("외부 서버는 wss://, 내부 IP는 ws://로 시작하는 주소를 입력하세요.")
				return
			app.prefs.server = address
			app._store_options()
			ui.menu()
		"ranks":
			start({"op": "leaders"})
		"go":
			var code = ui.typed.strip_edges().replace(" ", "").replace("-", "")
			if ui.tab in [1, 2]:
				code = ui.entry.text.strip_edges().replace(" ", "").replace("-", "")
				if not Rooms.valid_code(code):
					ui.menu("방 코드는 숫자 여섯 자리입니다.")
					return
				ui.typed = code
			var op = ["open", "join", "watch", "quick"][ui.tab]
			var location = ui.location if kind == "war" else app.prefs.duration
			start({"op": op, "kind": kind, "map": location, "code": code})
		"cancel":
			exit("cancel")
		"copy":
			if not link.active.is_empty():
				DisplayServer.clipboard_set(link.active.code)
				app.hud.toast("방 코드를 복사했습니다.")
		_:
			var k := int(key.get_slice("_", 1))
			match key.get_slice("_", 0):
				"tab":
					ui.tab = k
				"map":
					ui.location = k
				"time":
					app.prefs.duration = Pace.IDS[k]
			ui.menu()


func start(intent: Dictionary):
	request = intent
	leaving = ""
	number = 0
	entered = false
	dropped = 0
	server_played = 0
	retry_until = Time.get_ticks_msec() + 4000
	set_process(true)
	ui.loading("서버에 접속하고 있습니다." if url() else "같은 네트워크에서 방을 찾고 있습니다.")
	if url():
		_connect(url())
	elif intent.op == "open":
		_host()
	elif not lan.find(request):
		failed("방 검색을 시작하지 못했습니다. 네트워크를 확인하세요.")


func _host():
	var error := hub.start(Hub.PORT, "0.0.0.0", "", true)
	if error != OK:
		if request.op == "quick" and Time.get_ticks_msec() < retry_until and lan.find(request):
			return
		failed("이미 열린 방이 있는지 확인하세요. TCP 24682를 사용할 수 없습니다.")
		return
	hosting = true
	if not lan.host():
		failed("방 코드를 열지 못했습니다. UDP 24683을 확인하세요.")
		return
	_connect("ws://127.0.0.1:%d" % Hub.PORT, hub.host_key)


func _connect(address: String, access := ""):
	var path = "user://connections.json" if app.persist and url() else ""
	if link.begin(address, app.profile.public_card(), request, path, access) != OK:
		failed("방에 연결할 수 없습니다. 주소와 연결 상태를 확인하세요.")


func _process(_dt: float):
	if hosting:
		lan.answer(link.active)
	elif lan.searching:
		var found := lan.search()
		if found:
			request.code = found.code
			if request.op == "quick":
				request.op = "join"
			_connect("ws://%s:%d" % [found.ip, Hub.PORT])
		elif not lan.searching:
			if request.op == "quick":
				_host()
			else:
				failed("방을 찾지 못했습니다. 같은 Wi-Fi인지, 코드와 모드가 맞는지 확인하세요.")
	if entered and not link.returning and dropped:
		var remain := maxi(0, ceili((dropped - Time.get_ticks_msec()) * .001))
		_status("상대방의 재접속을 기다리고 있습니다.   %d초" % remain)


func _status(text: String):
	if text == notice:
		return
	notice = text
	ui.connection(text)


func _state(data: Dictionary):
	if data.phase == "wait":
		ui.wait_for_player(data)
		return
	var fresh: bool = not entered or number != data.round
	if fresh:
		scored = false
	entered = true
	number = data.round
	kind = data.kind
	app.hud.war_home = kind == "war"
	_status("")
	dropped = Time.get_ticks_msec() + data.seconds * 1000 if data.missing and data.phase == "live" else 0
	if kind == "war":
		if not app.war.online_state(data, fresh):
			failed("명령 기록이 올바르지 않아 대전을 종료했습니다.")
			return
	else:
		if not app.session.online_state(data, link, fresh):
			failed("기보가 올바르지 않아 대국을 종료했습니다.")
			return
	if data.phase == "end" and data.ranked and data.side != 2 and not scored:
		scored = true
		var played: int = data.get("played", server_played + 1)
		_rating(data.white.rating if data.side == 1 else data.black.rating, played)


func _clock(data: Dictionary):
	if not entered or kind != "chess" or number != data.round:
		return
	if app.session.state == app.session.State.LIVE and app.session.game.moves.size() == data.n:
		app.session.receive_clock(data.clock)


func _rating(value: int, played: int):
	server_played = played
	app.profile.rating = value
	app.profile.rated = played
	app.profile.flush()


func _leaders(rows: Array):
	reset()
	ui.ranking(rows)


func exit(target := "home"):
	if leaving:
		return
	leaving = target
	link.leave()


func _departed():
	# Give the LAN guests a chance to read the host's final result before
	# the in-process server is torn down along with the local connection.
	if hosting and entered and not hub.playing.is_empty():
		lan.stop()
		await get_tree().create_timer(.35).timeout
	var destination := leaving
	var playing := entered
	var finished: bool = (
		playing and (app.war.model.game.result != "" if kind == "war" else app.session.game.result != "")
	)
	reset()
	if destination == "quit":
		return
	if destination == "cancel":
		ui.menu()
	elif destination == "review":
		app.war.show_review()
	elif not destination and finished:
		if kind == "war":
			app.war.model.can_again = false
			if app.hud.dialog == "war_result":
				app.war.screen.outcome()
		else:
			app.session.can_again = false
			if app.hud.dialog == "result":
				app.hud.outcome()
	elif playing:
		app._home()
		if not destination:
			app.hud.toast("방이 닫혔습니다.")
	else:
		ui.menu("방이 닫혔습니다. 다시 시도해 주세요.")


func failed(reason: String):
	var playing := entered
	reset()
	if playing:
		app._home()
		app.hud.toast(reason)
	else:
		ui.menu(reason)


func reset():
	set_process(false)
	_status("")
	link.close()
	lan.stop()
	if hosting:
		hub.stop()
	hosting = false
	entered = false
	number = 0
	leaving = ""
	dropped = 0
	request = {}


func _exit_tree():
	lan.stop()
