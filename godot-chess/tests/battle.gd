extends SceneTree
const Board = preload("res://battle/board.gd")
const Duel = preload("res://battle/duel.gd")
var m
var d
var ui
var count := 0
var failed := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	count += 1
	if not ok:
		failed += 1
		if failed < 15:
			push_error(message)


func click(key: String):
	var b = m.hud.controls.get(key)
	var ok = is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled
	check(ok, "Visible button " + key)
	if ok:
		b.pressed.emit()


func point(p: Vector2, down: bool):
	var e := InputEventMouseButton.new()
	e.button_index = 1
	e.pressed = down
	e.position = p
	e.global_position = p
	root.push_input(e, true)


func world(i: int):
	var p = m.studio.cam.unproject_position(m.studio.square(i) + Vector3.UP * .13)
	return p


func run():
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.prefs.motion = false
	m.prefs.auto = false
	m._preferences(false)
	d = m.war.model
	ui = m.war
	ui.model.path = "user://test-battle-%d.json" % Time.get_ticks_usec()
	await process_frame
	check(m.studio.tactical and m.hud.war_home, "New play mode opens by default")
	click("war_units")
	for i in range(1, 7):
		click("war_piece_%d" % i)
		check(m.studio.pieces[31].get_meta("code") == i, "3D catalogue")
	click("back")
	click("war_solo")
	click("war_map_2")
	check(ui.arena.stage == 2 and ui.arena.tile_count == 81 - Board.MAPS[2].gaps.size(), "Volcanic field")
	click("war_map_1")
	click("war_map_0")
	click("war_style_1")
	click("war_march")
	check(m.hud.dialog == "war_guide", "First run tutorial")
	click("war_help_1")
	click("war_help_2")
	click("back")
	await process_frame
	check(
		m.hud.scene_name == "battle" and d.game.b.size() == 81 and m.studio.pieces.size() == 20, "Live armies"
	)
	for i in 81:
		check(m.studio.square_at(m.studio.cam.unproject_position(m.studio.square(i))) == i, "9×9 ray mapping")
	for i in [0, 8, 72, 80]:
		var corner: Vector3 = m.studio.square(i)
		m.studio.drag_piece(13, m.studio.cam.unproject_position(corner))
		var held: Vector3 = m.studio.pieces[13].position
		check(held.distance_to(corner + Vector3.UP * .13) < .01, "Drag reaches corner %d" % i)
	m.studio.snap(13)
	for i in [13, 22]:
		var p = world(i)
		point(p, true)
		point(p, false)
		await process_frame
	check(d.game.b[22] == 1 and d.game.round_id == 2, "Play a real mouse move")
	if not d.game.logbook:
		print(
			"Pointer failure ",
			ui.selected,
			" ",
			root.get_visible_rect(),
			" ",
			world(13),
			" ",
			m.studio.pick(world(13))
		)
		quit(1)
		return
	click("war_undo")
	check(d.game.b[13] == 1 and d.game.round_id == 1, "Undo restores side and health")
	ui.select(1)
	click("war_skill")
	check(ui.skill and 20 in ui.choices, "Knight skill enabled")
	check(ui.command(1, 20, true) and d.game.mana[1] == 0, "Spend mana")
	click("menu")
	click("settings")
	click("tab_1")
	click("tab_2")
	click("tab_0")
	click("army_2")
	check(m.studio.skin == 2 and m.studio.pieces.has(20), "Live re-skin")
	click("army_4")
	click("back")
	click("war_leave")
	check(m.hud.scene_name == "title" and d.saved.size() > 0, "Save on exit")
	var other := Duel.new()
	other.open(d.path)
	check(other.resume_match() and other.game.b[20] == 2, "Reload from disk")
	click("war_resume")
	check(d.game.turn == -1 and d.game.b[20] == 2, "Continue same deployment")
	click("war_pass")
	check(d.game.turn == 1, "Pass remaining AP")
	click("war_cam_top")
	await process_frame
	check(m.camera.view_name == "top", "Overhead")
	click("war_cam_free")
	for j in 110:
		if d.game.result:
			break
		var pick = d.brain.choose(d.game, 1)
		check(ui.command(pick.x, pick.y, pick.z == 1), "Execute hot-seat action")
		for i in 81:
			var value = m.studio.pieces[i].get_meta("code") if m.studio.pieces.has(i) else 0
			check(value == d.game.b[i], "3D model matches game after action")
	check(
		m.hud.dialog == "war_result" and d.saved.is_empty() and d.latest.size() > 0, "Victory panel and replay"
	)
	click("war_review")
	check(d.mode == Duel.Mode.REPLAY and d.replay_step == 0, "Replay start")
	click("war_next")
	click("war_next")
	click("war_prev")
	check(d.game.b[20] == 2 and d.replay_step == 1, "Replay navigation")
	click("menu")
	click("war_leave")
	click("war_solo")
	click("war_level_2")
	click("war_march")
	check(d.mode == Duel.Mode.SOLO and d.level == 2, "Solo")
	ui.command(13, 22)
	var limit = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < limit and d.game.turn == -1:
		await process_frame
	check(d.game.logbook.size() == 3 and d.game.turn == 1, "Automated double reply")
	click("war_undo")
	check(d.game.logbook.is_empty() and d.game.b[13] == 1, "Undo human action plus computer reply")
	click("menu")
	click("war_leave")
	click("classic")
	click("local")
	check(not m.studio.tactical and m.studio.pieces.size() == 32, "Classic and battle are isolated")
	m._home()
	click("war_title")
	check(m.studio.tactical and ui.arena.visible, "Back to Crown War")
	DirAccess.remove_absolute(d.path)
	print("Battle ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
