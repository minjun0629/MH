extends Node
## Optional standalone WebSocket relay or a single-room LAN server embedded
## in the host game. The only network format is size-limited UTF-8 JSON.
const Room = preload("res://net/room.gd")
const Store = preload("res://scripts/storage.gd")
const Profile = preload("res://scripts/profile.gd")
const Rooms = preload("res://scripts/rooms.gd")
const Pace = preload("res://scripts/pace.gd")
const VERSION = 1
const PORT = 24682
const CAPACITY = 192
const MAX_ROOMS = 64
var server := TCPServer.new()
var rooms: Dictionary = {}
var peers: Dictionary = {}
var connected: Dictionary = {}
var playing: Dictionary = {}
var ranks: Dictionary = {}
var path := ""
var host_key := ""
var counter := 0
var rng := Crypto.new()
var closing := false


func start(port := PORT, bind_ip := "*", database := "", embedded := false) -> Error:
	if server.is_listening():
		return ERR_ALREADY_IN_USE
	var err := server.listen(port, bind_ip)
	if err != OK:
		return err
	ranks.clear()
	path = database
	host_key = rng.generate_random_bytes(24).hex_encode() if embedded else ""
	if path:
		var saved = Store.read(path, 8388608)
		for id in saved:
			var item = saved[id]
			if not Store.bounded_text(id, 64) or id.length() != 64 or typeof(item) != TYPE_DICTIONARY:
				continue
			if Store.integer(item.get("elo"), 100, 4000) and Store.integer(item.get("played"), 0, 1000000):
				ranks[id] = {
					"name": Profile.clean_name(item.get("name")),
					"elo": int(item.elo),
					"played": int(item.played)
				}
	closing = false
	set_process(true)
	return OK


func stop():
	closing = true
	for peer in peers.values():
		peer.ws.close(1001, "Server stopped")
		peer.ws.poll()
	server.stop()
	peers.clear()
	connected.clear()
	playing.clear()
	rooms.clear()
	set_process(false)


func _exit_tree():
	stop()


func _process(_delta: float):
	if not server.is_listening():
		return
	var now := Time.get_ticks_msec()
	for k in 8:
		if not server.is_connection_available():
			break
		var socket := server.take_connection()
		if not socket:
			break
		if peers.size() >= CAPACITY or (host_key and not Rooms.local_ipv4(socket.get_connected_host())):
			socket.disconnect_from_host()
			continue
		socket.set_no_delay(true)
		var ws := WebSocketPeer.new()
		ws.inbound_buffer_size = 16384
		ws.outbound_buffer_size = 131072
		ws.max_queued_packets = 32
		ws.heartbeat_interval = 5.
		if ws.accept_stream(socket) != OK:
			continue
		counter += 1
		peers[counter] = {
			"ws": ws, "id": "", "card": {}, "made": now, "window": now, "quota": 24, "admin": false
		}
	for index in peers.keys():
		var peer: Dictionary = peers[index]
		var ws: WebSocketPeer = peer.ws
		ws.poll()
		if now - peer.made > 12000 and not peer.id:
			_drop(index)
			continue
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_drop(index)
			continue
		if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
			continue
		if now - peer.window >= 1000:
			peer.window = now
			peer.quota = 24
		for k in mini(12, ws.get_available_packet_count()):
			peer.quota -= 1
			var packet = ws.get_packet()
			if not ws.was_string_packet() or packet.size() > 2048 or peer.quota < 0:
				ws.close(1008, "Packet limit")
				break
			var json := JSON.new()
			if json.parse(packet.get_string_from_utf8()) != OK or typeof(json.data) != TYPE_DICTIONARY:
				ws.close(1003, "JSON required")
				break
			_receive(peer, json.data)
			if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
				break
	for code in rooms.keys():
		var room: Room = rooms[code]
		if room.tick(now):
			_publish(room)
		if (
			room.phase == "closed"
			or room.phase == "end" and (now - room.changed > 600000 or room.recipients().is_empty())
		):
			_retire(room)
		elif room.phase == "wait" and now - room.changed > 900000:
			_retire(room)
		elif room.phase == "live" and now - room.changed > 3600000:
			room.ranked = false
			room.finish(0, "장시간 미진행")
			_publish(room)
		elif room.phase == "live" and now - room.last_sent >= 1250:
			room.last_sent = now
			if room.kind == "chess":
				for user in room.recipients():
					_to(
						user,
						{
							"op": "clock",
							"n": room.line.size(),
							"round": room.generation,
							"clock": [room.elapsed[1], room.elapsed[-1]]
						}
					)


func _send(peer: Dictionary, body: Dictionary):
	if peer.ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		if peer.ws.send_text(JSON.stringify(body)) != OK:
			peer.ws.close(1011, "Slow client")
		peer.ws.poll()


func _to(id: String, body: Dictionary):
	if id in connected:
		_send(connected[id], body)


func _error(peer: Dictionary, message: String):
	_send(peer, {"op": "error", "reason": message})


func _retire(room: Room):
	for id in room.recipients():
		if playing.get(id) == room:
			playing.erase(id)
		_to(id, {"op": "ended"})
	rooms.erase(room.code)


func _drop(index: int):
	var peer: Dictionary = peers[index]
	peers.erase(index)
	var id: String = peer.id
	if not id:
		return
	connected.erase(id)
	if id in playing:
		var room: Room = playing[id]
		var abandon: bool = room.seat(id) == 2 or room.phase != "live"
		room.detach(id, abandon)
		if abandon:
			playing.erase(id)
		_publish(room)


