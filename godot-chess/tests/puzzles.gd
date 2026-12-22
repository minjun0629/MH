extends SceneTree
const Challenge = preload("res://scripts/challenge.gd")
var failed := 0
var count := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, desc: String):
	count += 1
	if not ok:
		failed += 1
		push_error(desc)


func run():
	var groups := [0, 0, 0, 0]
	var seen := {}
	for index in Challenge.Book.GAMES.size():
		var goal := Challenge.new(index)
		var game := goal.game
		var key = game.key()
		check(not seen.has(key), "Unique position %d" % index)
		seen[key] = true
		groups[(goal.length() - 1) * 2 + int(goal.side == -1)] += 1
		check(game.result == "" and goal.length() in [1, 2], "Valid challenge %d" % index)
		for code in goal.line:
			check(not goal.expected().is_empty() and game.play_uci(code), "Valid line %d" % index)
			goal.step += 1
		check(game.result.ends_with("체크메이트") and game.winner == goal.side, "Complete %d" % index)
	check(groups == [24, 24, 24, 24], "Balanced set")
	var m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m._action("classic")
	m.prefs.motion = false
	m.prefs.auto = true
	m._preferences(false)
	var s = m.session
	m._action("puzzle")
	var task = s.puzzle
	check(task.daily and m.camera.side == task.side and s.can_move(), "Correct color")
	var args = task.expected()
	var wrong := []
	for a in 64:
		for b in s.game.legal(a):
			if a != args[0] or b != args[1]:
				wrong = [a, b]
				break
		if wrong:
			break
	var key = s.game.key()
	if wrong:
		m._select(wrong[0])
		m._try_move(wrong[1])
		check(task.misses == 1 and s.game.key() == key and task.step == 0 and m.selected == -1, "Retry")
	m._action("hint")
	check(m.selected == args[0] and m.studio.route != null and task.hints == 1, "Puzzle hint")
	s.undo()
	m._action("history")
	check(not m.hud.timeline and s.game.key() == key, "Cannot undo or browse setup")
	for i in task.line.size():
		if s.can_move():
			args = task.expected()
			s.submit(args[0], args[1], args[2])
		else:
			s.puzzle_reply()
	check(m.hud.dialog == "solved" and m.profile.puzzles == 1 and 8 in m.profile.medals, "Daily solved")
	check(
		m.journal.finished.is_empty() and m.journal.recent.is_empty() and m.profile.matches == 0,
		"Puzzle separate from matches"
	)
	m._action("back")
	m._action("flip")
	m._action("menu")
	m._action("puzzle_more")
	check(not s.puzzle.daily and s.can_move(), "Optional extra")
	s.training(1)
	args = s.puzzle.expected()
	s.submit(args[0], args[1], args[2])
	check(not s.can_move() and s.puzzle.step == 1, "Reply pending")
	m._action("menu")
	await create_timer(.18).timeout
	check(s.puzzle.step == 1 and s.paused, "Menu holds puzzle")
	m._action("resume")
	await create_timer(.19).timeout
	check(s.puzzle.step == 2 and s.can_move(), "Forced reply")
	args = s.puzzle.expected()
	s.submit(args[0], args[1], args[2])
	check(m.hud.dialog == "solved" and m.profile.puzzles == 1, "No double count")
	m._action("puzzle_reset")
	check(s.puzzle.index == 1 and s.puzzle.step == 0 and not s.puzzle.daily, "Restart")
	m._action("home")
	m._action("local")
	check(not s.puzzle and s.game.records.is_empty(), "Leave puzzle")
	print("Puzzles ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
