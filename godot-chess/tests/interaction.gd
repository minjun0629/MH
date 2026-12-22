extends SceneTree
## Input regression, run from project root with godot --headless -s tests/interaction.gd.
var app
var failed := 0
var count := 0


func _initialize():
	_run.call_deferred()


func verify(ok: bool, message: String):
	count += 1
	if not ok:
		failed += 1
		push_error(message)


func _event(pos, button, pressed):
	var e := InputEventMouseButton.new()
	e.position = pos
	e.global_position = pos
	e.button_index = button
	e.pressed = pressed
	root.push_input(e, true)


func _motion(pos, delta, mask = 0):
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = delta
	e.button_mask = mask
	root.push_input(e, true)


func _click(pos):
	_motion(pos, Vector2.ZERO)
	_event(pos, 1, true)
	_event(pos, 1, false)


func _button(key):
	var control = app.hud.controls.get(key)
	if not is_instance_valid(control):
		verify(false, "Missing " + key)
		return
	_click(control.get_global_rect().get_center())


func _project(index: int, y := .15):
	var point = app.studio.cam.unproject_position(app.studio.square(index) + Vector3.UP * y)
	if app.render_cache:
		return point * root.get_visible_rect().size / Vector2(app.render_cache.size)
	return point


func _run():
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.prefs.motion = false
	app.prefs.auto = false
	app.prefs.duration = 0
	app._preferences(false)
	await process_frame
	_button("classic")
	await process_frame
	_button("catalog")
	await process_frame
	verify(app.hud.scene_name == "catalog" and app.studio.pieces.size() == 1, "Catalog from title")
	var center = root.get_visible_rect().size * Vector2(.65, .5)
	var start_yaw = app.gallery.yaw
	_motion(center, Vector2.ZERO)
	_event(center, 1, true)
	_motion(center + Vector2(60, -12), Vector2(60, -12), 1)
	_event(center + Vector2(60, -12), 1, false)
	_event(center, 4, true)
	verify(app.gallery.zoom < 1. and app.gallery.yaw != start_yaw, "Drag and zoom in catalog")
	_button("stone_1")
	_button("figure_5")
	await process_frame
	verify(app.studio.pieces[36].get_meta("code") == -5, "Switch to dark queen")
	_button("diagram")
	await process_frame
	verify(app.gallery.diagram and app.studio.markers.get_child_count() >= 28, "Queen rays on board")
	_button("home")
	await process_frame
	verify(app.hud.scene_name == "title", "Home from catalog")
	_button("online")
	await process_frame
	verify(app.hud.dialog == "host", "Network dialog from main menu")
	_button("room_1")
	await process_frame
	verify(app.hud.dialog == "join", "Join tab")
	_button("connect")
	await process_frame
	verify(app.hud.dialog_error != "", "Invalid IP input rejected")
	_button("back")
	await process_frame
	_button("local")
	await process_frame
	verify(app.hud.scene_name == "game", "Local match from button")
	verify(app.studio.pieces.size() == 32, "Starting pieces")
	for i in 64:
		if app.session.game.b[i] == 0:
			continue
		var where = _project(i)
		var found = app.studio.pick(app._pixel(where))
		verify(found == i, "Expected piece %d, found %d at %s" % [i, found, where])
	_click(_project(12, .56))
	verify(app.selected == 12 and 28 in app.targets, "Click on white pawn")
	_click(_project(12, .56))
	verify(app.selected == -1 and app.targets.is_empty(), "Click the selected pawn again to deselect")
	_click(_project(12, .56))
	_click(_project(28, 0.))
	verify(app.session.game.b[28] == 1 and app.session.game.turn == -1, "Click on e4")
	await process_frame
	var from = _project(52, .31)
	var to = _project(36, 0.)
	_motion(from, Vector2.ZERO)
	_event(from, 1, true)
	var invalid = _project(35, 0.)
	_motion(invalid, invalid - from, 1)
	_event(invalid, 1, false)
	verify(app.selected == 52 and app.session.game.b[52] == -1, "Invalid drop retains the selected pawn")
	verify(app.studio.pieces[52].position.distance_to(app.studio.square(52)) < .1, "Pawn snaps back")
	_motion(from, Vector2.ZERO)
	_event(from, 1, true)
	_motion(to, to - from, 1)
	verify(app.dragging, "Selected pawn can be dragged again")
	_event(to, 1, false)
	verify(app.session.game.b[36] == -1, "Drag and drop e7 to e5")
	_button("close")
	await process_frame
	verify(app.camera.view_name == "close" and app.studio.cam_distance < 6., "Focus close to the last move")
	verify(app.studio.cam_target.x == .5 and app.studio.cam_target.z == -.5, "Focus on e5")
	_button("front")
	await process_frame
	verify(app.camera.view_name == "front" and app.studio.cam_distance > 10., "Front camera")
	_button("top")
	await process_frame
	verify(app.camera.pitch > 89., "Enter overhead")
	_button("flip")
	await process_frame
	verify(app.camera.side == -1 and _project(56).y > _project(0).y, "Flip board to black")
	_button("free")
	await process_frame
	for i in 64:
		if not app.studio.pieces.has(i):
			continue
		var found = app.studio.pick(app._pixel(_project(i)))
		verify(found == i, "Black POV expected %d, got %d" % [i, found])
	var c = root.get_visible_rect().get_center()
	_motion(c, Vector2.ZERO)
	_event(c, 2, true)
	_motion(c + Vector2(120, -80), Vector2(120, -80), 2)
	_event(c + Vector2(120, -80), 2, false)
	await process_frame
	verify(app.camera.pitch < 45. and absf(app.camera.yaw) > 2., "Orbit gesture")
	_event(c, 4, true)
	await process_frame
	verify(app.camera.zoom < 1., "Wheel zoom")
	_button("free")
	await process_frame
	_button("history")
	await process_frame
	verify(app.hud.timeline, "Open log")
	_button("ply_1")
	await process_frame
	verify(app.hud.replay_ply == 1 and app.studio.pieces.has(52) and app.session.paused, "Move review")
	_button("present")
	await process_frame
	verify(
		app.hud.replay_ply == -1 and app.studio.pieces.has(36) and not app.session.paused,
		"Return to live position"
	)
	_button("undo")
	await process_frame
	verify(app.session.game.moves == ["e2–e4"] and app.studio.pieces.has(52), "Undo from HUD")
	_button("menu")
	await process_frame
	verify(app.session.paused and app.hud.dialog == "menu", "Pause screen")
	_button("settings")
	await process_frame
	verify(app.hud.dialog == "settings", "In-game settings")
	_button("back")
	await process_frame
	verify(app.hud.dialog == "menu", "Back from settings")
	_button("restart")
	await process_frame
	_button("yes_restart")
	await process_frame
	verify(app.session.game.moves.is_empty() and not app.session.paused, "Restart")
	# Castle and en passant update both the rule position and the mesh map.
	for pair in [
		[12, 28], [48, 40], [28, 36], [51, 35], [36, 43], [52, 43], [6, 21], [57, 42], [5, 26], [62, 45], [4, 6]
	]:
		verify(app.session.submit(pair[0], pair[1]), "Valid " + str(pair))
		for i in 64:
			var code = app.studio.pieces[i].get_meta("code") if app.studio.pieces.has(i) else 0
			verify(code == app.session.game.b[i], "Visual mismatch at %d after %s" % [i, pair])
	app.session.local(0)
	for pair in [[8, 24], [55, 39], [24, 32], [39, 31], [32, 40], [31, 23], [40, 49], [23, 14]]:
		verify(app.session.submit(pair[0], pair[1]), "Promotion setup " + str(pair))
	app._select(49)
	app._try_move(56)
	await process_frame
	verify(app.hud.dialog == "promotion", "Promotion panel")
	_button("promote_2")
	await process_frame
	verify(app.session.game.b[56] == 2 and app.studio.pieces[56].get_meta("code") == 2, "Underpromotion")
	app.session.local(0)
	for pair in [[13, 21], [52, 36], [14, 30], [59, 31]]:
		app.session.submit(pair[0], pair[1])
	await process_frame
	verify(app.hud.dialog == "result" and app.session.game.winner == -1, "Mate result")
	_button("again")
	await process_frame
	verify(app.session.game.b[13] == 1 and app.hud.dialog == "", "Rematch")
	app.session.local(180)
	app.session.last_tick -= 181000
	app.session._tick(Time.get_ticks_msec())
	verify(app.session.game.result == "흑 승리 · 시간 초과", "Flag fall")
	print("Interaction: ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
