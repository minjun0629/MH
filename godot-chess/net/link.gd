extends Node
## Clients never interpolate remote data into an RPC, filesystem path,
## URL or engine command. Resumption is scoped to the exact server URL.
const Store = preload("res://scripts/storage.gd")
const Profile = preload("res://scripts/profile.gd")
const Rooms = preload("res://scripts/rooms.gd")
const Pace = preload("res://scripts/pace.gd")
const VERSION = 1
const TIMEOUT = 65000
signal state_received(packet: Dictionary)
signal clock_received(packet: Dictionary)
signal rated(value: int, played: int)
signal leaders(rows: Array)
signal lost(seconds: int)
signal rejected(reason: String)
signal failure(reason: String)
signal departed

var ws: WebSocketPeer
var url := ""
var hello: Dictionary = {}
var intent: Dictionary = {}
var credentials: Dictionary = {}
var path := ""
var live := false
var authenticated := false
var wanted := false
var returning := false
var expires := 0
var next_attempt := 0
var began := 0
var leaving := false
var closing := 0
var last_notice := -1
var active: Dictionary = {}
var sent := false


static func valid_url(address: String) -> bool:
	if (
		address.length() > 255
		or address != address.strip_edges()
		or address.strip_escapes() != address
		or " " in address
		or "@" in address
		or "#" in address
		or "?" in address
	):
		return false
	if not (address.begins_with("ws://") or address.begins_with("wss://")):
		return false
	if address.count("://") != 1 or "\\" in address:
		return false
	var root := address.split("://")[1].get_slice("/", 0)
	var host := root.get_slice(":", 0)
	if not host or root.count(":") > 1 or root.ends_with(":"):
		return false
	for c in host:
		if c.to_lower() not in "abcdefghijklmnopqrstuvwxyz0123456789.-":
			return false
	if ":" in root:
		var port := root.get_slice(":", 1)
		if not port.is_valid_int() or int(port) < 1 or int(port) > 65535:
			return false
	return address.begins_with("wss://") or host == "localhost" or Rooms.local_ipv4(host)


func begin(address: String, card: Dictionary, request: Dictionary, filename := "", access := "") -> Error:
	if not valid_url(address):
		return ERR_INVALID_PARAMETER
	close()
	url = address
	path = filename
	if filename:
		credentials = Store.read(path, 65536)
	else:
		credentials = {}
	var token = credentials.get(address, "")
	if not Store.bounded_text(token, 64):
		token = ""
	hello = {"op": "hello", "player": Profile.card(card), "v": VERSION, "access": access, "token": token}
	intent = request.duplicate(true)
	wanted = true
	returning = false
	expires = 0
	next_attempt = 0
	set_process(true)
	var err := _dial()
	if err != OK:
		close()
	return err


func _dial() -> Error:
	ws = WebSocketPeer.new()
	ws.inbound_buffer_size = 131072
	ws.outbound_buffer_size = 16384
	ws.max_queued_packets = 32
	ws.heartbeat_interval = 4.
	began = Time.get_ticks_msec()
	authenticated = false
	sent = false
	live = false
	return ws.connect_to_url(url)


func _process(_dt: float):
	var now := Time.get_ticks_msec()
	if leaving and now > closing:
		close()
		departed.emit()
		return
	if returning:
		var remain := ceili((expires - now) * .001)
		if remain <= 0:
			_fail("재접속 시간이 지났습니다.")
			return
		if last_notice != remain:
			last_notice = remain
			lost.emit(remain)
	if not wanted:
		return
	if not ws:
		if returning and now >= next_attempt:
			if _dial() != OK:
				ws = null
				next_attempt = now + 1500
		return
	ws.poll()
	var state := ws.get_ready_state()
	# A final game state and a clean close can arrive in the same poll.
	# Drain the application messages before acting on the close frame.
	if state == WebSocketPeer.STATE_OPEN and not live:
		live = true
		_send(hello)
	while ws and ws.get_available_packet_count() > 0:
		var packet := ws.get_packet()
		if not ws.was_string_packet() or packet.size() > 100000:
			_fail("서버 응답을 읽을 수 없습니다.")
			return
		var parsed := JSON.new()
		if parsed.parse(packet.get_string_from_utf8()) != OK or typeof(parsed.data) != TYPE_DICTIONARY:
			_fail("서버 응답이 올바르지 않습니다.")
			return
		_receive(parsed.data)
	if ws and (state == WebSocketPeer.STATE_CLOSED or (not authenticated and now - began > 10000)):
		_interrupted()


func _interrupted():
	if leaving:
		close()
		departed.emit()
		return
	if not returning and (active.is_empty() or active.phase != "live"):
		if active.get("phase") == "end":
			close()
			departed.emit()
			return
		_fail("방에 연결하지 못했습니다. 네트워크와 주소를 확인하세요.")
		return
	if not returning:
		expires = Time.get_ticks_msec() + TIMEOUT
		last_notice = -1
	returning = true
	if ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.close()
	ws = null
	authenticated = false
	next_attempt = Time.get_ticks_msec() + 1100


func _fail(reason: String):
	close()
	failure.emit(reason)


func close():
	wanted = false
	if ws:
		if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
			ws.close(1000, "Bye")
			ws.poll()
		ws = null
	active = {}
	sent = false
	live = false
	authenticated = false
	returning = false
	leaving = false
	set_process(false)


func leave():
	if authenticated and ws and ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		leaving = true
		closing = Time.get_ticks_msec() + 650
		_send({"op": "leave"})
	else:
		close()
		departed.emit()


func _exit_tree():
	close()


func _send(body: Dictionary) -> bool:
	if not ws or ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	var ok := ws.send_text(JSON.stringify(body)) == OK
	ws.poll()
	return ok


