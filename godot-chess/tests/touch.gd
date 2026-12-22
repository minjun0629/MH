extends "res://tests/interaction.gd"


func touch(finger: int, where: Vector2, pressed: bool):
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = where
	e.pressed = pressed
	root.push_input(e, true)


func swipe(finger: int, where: Vector2, delta: Vector2):
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = where
	e.relative = delta
	root.push_input(e, true)


func tap(where: Vector2):
	touch(0, where, true)
	touch(0, where, false)


func pinch(start: Vector2):
	var yaw: float = app.camera.target_yaw
	var zoom: float = app.camera.target_zoom
	touch(0, start, true)
	touch(1, start + Vector2(70, 0), true)
	swipe(1, start + Vector2(140, 0), Vector2(70, 0))
	touch(0, start, false)
	touch(1, start + Vector2(140, 0), false)
	verify(app.camera.target_zoom < zoom and app.camera.target_yaw != yaw, "pinch and rotation")
	verify(app.touch.points.is_empty(), "pointers released")
	app.camera.reset("free")
	app.camera.update(.1)


func _run():
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.prefs.motion = false
	app.prefs.auto = false
	app.war.model.seen_rules = true
	app._preferences(false)
	await process_frame
	app._action("war_solo")
	app._action("war_style_1")
	app._action("war_march")
	await process_frame
	tap(_project(13, .35))
	verify(app.war.selected == 13 and 22 in app.war.choices, "tap pawn")
	pinch(_project(22))
	verify(app.war.model.game.logbook.is_empty(), "first fingertip cannot spend action")
	tap(_project(22))
	verify(app.war.model.game.b[22] == 1, "tap destination")
	var src = _project(67, .27)
	var dst = _project(58)
	touch(0, src, true)
	swipe(0, dst, dst - src)
	touch(0, dst, false)
	verify(app.war.model.game.b[58] == -1 and not app.war.dragging, "drag tactical piece")
	app._action("war_leave")
	app._action("classic")
	app._action("local")
	await process_frame
	tap(_project(12, .38))
	verify(app.selected == 12, "select chess pawn")
	pinch(_project(28))
	verify(app.session.game.moves.is_empty(), "no accidental chess move")
	tap(_project(28))
	verify(app.session.game.b[28] == 1, "tap e4")
	src = _project(52, .27)
	dst = _project(36)
	touch(0, src, true)
	swipe(0, dst, dst - src)
	touch(0, dst, false)
	verify(app.session.game.b[36] == -1 and not app.dragging, "drag e5")
	touch(0, _project(6, .3), true)
	app._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	verify(app.touch.points.is_empty() and not app.dragging, "focus loss")
	print("Touch ", count - failed, " passed, ", failed, " failed")
	quit(int(failed > 0))
