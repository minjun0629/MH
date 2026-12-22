extends Node
## Only the host commits moves, decides clocks and accepts draw/rematch offers.
## No arbitrary nodes, methods or serialized objects travel over the network.
const Rules = preload("res://rules.gd")
const Challenge = preload("res://scripts/challenge.gd")
var puzzle: Challenge
signal missed
const PORT = 24680
const PROTOCOL = 4
const Profile = preload("res://scripts/profile.gd")
var identity := Profile.card({})
var opponent := Profile.card({})
var players := {}
var wire
var ranked := false
var rating_change := 0
var can_again := true
var watchers := 0
const Pace = preload("res://scripts/pace.gd")
const TIMES = Pace.IDS
const Rooms = preload("res://scripts/rooms.gd")
var lan := Rooms.new(PROTOCOL, TIMES)
signal started
signal moved(a: int, b: int, capture: bool)
signal finished
signal connection_error(reason: String)
signal interrupted
signal offer_changed
signal rewound

enum State { IDLE, WAITING, LIVE, FINISHED, LOST }
var state := State.IDLE
var game := Rules.new()
var bot := 0
var bot_level := 5
var seat := 0
var peer: ENetMultiplayerPeer
var remote_id := 0
var seconds := 0
var control := 0
var join_code := ""
var save_id := ""
var archived := false
var elapsed := {1: 0., -1: 0.}
var before_moves := []
var offer := 0
var rematch := 0
var match_id := 0
var last_tick := 0
var last_sent := 0
var paused := false
var wait_started := 0


func _ready():
	multiplayer.peer_connected.connect(_peer_entered)
	multiplayer.peer_disconnected.connect(_peer_left)
	multiplayer.connection_failed.connect(_failed)
	multiplayer.server_disconnected.connect(_failed)


func _process(_dt: float):
	var now := Time.get_ticks_msec()
	if state == State.WAITING and seat == 1:
		lan.answer(control)
	if state == State.WAITING and seat == -1 and now - wait_started > 12000:
		_failed()
	if state != State.LIVE:
		return
	_tick(now)
	if not wire and seat == 1 and now - last_sent >= 1500 and state == State.LIVE:
		last_sent = now
		_sync_clock.rpc_id(remote_id, match_id, game.moves.size(), elapsed[1], elapsed[-1])


func _tick(now: int):
	if state != State.LIVE:
		return
	if not paused:
		elapsed[game.turn] += maxi(0, now - last_tick) * .001
	last_tick = now
	if not wire and seconds > 0 and seat != -1 and elapsed[game.turn] >= seconds:
		elapsed[game.turn] = float(seconds)
		if not game.has_mating_material(-game.turn):
			_finish(0, "시간 초과 · 기물 부족")
		else:
			_finish(-game.turn, "시간 초과")


func pause_local(value: bool):
	if seat != 0 or state != State.LIVE:
		return
	_tick(Time.get_ticks_msec())
	paused = value


func time_label(color: int) -> String:
	var value := floori(elapsed[color]) if seconds == 0 else ceili(maxf(0., seconds - elapsed[color]))
	return "%02d:%02d" % [value / 60, value % 60]


func close():
	wire = null
	can_again = true
	ranked = false
	rating_change = 0
	watchers = 0
	puzzle = null
	archived = false
	players.clear()
	opponent = Profile.card({})
	save_id = ""
	bot = 0
	lan.stop()
	state = State.IDLE
	seat = 0
	if peer:
		if (
			remote_id != 0
			and remote_id in multiplayer.get_peers()
			and peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		):
			peer.disconnect_peer(remote_id, false)
			peer.host.flush()
		peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		peer = null
	remote_id = 0
	offer = 0
	rematch = 0


func local(duration: int, computer := 0, strength := 5):
	close()
	bot = clampi(computer, -1, 1)
	bot_level = clampi(strength, 1, 10)
	_begin(duration, match_id + 1)


func training(which := -1):
	close()
	puzzle = Challenge.new(which)
	_begin(0, match_id + 1)


func puzzle_reply():
	if not puzzle or puzzle.side == game.turn or paused or state != State.LIVE:
		return
	var args = puzzle.expected()
	if args.size() == 3:
		_commit(args[0], args[1], args[2])


func open_room(side: int, address: String, duration: int, expected_code := "") -> Error:
	if side not in [1, -1] or duration not in TIMES:
		return ERR_INVALID_PARAMETER
	if side == -1 and not address.is_valid_ip_address():
		return ERR_INVALID_PARAMETER
	close()
	join_code = expected_code
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(PORT, 1) if side == 1 else peer.create_client(address, PORT)
	if err != OK:
		peer = null
		return err
	control = duration
	seconds = Pace.base(duration)
	seat = side
	state = State.WAITING
	wait_started = Time.get_ticks_msec()
	multiplayer.multiplayer_peer = peer
	if seat == 1:
		lan.listen()
	return OK


