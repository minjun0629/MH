extends RefCounted
## Delay a tap until release. A second finger turns it into a camera gesture
## without accidentally playing the move under the first fingertip. Godot
## continues to route its emulated mouse events to GUI controls.
var points: Dictionary = {}
var origin := Vector2.ZERO
var multi := false
var moving := false
var blocked := false
var last_touch := -1000


func reset():
	points.clear()
	multi = false
	moving = false
	blocked = false


func synthesized(event: InputEvent) -> bool:
	return (
		event is InputEventMouse
		and event.device == InputEvent.DEVICE_ID_EMULATION
		and (not points.is_empty() or Time.get_ticks_msec() - last_touch < 350)
	)


func _over_button(app, where: Vector2) -> bool:
	for button in app.hud.controls.values():
		if (
			is_instance_valid(button)
			and button.is_visible_in_tree()
			and button.get_global_rect().has_point(where)
		):
			return true
	return false


func _cancel(app):
	if app.hud.scene_name == "battle":
		app.war._clear_pointer()
	else:
		app._clear_pointer()
	moving = false


func _click(app, where: Vector2, down: bool):
	var e := InputEventMouseButton.new()
	e.position = where
	e.global_position = where
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	if down:
		app._unhandled_input(e)
	else:
		app._input(e)


func _drag(app, event: InputEventScreenDrag):
	if not moving:
		if event.position.distance_to(origin) < 10.:
			return
		# A slide starting on a target should never be converted to a click.
		var index: int = app.studio.pick(app._pixel(origin))
		if app.hud.scene_name == "battle":
			var war = app.war
			if war.busy or not war.model.is_human() or not war.model.game.ready(index) or index in war.choices:
				blocked = true
				return
		else:
			if (
				not app.session.can_move()
				or index < 0
				or app.session.game.b[index] * app.session.game.turn <= 0
			):
				blocked = true
				return
		_click(app, origin, true)
		moving = true
	var e := InputEventMouseMotion.new()
	e.position = event.position
	e.global_position = e.position
	e.relative = event.relative
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	app._input(e)


func _orbit(app, delta: Vector2, factor: float):
	if absf(factor - 1.) > .0001:
		app.camera.magnify(log(clampf(factor, .5, 2.)) / -log(.888))
	if delta.length_squared() > .001:
		app.camera.rotate(delta)
		app.hud.current_view = app.camera.view_name
		if app.hud.scene_name == "battle":
			app.war.screen.camera(app.studio)
		else:
			app.hud.set_camera(app.camera.view_name)


func handle(app, event: InputEvent) -> bool:
	if app.hud.scene_name not in ["game", "battle"] or app.hud.dialog:
		if points:
			reset()
		return false
	if synthesized(event):
		return true
	if event is InputEventMagnifyGesture:
		_orbit(app, Vector2.ZERO, event.factor)
		return true
	if event is InputEventPanGesture:
		_orbit(app, event.delta * 5., 1.)
		return true
	if not (event is InputEventScreenTouch or event is InputEventScreenDrag):
		return false
	last_touch = Time.get_ticks_msec()
	var finger: int = event.index
	var pos: Vector2 = event.position
	if event is InputEventScreenTouch:
		if event.pressed:
			if not points:
				reset()
				origin = pos
				blocked = _over_button(app, pos)
			else:
				multi = true
				_cancel(app)
			points[finger] = pos
		elif points.has(finger):
			points.erase(finger)
			if event.canceled or _over_button(app, pos):
				_cancel(app)
			elif not blocked and not multi:
				if not moving:
					_click(app, origin, true)
				_click(app, pos, false)
			if points.is_empty():
				reset()
		return true
	if not points.has(finger) or blocked:
		return true
	var previous: Vector2 = points[finger]
	points[finger] = pos
	if not multi:
		_drag(app, event)
	elif points.size() == 2:
		var other: Vector2 = points[points.keys()[1] if points.keys()[0] == finger else points.keys()[0]]
		var ratio := maxf(30., pos.distance_to(other)) / maxf(30., previous.distance_to(other))
		_orbit(app, (pos - previous) * .5, ratio)
	return true
