extends SceneTree
const Journal = preload("res://scripts/journal.gd")
var m
var count := 0
var failed := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, desc: String):
	count += 1
	if not ok:
		failed += 1
		push_error(desc)


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m._action("classic")
	m.prefs.motion = false
	m._preferences(false)
	var j = Journal.new()
	var path = "user://test-%d.json" % Time.get_ticks_usec()
	j.open(path)
	m.journal = j
	m.hud.journal = j
	var s = m.session
	s.local(182)
	for code in ["e2e4", "a7a6", "e4e5", "d7d5"]:
		var args = s.game.parse_move(code)
		check(s.submit(args[0], args[1]), "Play " + code)
	m._action("menu")
	m._action("save")
	check(j.saved.size() == 1 and j.recent.moves.size() == 4, "Bookmark and autosave")
	var before = s.game.key()
	var clock = s.elapsed.duplicate()
	var clocks = s.before_moves.duplicate(true)
	m._action("home")
	j = Journal.new()
	j.open(path)
	m.journal = j
	m.hud.journal = j
	m._action("archive")
	check(m.hud.dialog == "archive" and m.hud.controls.has("load_1"), "Load via the menu")
	m._action("load_0")
	check(s.game.key() == before and s.before_moves.size() == 4, "Rights, en passant, time history")
	check(is_equal_approx(clock[1], s.elapsed[1]) and is_equal_approx(clock[-1], s.elapsed[-1]), "Saved clocks")
	check(s.control == 182 and s.seconds == 180, "Correct bonus")
	check(s.submit(36, 43) and s.game.b[35] == 0, "En passant after loading")
	s.undo()
	s.undo()
	check(
		is_equal_approx(s.elapsed[1], clocks[3][1]) and is_equal_approx(s.elapsed[-1], clocks[3][-1]),
		"Undo clock from bookmark"
	)
	check(
		s.game.records.size() == 3 and j.saved[0].moves.size() == 4 and j.recent.moves.size() == 3,
		"Separate automatic and manual states"
	)
	var corrupt = j.saved[0].duplicate(true)
	corrupt.moves[1] = "e7e4"
	check(Journal.unpack(corrupt).is_empty(), "Reject illegal saved moves")
	corrupt = j.saved[0].duplicate(true)
	corrupt.times[0][0] = INF
	check(Journal.unpack(corrupt).is_empty(), "Reject invalid time")
	corrupt = j.saved[0].duplicate(true)
	corrupt.bot = "black"
	check(Journal.unpack(corrupt).is_empty(), "Reject invalid seat")
	check(Journal.unpack({"v": 1}).is_empty(), "Reject incomplete save")
	m._action("home")
	m._action("archive")
	m._action("load_1")
	s.action("resign")
	check(j.recent.is_empty() and j.saved.size() == 1 and j.finished.size() == 1, "Store completed game")
	m._action("home")
	m._action("archive")
	m._action("shelf_1")
	m._action("load_0")
	check(s.archived and s.state == s.State.FINISHED and m.hud.replay_ply == 4, "Archive opens as review")
	s.undo()
	s.action("rematch")
	check(s.game.records.size() == 4 and s.game.winner == -1, "Immutable history")
	m._action("menu")
	check(m.hud.dialog == "result" and not is_instance_valid(m.hud.controls.get("again")), "History actions")
	m._action("home")
	for level in range(1, 9):
		s.local(60, -1, level)
		s.submit(12, 28)
		m._save_game(true)
		s.action("resign")
	check(j.saved.size() == 5 and j.saved[0].level == 8 and j.saved[-1].level == 4, "Bookmark rotation")
	m._action("home")
	m._action("archive")
	m._action("shelf_1")
	m._action("page_1")
	check(is_instance_valid(m.hud.controls.get("load_5")), "Paged history")
	m._action("shelf_0")
	m._action("load_0")
	check(s.bot == -1 and s.bot_level == 8 and s.game.turn == -1 and s.seconds == 60, "AI restore")
	m._action("home")
	s.local(0)
	for c in ["g1f3", "g8f6", "f3g1", "f6g8", "g1f3", "g8f6"]:
		var a = s.game.parse_move(c)
		s.submit(a[0], a[1])
	var id = s.save_id
	s.restore(Journal.unpack(j.recent))
	check(s.save_id == id and s.game.seen[s.game.key()] == 2, "Repetition history and game ID")
	s.submit(21, 6)
	s.submit(45, 62)
	check(s.game.result.ends_with("동일 국면 3회"), "Draw after restore")
	DirAccess.remove_absolute(path)
	print("Journal ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
