extends SceneTree
var m
var count := 0
var failed := 0


func _initialize():
	run.call_deferred()


func check(state: bool, desc: String):
	count += 1
	if state:
		return
	failed += 1
	push_error(desc)


func click(key):
	var b = m.hud.controls.get(key)
	var ok = is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled
	check(ok, "Available " + key)
	if ok:
		b.pressed.emit()


func until(is_ready: Callable, desc: String):
	var deadline = Time.get_ticks_msec() + 5000
	while not is_ready.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	check(is_ready.call(), desc)


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.prefs.motion = false
	m.prefs.auto = false
	m.prefs.duration = 0
	m._preferences(false)
	await process_frame
	click("classic")
	click("cpu")
	click("level_7")
	click("color_0")
	click("cpu_start")
	check(m.session.bot == -1 and m.session.bot_level == 8, "AI options")
	click("hint")
	await until(func(): return not m.hint_move.is_empty(), "Suggestion")
	check(m.selected >= 0 and m.studio.route != null, "3D arrow")
	m._select(12)
	m._try_move(28)
	check(not m.session.can_move() and not m.session.submit(52, 36), "Cannot move opponent")
	click("menu")
	check(m.session.paused, "Pause CPU")
	await create_timer(.23).timeout
	check(m.session.game.records.size() == 1, "No CPU moves in a menu")
	click("resume")
	await until(func(): return m.session.game.records.size() == 2, "Reply played")
	click("undo")
	check(m.session.game.records.is_empty(), "Undo full turn")
	m.session.local(0, 1, 4)
	await until(func(): return m.session.game.records.size() == 1, "Computer goes first")
	check(m.camera.side == -1 and m.session.can_move(), "Black plays from bottom")
	click("menu")
	click("resign")
	click("yes_resign")
	check(m.session.game.winner == 1, "Correct resignation")
	click("again")
	check(m.session.bot == 1, "Rematch keeps color")
	m._home()
	await create_timer(.25).timeout
	check(m.hud.scene_name == "title" and m.session.game.records.is_empty(), "No stale reply")
	print("Practice ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
