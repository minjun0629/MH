extends Node
## A single non-blocking UCI process. The caller can invalidate a search
## during undo, navigation or rematch without applying a stale bestmove.
const Rules = preload("res://rules.gd")
const LEVEL_NODES = [50, 140, 350, 800, 1800, 4500, 12000, 30000, 80000, 240000]
const SKILLS = [0, 1, 3, 5, 7, 10, 13, 16, 18, 20]
const ERRORS = [.60, .41, .24, .11, .035, 0., 0., 0., 0., 0.]
signal answered(kind: String, ply: int, move: String, centipawns: int)
var engine: Dictionary = {}
var buffer := ""
var deadline := 0
var task: Dictionary = {}
var waiting: Dictionary = {}
var discard := false
var disabled := false
var points := 0
var force_native := false
var engine_name := "Stockfish 11"

const WINDOWS_ENGINE := "res://engine/stockfish.exe"


func _windows_engine() -> String:
	# UCI is a separate executable. Keep a verified local copy when running
	# the single-file Windows export, even from a read-only game folder.
	var payload := FileAccess.get_file_as_bytes(WINDOWS_ENGINE)
	if payload.is_empty():
		return ""
	var path := ProjectSettings.globalize_path("user://stockfish-11-x64.exe")
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == payload:
		return path
	var output := FileAccess.open(path, FileAccess.WRITE)
	if output == null:
		return ""
	output.store_buffer(payload)
	output.close()
	return path if FileAccess.get_file_as_bytes(path) == payload else ""


func executable(prepare := true) -> String:
	var user_path := OS.get_environment("AURUM_STOCKFISH")
	if user_path.is_absolute_path() and FileAccess.file_exists(user_path):
		return user_path
	if Engine.get_architecture_name() != "x86_64" or OS.get_name() not in ["Linux", "Windows"]:
		return ""
	if OS.has_feature("windows") and not OS.has_feature("editor") and FileAccess.file_exists(WINDOWS_ENGINE):
		return _windows_engine() if prepare else WINDOWS_ENGINE
	var folder := OS.get_executable_path().get_base_dir().path_join("engine")
	if OS.has_feature("editor"):
		folder = ProjectSettings.globalize_path("res://engine")
	var path := folder.path_join("stockfish.exe" if OS.get_name() == "Windows" else "stockfish")
	return path if FileAccess.file_exists(path) else ""


func _ready():
	disabled = executable(false).is_empty()
	if disabled:
		engine_name = "Aurum"
	set_process(false)


func _send(value: String):
	engine.stdio.store_string(value + "\n")
	engine.stdio.flush()


func _launch() -> bool:
	if disabled or force_native:
		return false
	if not engine.is_empty():
		return true
	var path := executable()
	if path == "":
		return false
	engine = OS.execute_with_pipe(path, PackedStringArray(), false)
	if not engine.has("stdio"):
		disabled = true
		return false
	_send("uci\nsetoption name Threads value 1\nsetoption name Hash value 16\nisready")
	return true


func request(game, kind: String, ply: int, level := 10):
	if ply < 0 or ply > game.records.size():
		return
	cancel()
	waiting = {"kind": kind, "ply": ply, "game": game, "level": clampi(level, 1, 10)}
	set_process(true)


func cancel():
	waiting.clear()
	if task.is_empty() or discard:
		return
	discard = true
	if not engine.is_empty() and OS.is_process_running(engine.pid):
		_send("stop")


func _start():
	task = waiting
	waiting = {}
	discard = false
	points = 0
	var level: int = task.level - 1
	if not _launch():
		_fallback()
		return
	var depth = LEVEL_NODES[level] if task.kind == "turn" else (60000 if task.kind == "hint" else 24000)
	var prefix: PackedStringArray = task.game.line(task.ply)
	var position := "position startpos"
	if not prefix.is_empty():
		position += " moves " + " ".join(prefix)
	_send("setoption name Skill Level value %d\n%s\ngo nodes %d" % [SKILLS[level], position, depth])
	deadline = Time.get_ticks_msec() + 7500


func _process(_dt: float):
	if task.is_empty():
		if waiting.is_empty():
			set_process(false)
			return
		_start()
	if task.is_empty():
		return
	if Time.get_ticks_msec() > deadline or not OS.is_process_running(engine.pid):
		_drop()
		disabled = true
		_fallback()
		return
	for n in 4:
		var chunk: PackedByteArray = engine.stdio.get_buffer(8192)
		if chunk.is_empty():
			break
		buffer += chunk.get_string_from_ascii()
		var end = buffer.find("\n")
		while end >= 0:
			var row = buffer.left(end).strip_edges()
			buffer = buffer.substr(end + 1)
			if row.begins_with("id name "):
				engine_name = row.trim_prefix("id name ").left(24)
			elif (
				row.begins_with("info ")
				and " score " in row
				and (" multipv 1 " in row or " multipv " not in row)
			):
				var score = row.get_slice(" score ", 1)
				var value := int(score.get_slice(" ", 1))
				points = (signi(value) * 10000 if score.begins_with("mate ") else clampi(value, -9900, 9900))
			elif row.begins_with("bestmove "):
				_deliver(row.get_slice(" ", 1))
				return
			end = buffer.find("\n")


func _deliver(move: String):
	var job := task
	task = {}
	if discard:
		return
	if job.kind == "turn" and randf() < ERRORS[job.level - 1]:
		var alternatives = _candidates(job.game)
		if not alternatives.is_empty():
			move = alternatives.pick_random()
	answered.emit(job.kind, job.ply, move, points * (1 if job.ply % 2 == 0 else -1))


func _candidates(board) -> Array:
	var options := []
	for i in 64:
		for j in board.legal(i):
			options.append(board.coord(i) + board.coord(j) + ("q" if board.promotes(i, j) else ""))
	return options


# Limited offline fallback for devices where Godot cannot launch a child
# process. Prefer captures, development, promotions and protected squares.
func _fallback():
	if discard:
		task = {}
		return
	engine_name = "Aurum"
	var position = Rules.new()
	for code in task.game.line(task.ply):
		position.play_uci(code)
	var best := ""
	var highest := -INF
	points = position.advantage() * position.turn * 100
	for option in _candidates(position):
		var args = position.parse_move(option)
		var dest: int = args[1]
		var score: float = Rules.POINTS[absi(position.b[dest])] * 104.
		if position.promotes(args[0], dest):
			score += 800.
		var raw: Array = position.b.duplicate()
		position._place(args[0], dest, args[2])
		if position.attacked(dest):
			score -= Rules.POINTS[absi(position.b[dest])] * 95.
		position.b = raw
		score += 12. - absf(dest % 8 - 3.5) - absf(dest / 8 - 3.5)
		if score > highest:
			best = option
			highest = score
	_deliver(best)


func _drop():
	if not engine.is_empty():
		if OS.is_process_running(engine.pid):
			_send("stop\nquit")
		engine.stdio.close()
		engine.stderr.close()
		engine = {}
	buffer = ""


func _exit_tree():
	_drop()
