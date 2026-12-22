extends RefCounted
## The server owns the board, move sequence, score, result and both clocks.
## Rejoining clients reconstruct their exact position from validated commands.
const Board = preload("res://battle/board.gd")
const Rules = preload("res://rules.gd")
const Pace = preload("res://scripts/pace.gd")
const Store = preload("res://scripts/storage.gd")
const GRACE_MS = 60000
const MAX_VIEWERS = 16
var code := ""
var kind := "war"
var stage := 0
var phase := "wait"
var generation := 1
var ranked := false
var quick := false
var entrants := {}
var users := {1: "", -1: ""}
var spectators := []
var disconnected := {}
var expired_ids := []
var players := {}
var game
var line: Array = []
var rating_delta := {1: 0, -1: 0}
var scores_applied := false
var elapsed := {1: 0., -1: 0.}
var last_tick := 0
var last_sent := 0
var changed := 0
var rematch := 0
var offer := 0


func _init(id: String, category: String, location: int, matchmaking: bool):
	code = id
	kind = category
	stage = location
	quick = matchmaking
	changed = Time.get_ticks_msec()


func seat(id: String) -> int:
	if id.is_empty():
		return 0
	if id == users[1]:
		return 1
	if id == users[-1]:
		return -1
	return 2 if id in spectators else 0


func recipients() -> Array:
	var result := spectators.duplicate()
	for id in users.values():
		if id:
			result.append(id)
	return result


func add(id: String, card: Dictionary, watch := false) -> bool:
	if seat(id) or not id:
		return false
	if watch:
		if phase == "wait" or spectators.size() >= MAX_VIEWERS:
			return false
		spectators.append(id)
		return true
	if phase != "wait":
		return false
	var side := 1 if not users[1] else -1
	users[side] = id
	players[side] = card.duplicate()
	if side == -1:
		begin()
	return true


func begin():
	phase = "live"
	entrants = users.duplicate()
	game = Board.new(stage) if kind == "war" else Rules.new()
	line = []
	rematch = 0
	offer = 0
	elapsed = {1: 0., -1: 0.}
	rating_delta = {1: 0, -1: 0}
	scores_applied = false
	last_tick = Time.get_ticks_msec()
	last_sent = last_tick
	changed = last_tick


func finish(winner: int, reason: String):
	if phase != "live":
		return
	phase = "end"
	offer = 0
	game.winner = winner
	changed = Time.get_ticks_msec()
	if reason:
		game.result = reason
		if kind == "chess":
			game.result = ("백 승리" if winner == 1 else ("흑 승리" if winner == -1 else "무승부")) + " · " + reason


func tick(now: int) -> bool:
	if phase == "live" and kind == "chess":
		var current: int = game.turn
		elapsed[current] += maxi(0, now - last_tick) * .001
		last_tick = now
		var duration := Pace.base(stage)
		if duration > 0 and elapsed[current] >= duration:
			elapsed[current] = float(duration)
			if game.has_mating_material(-current):
				finish(-current, "시간 초과")
			else:
				finish(0, "시간 초과 · 기물 부족")
			return true
	for who in disconnected.keys():
		if now >= disconnected[who]:
			if phase == "live":
				if disconnected.size() == 2:
					ranked = false
					finish(0, "연결 종료")
				else:
					finish(-who, "재접속 시간 초과")
			expired_ids.append(users[who])
			users[who] = ""
			disconnected.erase(who)
			if phase == "wait":
				phase = "closed"
			return true
	return false


func advance(id: String, msg: Dictionary) -> bool:
	var side := seat(id)
	if side not in [-1, 1] or not Store.integer(msg.get("round"), generation, generation):
		return false
	var op = msg.get("op")
	if phase == "end" and op == "again" and disconnected.is_empty():
		if not users[1] or not users[-1]:
			return false
		if rematch == -side:
			generation += 1
			# Keep the same sides for a private rematch. Ranked rematches
			# become friendly games so the same pair cannot farm points.
			ranked = false
			begin()
		else:
			rematch = side
		return true
	if phase != "live" or not Store.integer(msg.get("n"), line.size(), line.size()):
		return false
	if op == "resign":
		finish(-side, "항복" if kind == "war" else "기권")
		return true
	if not disconnected.is_empty():
		return false
	if kind == "chess":
		if op == "draw":
			if offer == -side:
				finish(0, "합의")
			else:
				offer = side
			return true
		if op == "decline" and offer:
			offer = 0
			return true
	if op != "action" or game.turn != side:
		return false
	var step = msg.get("move")
	if kind == "war":
		if (
			typeof(step) != TYPE_ARRAY
			or step.size() != 3
			or not Store.integer(step[0], -1, 80)
			or not Store.integer(step[1], -1, 80)
			or not Store.integer(step[2], 0, 1)
		):
			return false
		if not game.apply(int(step[0]), int(step[1]), bool(step[2])):
			return false
	else:
		if not Store.bounded_text(step, 5) or not game.play_uci(step):
			return false
		elapsed[side] -= Pace.increment(stage)
	offer = 0
	line.append(step)
	changed = Time.get_ticks_msec()
	if game.result:
		finish(game.winner, "")
	elif line.size() >= 4096:
		finish(0, "수 한도")
	return true


func detach(id: String, abandon: bool):
	var who := seat(id)
	if who == 2:
		spectators.erase(id)
		return
	if not who:
		return
	if abandon:
		disconnected.erase(who)
		if phase == "wait":
			phase = "closed"
		elif phase == "live":
			finish(-who, "상대 퇴장")
		users[who] = ""
		rematch = 0
	else:
		disconnected[who] = Time.get_ticks_msec() + GRACE_MS


func packet(id: String) -> Dictionary:
	var who := seat(id)
	var missing := 0
	var seconds := 0
	if not disconnected.is_empty():
		missing = disconnected.keys()[0]
		seconds = maxi(0, ceili((disconnected[missing] - Time.get_ticks_msec()) * .001))
	return {
		"op": "state",
		"code": code,
		"kind": kind,
		"map": stage,
		"phase": phase,
		"round": generation,
		"side": who,
		"white": players.get(1, {}),
		"black": players.get(-1, {}),
		"watch": spectators.size(),
		"line": line,
		"winner": game.winner if game else 0,
		"result": game.result if game else "",
		"clock": [elapsed[1], elapsed[-1]],
		"ranked": ranked,
		"delta": rating_delta.get(who, 0),
		"missing": missing,
		"seconds": seconds,
		"draw": offer,
		"again": rematch,
		"quick": quick,
		"can_again": not users[1].is_empty() and not users[-1].is_empty() and disconnected.is_empty()
	}
