extends SceneTree
const Review = preload("res://scripts/review.gd")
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
	check(is_equal_approx(Review.estimate(0), 50.), "Even")
	check(is_equal_approx(Review.estimate(-94) + Review.estimate(94), 100.), "White perspective")
	check(Review.grade(100, true) == 0, "Engine choice")
	for i in 4:
		check(Review.grade([0, 5, 10, 20][i], false) == i + 1, "Loss threshold %d" % i)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.prefs.motion = false
	m._preferences(false)
	m.session.local(0)
	m._action("report")
	check(m.hud.dialog == "", "No live analysis")
	for pair in [[13, 21], [52, 36], [14, 30], [59, 31]]:
		m.session.submit(pair[0], pair[1])
	check(m.hud.dialog == "result", "Mate summary")
	m._action("report")
	check(m.hud.dialog == "report", "Opened analysis")
	var limit = Time.get_ticks_msec() + 7500
	while not m.report.complete() and Time.get_ticks_msec() < limit:
		await process_frame
	check(m.report.complete(), "All positions")
	if not m.report.complete():
		quit(1)
		return
	check(m.report.probabilities.size() == 5 and m.report.probabilities.back() == 0., "Mate enforced")
	check(m.report.grades.size() == 4 and m.report.grades.back() == 0, "Mate graded best")
	if not m.coach.disabled:
		check(m.report.grades[2] == 4, "Blunder")
		check(m.report.cursor == 2, "Selects biggest loss")
		check(m.report.suggestions[3] == "d8h4", "Black's mating idea")
	m.hud.review_graph.picked.emit(3)
	check(m.report.cursor == 3, "Select graph point")
	m._action("show_best")
	check(m.hud.replay_ply == 3 and is_instance_valid(m.studio.route), "Best variation on board")
	check(m.session.game.moves.size() == 4 and m.session.game.winner == -1, "Review doesn't change play")
	m.hud.controls.report.pressed.emit()
	check(m.hud.dialog == "report" and m.report.cursor == 3, "Report restored")
	m._action("back_result")
	m._action("again")
	check(m.report == null and m.hud.dialog == "", "Rematch resets")
	m.session.submit(12, 28)
	m.session.action("resign")
	m._action("report")
	m._action("back")
	m._action("home")
	await create_timer(.15).timeout
	check(m.report == null and m.hud.scene_name == "title", "Stale evaluation discarded")
	m.prefs.motion = true
	m._preferences(false)
	m.session.local(0)
	for pair in [[13, 21], [52, 36], [14, 30], [59, 31]]:
		m.session.submit(pair[0], pair[1])
	await create_timer(.62).timeout
	check(m.finale and m.camera.view_name == "close", "Mate cinematic")
	await create_timer(1.45).timeout
	check(m.hud.dialog == "result", "Cinematic finishes")
	m._action("review")
	check(not m.finale and m.camera.view_name == "free", "Restore view")
	print("Review ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