func _hello(peer: Dictionary, msg: Dictionary):
	if msg.get("v") != VERSION:
		_error(peer, "게임 버전이 다릅니다. 같은 버전으로 접속하세요.")
		return
	var credential = msg.get("token", "")
	if (
		not Store.bounded_text(credential, 64)
		or credential.length() != 64
		or not credential.is_valid_hex_number(false)
	):
		credential = rng.generate_random_bytes(32).hex_encode()
	var id: String = credential.sha256_text()
	if id in connected:
		_error(peer, "이 기기가 이미 접속 중입니다.")
		return
	peer.id = id
	peer.admin = host_key != "" and msg.get("access") == host_key
	peer.card = Profile.card(msg.get("player"))
	peer.card.rating = ranks.get(id, {}).get("elo", 1200)
	connected[id] = peer
	var resuming: bool = id in playing
	_send(
		peer,
		{
			"op": "welcome",
			"token": credential,
			"resume": resuming,
			"elo": peer.card.rating,
			"played": ranks.get(id, {}).get("played", 0)
		}
	)
	if resuming:
		var room: Room = playing[id]
		room.disconnected.erase(room.seat(id))
		_publish(room)


func _receive(peer: Dictionary, msg: Dictionary):
	var op = msg.get("op")
	if not Store.bounded_text(op, 16):
		return
	if not peer.id:
		if op == "hello":
			_hello(peer, msg)
		return
	var id: String = peer.id
	if op == "leaders":
		_leaders(peer)
		return
	if id in playing:
		var room: Room = playing[id]
		if op == "leave":
			room.detach(id, true)
			playing.erase(id)
			_publish(room)
			_send(peer, {"op": "left"})
			return
		if op == "sync":
			_send(peer, room.packet(id))
			return
		if room.tick(Time.get_ticks_msec()) or room.advance(id, msg):
			_publish(room)
		else:
			_send(peer, {"op": "reject", "reason": "현재 차례와 선택한 명령을 확인하세요."})
			_send(peer, room.packet(id))
		return
	if op in ["open", "quick"]:
		_create(peer, msg, op == "quick")
		return
	if op in ["join", "watch"]:
		var code = msg.get("code")
		if not Store.bounded_text(code, 6) or not Rooms.valid_code(code) or not rooms.has(code):
			_error(peer, "해당 방을 찾지 못했습니다. 여섯 자리를 확인하세요.")
			return
		var room: Room = rooms[code]
		if msg.get("kind") != room.kind:
			_error(peer, "다른 게임 모드의 방입니다.")
			return
		if room.ranked and op != "watch":
			_error(peer, "자동 매칭 중인 방입니다.")
			return
		if not room.add(id, peer.card, op == "watch"):
			_error(peer, "관전은 전투가 시작된 후 가능합니다." if op == "watch" else "이미 시작했거나 가득 찬 방입니다.")
			return
		playing[id] = room
		_publish(room)


func _create(peer: Dictionary, msg: Dictionary, quick: bool):
	var kind = msg.get("kind")
	if kind not in ["war", "chess"] or not Store.integer(msg.get("map"), 0, 900):
		_error(peer, "게임 설정이 올바르지 않습니다.")
		return
	var location := int(msg.map)
	if (kind == "chess" and location not in Pace.IDS) or (kind == "war" and location > 2):
		_error(peer, "지원하지 않는 전장 또는 시간입니다.")
		return
	if host_key and (not peer.admin or not rooms.is_empty()):
		_error(peer, "이 방에는 코드로 참가하세요.")
		return
	var id: String = peer.id
	if quick and not host_key:
		var best: Room
		var least := INF
		for room in rooms.values():
			if not room.quick or room.phase != "wait" or room.kind != kind or room.stage != location:
				continue
			var difference := absf(room.players[1].rating - peer.card.rating)
			if difference < least:
				best = room
				least = difference
		if best and best.add(id, peer.card):
			playing[id] = best
			_publish(best)
			return
	if rooms.size() >= MAX_ROOMS:
		_error(peer, "서버의 빈 방이 없습니다. 잠시 뒤에 시도하세요.")
		return
	var code := ""
	while not code or rooms.has(code):
		code = "%06d" % (rng.generate_random_bytes(4).decode_u32(0) % 1000000)
	var fresh := Room.new(code, kind, location, quick)
	fresh.ranked = quick and not host_key
	rooms[code] = fresh
	fresh.add(id, peer.card)
	playing[id] = fresh
	_publish(fresh)


func _publish(room: Room):
	for id in room.expired_ids:
		playing.erase(id)
	room.expired_ids.clear()
	if room.phase == "end" and room.ranked and not room.scores_applied:
		_rate(room)
	for id in room.recipients():
		var state := room.packet(id)
		if room.phase == "end" and room.ranked and state.side != 2 and id in ranks:
			# Reconnecting players can already have this result in their welcome.
			state.played = ranks[id].played
		_to(id, state)


func _rate(room: Room):
	room.scores_applied = true
	var a: int = room.players[1].rating
	var b: int = room.players[-1].rating
	var expected := 1. / (1. + pow(10., (b - a) / 400.))
	var points := roundi(32. * ((room.game.winner + 1) * .5 - expected))
	for side in [1, -1]:
		var id: String = room.entrants[side]
		if not id:
			continue
		var item: Dictionary = room.players[side]
		var initial: int = item.rating
		item.rating = clampi(initial + points * side, 100, 4000)
		room.rating_delta[side] = item.rating - initial
		ranks[id] = {"name": item.name, "elo": item.rating, "played": ranks.get(id, {}).get("played", 0) + 1}
		if connected.has(id):
			connected[id].card.rating = item.rating
	if not Store.write(path, ranks):
		push_warning("Rating store unavailable")


func _leaders(peer: Dictionary):
	var rows := ranks.values()
	rows.sort_custom(func(a, b): return a.elo > b.elo)
	_send(peer, {"op": "leaders", "list": rows.slice(0, 10)})