func _peer_entered(id: int):
	if state != State.WAITING:
		return
	if seat == 1:
		remote_id = id
	elif seat == -1 and id == 1:
		remote_id = 1
		_ready_for_game.rpc_id(1, PROTOCOL, join_code, identity)


func _peer_left(id: int):
	if id != remote_id or seat == 0:
		return
	if state == State.WAITING and seat == 1:
		remote_id = 0
	else:
		_failed()


func _failed():
	if state == State.IDLE or state == State.LOST:
		return
	if state == State.WAITING:
		close()
		connection_error.emit("호스트 주소와 네트워크 연결을 확인하세요.")
	else:
		state = State.LOST
		offer = 0
		rematch = 0
		interrupted.emit()


func _guest() -> bool:
	return seat == 1 and remote_id > 1 and multiplayer.get_remote_sender_id() == remote_id


@rpc("any_peer", "call_remote", "reliable")
func _ready_for_game(version: int, requested: String, guest: Dictionary):
	if not _guest() or state != State.WAITING:
		return
	if version != PROTOCOL or (requested != "" and requested != lan.code):
		peer.disconnect_peer(remote_id)
		return
	opponent = Profile.card(guest)
	_start_both()


func _start_both():
	var id := match_id + 1
	if seat == 1:
		_begin.rpc_id(remote_id, control, id, identity)
	_begin(control, id)


@rpc("authority", "call_remote", "reliable")
func _begin(duration: int, id: int, host: Dictionary = {}):
	if duration not in TIMES:
		return
	lan.stop()
	if seat == -1:
		opponent = Profile.card(host)
	if seat:
		players = {seat: identity, -seat: opponent}
	match_id = id
	archived = false
	save_id = Crypto.new().generate_random_bytes(12).hex_encode()
	game = puzzle.game if puzzle else Rules.new()
	control = duration
	seconds = Pace.base(duration)
	elapsed = {1: 0., -1: 0.}
	last_tick = Time.get_ticks_msec()
	last_sent = last_tick
	paused = false
	before_moves.clear()
	offer = 0
	rematch = 0
	state = State.LIVE
	started.emit()


func restore(data: Dictionary):
	close()
	var item: Dictionary = data.details
	match_id += 1
	game = data.game
	archived = data.done
	save_id = item.id
	bot = int(item.bot)
	bot_level = int(item.level)
	control = int(item.control)
	seconds = Pace.base(control)
	elapsed = {1: float(item.elapsed[0]), -1: float(item.elapsed[1])}
	before_moves = data.snapshots
	last_tick = Time.get_ticks_msec()
	paused = false
	state = State.FINISHED if archived else State.LIVE
	started.emit()


func receive_clock(clocks: Array):
	elapsed = {1: float(clocks[0]), -1: float(clocks[1])}
	last_tick = Time.get_ticks_msec()


func online_state(packet: Dictionary, link, fresh: bool) -> bool:
	# On resume validate all missing plies in sequence. Normal play only
	# needs one legal move check, with the prefix checked by Link.
	if fresh:
		close()
		wire = link
		seat = packet.side
		control = packet.map
		seconds = Pace.base(control)
		match_id = packet.round
		join_code = packet.code
		save_id = Crypto.new().generate_random_bytes(12).hex_encode()
		before_moves.clear()
		game = Rules.new()
		state = State.LIVE
		paused = false
	var was_done := state == State.FINISHED
	var count := game.records.size()
	var updates: int = packet.line.size() - count
	if updates < 0:
		return false
	for n in range(count, packet.line.size()):
		if not game.play_uci(packet.line[n]):
			return false
	if game.result and (game.winner != packet.winner or game.result != packet.result):
		return false
	players = {1: packet.white, -1: packet.black}
	watchers = packet.watch
	ranked = packet.ranked
	rating_change = packet.delta
	var refresh: bool = offer != packet.draw or rematch != packet.again or can_again != packet.can_again
	offer = packet.draw
	rematch = packet.again
	can_again = packet.can_again
	receive_clock(packet.clock)
	game.result = packet.result
	game.winner = packet.winner
	if game.result:
		state = State.FINISHED
	if fresh or updates > 1:
		started.emit()
	elif updates == 1:
		var last: Dictionary = game.records.back()
		moved.emit(last.a, last.b, last.capture != 0)
	if state == State.FINISHED and not was_done:
		finished.emit()
	elif refresh:
		offer_changed.emit()
	return true


func can_move() -> bool:
	if wire and (wire.sent or wire.returning or wire.active.get("missing", 0)):
		return false
	if puzzle and puzzle.side != game.turn:
		return false
	return state == State.LIVE and not paused and bot != game.turn and (seat == 0 or seat == game.turn)


func computer_move(code: String) -> bool:
	if seat or state != State.LIVE or paused or bot != game.turn:
		return false
	var args := game.parse_move(code)
	return not args.is_empty() and _commit(args[0], args[1], args[2])