func play(move) -> bool:
	if sent or active.is_empty() or active.phase != "live" or active.side == 2 or active.missing or returning:
		return false
	sent = _send({"op": "action", "round": active.round, "n": active.line.size(), "move": move})
	return sent


func event(key: String) -> bool:
	if not authenticated or active.is_empty() or returning:
		return false
	return _send({"op": key, "round": active.round, "n": active.line.size()})


func _receive(msg: Dictionary):
	var op = msg.get("op", "")
	if op == "error":
		if returning and msg.get("reason") == "이 기기가 이미 접속 중입니다.":
			_interrupted()
			return
		_fail(msg.reason if Store.bounded_text(msg.get("reason"), 96) else "접속이 거부되었습니다.")
		return
	if op == "welcome" and not authenticated:
		if (
			not Store.bounded_text(msg.get("token"), 64)
			or msg.token.length() != 64
			or not msg.token.is_valid_hex_number(false)
		):
			_fail("인증 응답이 올바르지 않습니다.")
			return
		authenticated = true
		hello.token = msg.token
		if path and credentials.get(url) != msg.token:
			if credentials.size() >= 40:
				credentials.erase(credentials.keys()[0])
			credentials[url] = msg.token
			Store.write(path, credentials)
		if path and Store.integer(msg.get("elo"), 100, 4000) and Store.integer(msg.get("played"), 0, 1000000):
			rated.emit(int(msg.elo), int(msg.played))
		if msg.get("resume") == true:
			return
		if returning:
			if active.get("side") == 2:
				_send({"op": "watch", "code": active.code, "kind": active.kind})
			else:
				_fail("이전 전투가 종료되었습니다.")
		else:
			_send(intent)
		return
	if not authenticated:
		return
	match op:
		"state":
			if not _valid(msg):
				_fail("서버의 대국 상태가 올바르지 않습니다.")
				return
			returning = false
			if (
				active.is_empty()
				or msg.line.size() != active.line.size()
				or msg.round != active.round
				or msg.phase != "live"
			):
				sent = false
			active = msg
			if not leaving:
				state_received.emit(msg)
		"clock":
			if (
				_clock_ok(msg.get("clock"))
				and Store.integer(msg.get("n"), 0, 4096)
				and Store.integer(msg.get("round"), 1, 1000000)
			):
				clock_received.emit(msg)
		"leaders":
			var rows := []
			if typeof(msg.get("list")) == TYPE_ARRAY:
				for item in msg.list.slice(0, 10):
					if (
						typeof(item) == TYPE_DICTIONARY
						and Store.integer(item.get("elo"), 100, 4000)
						and Store.integer(item.get("played"), 0, 1000000)
					):
						rows.append(
							{
								"name": Profile.clean_name(item.get("name")),
								"elo": int(item.elo),
								"played": int(item.played)
							}
						)
			leaders.emit(rows)
		"reject":
			sent = false
			rejected.emit("현재 차례와 선택한 명령을 확인하세요.")
		"ended", "left":
			close()
			departed.emit()


func _clock_ok(values) -> bool:
	return (
		typeof(values) == TYPE_ARRAY
		and values.size() == 2
		and Store.number(values[0], -20000., 100000000.)
		and Store.number(values[1], -20000., 100000000.)
	)


func _valid(msg: Dictionary) -> bool:
	if msg.get("kind") not in ["war", "chess"] or msg.get("phase") not in ["wait", "live", "end"]:
		return false
	if (
		not Store.bounded_text(msg.get("code"), 6)
		or not Rooms.valid_code(msg.code)
		or typeof(msg.get("line")) != TYPE_ARRAY
	):
		return false
	for key in ["ranked", "quick", "can_again"]:
		if typeof(msg.get(key)) != TYPE_BOOL:
			return false
	for entry in [
		["round", 1, 1000000],
		["side", -1, 2],
		["map", 0, 900],
		["watch", 0, 16],
		["winner", -1, 1],
		["draw", -1, 1],
		["again", -1, 1],
		["delta", -32, 32],
		["missing", -1, 1],
		["seconds", 0, 65]
	]:
		if not Store.integer(msg.get(entry[0]), entry[1], entry[2]):
			return false
		msg[entry[0]] = int(msg[entry[0]])
	if msg.has("played"):
		if not Store.integer(msg.played, 0, 1000000):
			return false
		msg.played = int(msg.played)
	if msg.side == 0 or not Store.bounded_text(msg.get("result"), 48) or not _clock_ok(msg.get("clock")):
		return false
	if msg.kind == "war":
		if msg.map > 2 or msg.line.size() > 100:
			return false
		for row in msg.line:
			if (
				typeof(row) != TYPE_ARRAY
				or row.size() != 3
				or not Store.integer(row[0], -1, 80)
				or not Store.integer(row[1], -1, 80)
				or not Store.integer(row[2], 0, 1)
			):
				return false
			for i in 3:
				row[i] = int(row[i])
	else:
		if msg.map not in Pace.IDS or msg.line.size() > 4096:
			return false
		for move in msg.line:
			if not Store.bounded_text(move, 5):
				return false
	if not active.is_empty():
		if (
			msg.code != active.code
			or msg.side != active.side
			or msg.kind != active.kind
			or msg.map != active.map
			or msg.round < active.round
		):
			return false
		if msg.round == active.round and msg.line.slice(0, active.line.size()) != active.line:
			return false
	if (msg.phase == "end") == msg.result.is_empty():
		return false
	if msg.phase == "wait" and not msg.line.is_empty():
		return false
	msg.white = Profile.card(msg.get("white"))
	msg.black = Profile.card(msg.get("black"))
	return true
