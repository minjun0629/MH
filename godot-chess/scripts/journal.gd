extends RefCounted
## A save contains the legal moves, not an arbitrary board or a serialized
## object. Replaying it restores en passant, castling and draw counters too.
const Rules = preload("res://rules.gd")
const Pace = preload("res://scripts/pace.gd")
const Store = preload("res://scripts/storage.gd")
const ACTIVE = 5
const ARCHIVE = 20
var path := ""
var recent := {}
var saved := []
var finished := []


func open(filename: String):
	path = filename
	var data := Store.read(path, 4194304)
	if data.get("v") != 1:
		return
	if _valid(data.get("auto"), false):
		recent = data.auto
	for entry in ["saved", "finished"]:
		var list = data.get(entry)
		if typeof(list) != TYPE_ARRAY:
			continue
		for item in list.slice(0, ACTIVE if entry == "saved" else ARCHIVE):
			if _valid(item, entry == "finished"):
				get(entry).append(item)


func flush() -> bool:
	return Store.write(path, {"v": 1, "auto": recent, "saved": saved, "finished": finished})


static func _clocks(item) -> bool:
	return (
		typeof(item) == TYPE_ARRAY
		and item.size() == 2
		and Store.number(item[0], -50000, 1e8)
		and Store.number(item[1], -50000, 1e8)
	)


static func _valid(item, done: bool) -> bool:
	if typeof(item) != TYPE_DICTIONARY or not Store.bounded_text(item.get("id"), 64):
		return false
	if item.id.is_empty() or not Store.bounded_text(item.get("date"), 26):
		return false
	if not Store.integer(item.get("control"), 0, 900) or int(item.control) not in Pace.IDS:
		return false
	if not Store.integer(item.get("bot"), -1, 1) or not Store.integer(item.get("level"), 1, 10):
		return false
	if not Store.integer(item.get("side"), -1, 2) or (item.side != 0 and not done):
		return false
	if not Store.integer(item.get("winner"), -1, 1) or not Store.bounded_text(item.get("result"), 42):
		return false
	if done == item.result.is_empty() or not _clocks(item.get("elapsed")):
		return false
	if (
		typeof(item.get("moves")) != TYPE_ARRAY
		or item.moves.size() > 10000
		or typeof(item.get("times")) != TYPE_ARRAY
	):
		return false
	if not done and item.times.size() != item.moves.size():
		return false
	for code in item.moves:
		if not Store.bounded_text(code, 5):
			return false
	for pair in item.times:
		if not _clocks(pair):
			return false
	return true


static func snapshot(s) -> Dictionary:
	var history := []
	if not s.game.result:
		for t in s.before_moves:
			history.append([t[1], t[-1]])
	return {
		"id": s.save_id,
		"date": Time.get_datetime_string_from_system(false, true).left(16),
		"control": s.control,
		"bot": s.bot,
		"level": s.bot_level,
		"side": s.seat,
		"elapsed": [s.elapsed[1], s.elapsed[-1]],
		"times": history,
		"moves": Array(s.game.line()),
		"winner": s.game.winner,
		"result": s.game.result,
	}


static func unpack(item: Dictionary) -> Dictionary:
	var done: bool = Store.bounded_text(item.get("result"), 42) and item.result != ""
	if not _valid(item, done):
		return {}
	var board := Rules.new()
	for code in item.moves:
		if not board.play_uci(code):
			return {}
	if board.result != "" and (board.winner != item.winner or board.result != item.result):
		return {}
	if not done and (board.result != "" or item.winner != 0):
		return {}
	board.result = item.result
	board.winner = int(item.winner)
	var history := []
	for t in item.times:
		history.append({1: float(t[0]), -1: float(t[1])})
	return {"game": board, "snapshots": history, "done": done, "details": item}


static func _insert(list: Array, item: Dictionary, capacity: int):
	for i in list.size():
		if list[i].id == item.id:
			list.remove_at(i)
			break
	list.push_front(item)
	if list.size() > capacity:
		list.pop_back()


func record(s, manual := false) -> bool:
	if s.archived or s.save_id.is_empty():
		return true
	if s.state == s.State.FINISHED:
		if recent.get("id") == s.save_id:
			recent = {}
		_insert(finished, snapshot(s), ARCHIVE)
	elif s.state == s.State.LIVE and not s.seat:
		if s.game.records.is_empty() and not manual and recent.get("id") != s.save_id:
			return true
		recent = snapshot(s)
		if manual:
			_insert(saved, recent.duplicate(true), ACTIVE)
	else:
		return true
	return flush()


func list_for(tab: int) -> Array:
	if tab == 1:
		return finished
	var list := saved.duplicate()
	if not recent.is_empty():
		list.push_front(recent)
	return list