func submit(a: int, b: int, p := 5) -> bool:
	if not can_move():
		return false
	if puzzle and not puzzle.correct(a, b, p):
		missed.emit()
		return false
	if wire:
		if b not in game.legal(a) or p not in [2, 3, 4, 5]:
			return false
		var suffix := Rules.LETTER[p].to_lower() if game.promotes(a, b) else ""
		return wire.play(game.coord(a) + game.coord(b) + suffix)
	if seat == -1:
		if b not in game.legal(a) or p not in [2, 3, 4, 5]:
			return false
		_propose.rpc_id(1, match_id, game.moves.size(), a, b, p)
		return true
	return _commit(a, b, p)


@rpc("any_peer", "call_remote", "reliable")
func _propose(id: int, ply: int, a: int, b: int, p: int):
	if not _guest() or id != match_id or state != State.LIVE:
		return
	if game.turn != -1 or ply != game.moves.size():
		return
	_commit(a, b, p)


func _commit(a: int, b: int, p: int) -> bool:
	_tick(Time.get_ticks_msec())
	if state != State.LIVE or not game.play(a, b, p):
		return false
	if puzzle:
		puzzle.step += 1
	before_moves.append(elapsed.duplicate())
	elapsed[-game.turn] -= Pace.increment(control)
	if seat == 1:
		_accepted.rpc_id(remote_id, match_id, game.moves.size() - 1, a, b, p, elapsed[1], elapsed[-1])
	_after_move(a, b)
	return true


@rpc("authority", "call_remote", "reliable")
func _accepted(id: int, ply: int, a: int, b: int, p: int, white: float, black: float):
	if seat != -1 or id != match_id or state != State.LIVE:
		return
	if game.moves.size() != ply or not game.play(a, b, p):
		_failed()
		return
	elapsed = {1: white, -1: black}
	last_tick = Time.get_ticks_msec()
	_after_move(a, b)


func _after_move(a: int, b: int):
	if offer:
		offer = 0
		offer_changed.emit()
	if game.result != "":
		state = State.FINISHED
	moved.emit(a, b, game.records.back().capture != 0)
	if state == State.FINISHED:
		finished.emit()


@rpc("authority", "call_remote", "unreliable_ordered")
func _sync_clock(id: int, ply: int, white: float, black: float):
	if seat != -1 or state != State.LIVE or id != match_id or ply != game.moves.size():
		return
	elapsed = {1: white, -1: black}
	last_tick = Time.get_ticks_msec()


func undo():
	if puzzle:
		return
	if archived or seat != 0 or state not in [State.LIVE, State.FINISHED] or not game.undo():
		return
	state = State.LIVE
	paused = false
	elapsed = before_moves.pop_back()
	if bot and game.turn == bot and not game.records.is_empty():
		game.undo()
		elapsed = before_moves.pop_back()
	last_tick = Time.get_ticks_msec()
	rewound.emit()


func action(verb: String):
	if archived or puzzle:
		return
	if state not in [State.LIVE, State.FINISHED]:
		return
	if wire:
		if seat != 2 and (verb != "rematch" or can_again):
			wire.event("again" if verb == "rematch" else verb)
		return
	if seat == -1:
		_opponent.rpc_id(1, match_id, game.moves.size(), verb)
	else:
		_decide(verb, -bot if bot else (game.turn if seat == 0 else 1))


@rpc("any_peer", "call_remote", "reliable")
func _opponent(id: int, ply: int, verb: String):
	if not _guest() or id != match_id or ply != game.moves.size():
		return
	_decide(verb, -1)


func _decide(verb: String, side: int):
	if state == State.FINISHED and verb == "rematch":
		if not seat or rematch == -side:
			_start_both()
		else:
			rematch = side
			_update_offer()
		return
	if state != State.LIVE:
		return
	_tick(Time.get_ticks_msec())
	if state != State.LIVE:
		return
	match verb:
		"resign":
			_finish(-side, "기권")
		"draw":
			if seat == 0 or offer == -side:
				_finish(0, "합의")
			elif not offer:
				offer = side
				_update_offer()
		"decline":
			if offer:
				offer = 0
				_update_offer()


func _update_offer():
	if seat == 1:
		_offers.rpc_id(remote_id, match_id, offer, rematch)
	offer_changed.emit()


@rpc("authority", "call_remote", "reliable")
func _offers(id: int, draw: int, again: int):
	if seat != -1 or id != match_id:
		return
	offer = draw
	rematch = again
	offer_changed.emit()


func _finish(winner: int, reason: String):
	if seat == 1:
		_ended.rpc_id(remote_id, match_id, winner, reason, elapsed[1], elapsed[-1])
	_ended(match_id, winner, reason, elapsed[1], elapsed[-1])


@rpc("authority", "call_remote", "reliable")
func _ended(id: int, winner: int, reason: String, white: float, black: float):
	if id != match_id or state != State.LIVE:
		return
	state = State.FINISHED
	offer = 0
	elapsed = {1: white, -1: black}
	game.winner = winner
	game.result = ("무승부" if not winner else ("백 승리" if winner == 1 else "흑 승리")) + " · " + reason
	finished.emit()
