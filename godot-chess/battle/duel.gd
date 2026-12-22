extends RefCounted
## One source of truth for a local duel or campaign. A network game uses the
## same commands, but only the server may append them to the command log.
const Board = preload("res://battle/board.gd")
const Tactician = preload("res://battle/tactician.gd")
const Store = preload("res://scripts/storage.gd")
enum Mode { SOLO, HOTSEAT, ONLINE, REPLAY }
const LEVELS = ["견습", "전술가", "지휘관"]
var brain := Tactician.new()
var game: Board
var mode := Mode.SOLO
var level := 1
var stage := 0
var side := 1
var path := ""
var stars := [0, 0, 0]
var saved: Dictionary = {}
var latest: Dictionary = {}
var seen_rules := false
var progress_error := false
var replay_step := 0
var replay_line := []
var active := false
var online_code := ""
var players := {}
var watch_count := 0
var ranked := false
var rating_change := 0
var rematch := 0
var can_again := true


func open(filename: String):
	path = filename
	var data := Store.read(filename, 32768)
	if data.get("v") != 1:
		return
	if typeof(data.get("stars")) == TYPE_ARRAY and data.stars.size() == 3:
		for i in 3:
			if Store.integer(data.stars[i], 0, 3):
				stars[i] = int(data.stars[i])
	seen_rules = data.get("rules", false) == true
	for key in ["saved", "latest"]:
		var item = data.get(key)
		if (
			typeof(item) != TYPE_DICTIONARY
			or not Store.integer(item.get("map"), 0, 2)
			or not Store.integer(item.get("level"), 0, 2)
		):
			continue
		if not Store.integer(item.get("mode"), 0, 2) or typeof(item.get("line")) != TYPE_ARRAY:
			continue
		if key == "saved" and int(item.mode) == Mode.ONLINE:
			continue
		var board = Board.replay(int(item.map), item.line)
		if board and (key == "latest" or board.result.is_empty()) and not item.line.is_empty():
			set(key, item)


func persist():
	progress_error = not Store.write(
		path, {"v": 1, "stars": stars, "saved": saved, "latest": latest, "rules": seen_rules}
	)


func begin(location: int, style: Mode, strength: int):
	stage = clampi(location, 0, 2)
	mode = style
	level = clampi(strength, 0, 2)
	side = 0 if mode == Mode.HOTSEAT else 1
	game = Board.new(stage)
	active = true
	replay_step = 0
	replay_line = []
	if mode != Mode.ONLINE:
		online_code = ""
		players.clear()
		watch_count = 0
		ranked = false
		rating_change = 0
		rematch = 0
		can_again = true


func resume_match() -> bool:
	if saved.is_empty():
		return false
	var restored = Board.replay(int(saved.map), saved.line)
	if not restored or restored.result:
		return false
	begin(int(saved.map), int(saved.mode) as Mode, int(saved.level))
	game = restored
	return true


func review(data: Dictionary, step: int) -> bool:
	if data.is_empty():
		return false
	var index := clampi(step, 0, data.line.size())
	var past = Board.replay(int(data.map), data.line.slice(0, index))
	if not past:
		return false
	game = past
	active = true
	stage = game.stage
	mode = Mode.REPLAY
	players.clear()
	side = 2
	replay_line = data.line.duplicate(true)
	replay_step = index
	return true


func is_human() -> bool:
	return (
		active and game != null and not game.result and mode != Mode.REPLAY and (side == 0 or side == game.turn)
	)


func command(a: int, b: int, skill: bool, authoritative := false) -> bool:
	if not active or not game or game.result or mode == Mode.REPLAY:
		return false
	if (mode == Mode.ONLINE and not authoritative) or (not authoritative and not is_human()):
		return false
	if not game.apply(a, b, skill):
		return false
	record()
	return true


func automate() -> bool:
	if not active or mode != Mode.SOLO or game.result or game.turn == side:
		return false
	var move := brain.choose(game, level)
	return command(move.x, move.y, move.z == 1, true)


func record():
	if mode == Mode.REPLAY or not active:
		return
	var data := {"map": stage, "mode": int(mode), "level": level, "line": game.logbook.duplicate(true)}
	if game.result:
		if mode == Mode.SOLO and game.winner == side:
			stars[stage] = maxi(stars[stage], level + 1)
		if mode != Mode.ONLINE:
			saved = {}
		if not game.logbook.is_empty():
			latest = data
	elif mode != Mode.ONLINE:
		saved = data if not game.logbook.is_empty() else {}
	persist()


func can_undo() -> bool:
	return active and mode in [Mode.HOTSEAT, Mode.SOLO] and not game.logbook.is_empty() and not game.result


func undo() -> bool:
	if not can_undo():
		return false
	var line := game.logbook.duplicate()
	var state: Board
	while not line.is_empty():
		line.pop_back()
		state = Board.replay(stage, line)
		if mode != Mode.SOLO or state.turn == side:
			break
	game = state
	record()
	return true
