extends Node
## Coordinates presentation and input. The actual game and its action
## validation stay independent from scene lifetime and camera orientation.
const Arena = preload("res://battle/arena.gd")
const Motion = preload("res://battle/animation.gd")
const Board = preload("res://battle/board.gd")
const Duel = preload("res://battle/duel.gd")
const PanelUI = preload("res://battle/panel.gd")
var model := Duel.new()
var screen := PanelUI.new()
var arena := Arena.new()
var fx := Motion.new()
var host
var s
var h
var cam
var selected := -1
var over := -1
var skill := false
var choices := PackedInt32Array()
var rotate_button := 0
var pressed_tile := -1
var clicked_at := Vector2.ZERO
var dragging := false
var pending := 0.
var ai_delay := 0.
var title_time := 0.
var previous := ""
var busy := false
var loading := false


func setup(main):
	host = main
	s = main.studio
	h = main.hud
	cam = main.camera
	arena.setup(s)
	fx.setup(s)
	screen.bind(h, model)
	fx.struck.connect(screen.impacts)
	model.open("user://war.json" if main.persist else "")


func _stage(id: int):
	host.sound.arrangement(true)
	s.battlefield(true)
	s.uniform_set(host.prefs.army, false)
	arena.visible = true
	arena.build(id)
	arena.configure(host.prefs.high, not s.fast)
	s.unit_size = .89
	s.key.light_color = Color(["fff2d5", "e1f7ff", "ffd1a6"][id])
	s.key.light_energy = .46
	s.w.set_warmth([.185, .035, .75][id])
	s.lens.set_shader_parameter("vignette", .4)


func classic():
	host.sound.arrangement(false)
	stop()
	arena.visible = false
	s.battlefield(false)
	s.key.light_energy = .42
	s.change_finish(host.prefs.finish)
	s.room.surroundings(host.prefs.ambience, host.prefs.high, not s.fast)
	s.uniform_set(host.prefs.skin, false)


func stop():
	_clear_pointer()
	model.active = false
	pending = 0.
	busy = false
	ai_delay = 0.
	selected = -1
	over = -1
	skill = false
	choices.clear()
	fx.reset()


func lobby():
	stop()
	_stage(0)
	s.unit_size = 1.01
	title_time = 0.
	var board := Board.new(0)
	board.b[5] = 3
	board.b[13] = 0
	board.b[15] = 0
	s.populate(board.b)
	s.pieces[4].rotation.y = .16
	s.pieces[5].rotation.y = -.0
	s.pieces[3].rotation.y = .06
	for i in arena.seals:
		arena.seals[i][0].visible = true
	arena.update_goals(board)
	s.lens.set_shader_parameter("cinematic", 1.)
	s.lens.set_shader_parameter("vignette", .53)
	hero_shot()


func hero_shot():
	var phase := title_time
	var yaw := .489 + .048 * sin(phase * .377)
	var goal := Vector3(-.656, .96, 4.376)
	goal -= Vector3(cos(yaw), 0., -sin(yaw)) * clampf((h.w / h.h - 1.778) * .57, -.55, 1.35)
	s.pose(yaw, 11.45 + .61 * sin(phase * .421), 5.21 + .087 * sin(phase * .36), goal, 26.5)
	s.lens.set_shader_parameter("distance_to_plane", s.cam.global_position.distance_to(Vector3(0, 1., 4.)))
	s.lens.set_shader_parameter("aperture", 1.)


func parade():
	_stage(0)
	s.unit_size = 1.
	var display := PackedInt32Array()
	display.resize(81)
	display[31] = screen.info_page
	s.populate(display)
	for i in arena.seals:
		arena.seals[i][0].visible = false
	h.front.visible = false
	screen.units()
	title_time = 0.
	unit_shot()


func unit_shot():
	var yaw := .49 + title_time * .48
	s.pieces[31].rotation.y = -.18 if screen.info_page != 2 else .93
	var height: float = s.HEIGHTS[screen.info_page]
	if s.skin == 4 and screen.info_page in [1, 2]:
		height *= 1.15
	var offset: Vector3 = Vector3(cos(yaw), 0., -sin(yaw))
	var focus: Vector3 = s.square(31) + Vector3.UP * (height * .47) - offset * height * .417
	s.pose(yaw, 14., maxf(2.14, height * 2.88), focus, 29.7)
	s.lens.set_shader_parameter("aperture", .83)


func deploy():
	h.front.visible = false
	_stage(screen.map_id)
	var demo := Board.new(screen.map_id)
	s.populate(demo.b)
	arena.update_goals(demo)
	screen.deploy()
	deploy_shot()


func deploy_shot():
	var yaw := .322 + sin(title_time * .25) * .052
	var focus := Vector3(-3.77, .23, 1.135)
	s.pose(yaw, 38.4, 21.2, focus, 32.7)
	s.lens.set_shader_parameter("aperture", .17)


func start():
	model.begin(
		screen.map_id, Duel.Mode.SOLO if screen.mode_select == 0 else Duel.Mode.HOTSEAT, screen.rank_select
	)
	enter()
	if not model.seen_rules:
		model.seen_rules = true
		model.persist()
		previous = ""
		screen.guide_page = 0
		screen.guide()


func online_state(packet: Dictionary, fresh: bool) -> bool:
	var previous_length := 0 if fresh else model.game.logbook.size()
	var changed: bool = packet.line.size() != previous_length
	var finished_before := not fresh and model.game.result != ""
	var board = Board.replay(packet.map, packet.line) if changed or fresh else model.game
	if not board:
		return false
	if board.result and (packet.result != board.result or packet.winner != board.winner):
		return false
	if fresh:
		stop()
		model.begin(packet.map, Duel.Mode.ONLINE, 1)
		model.side = packet.side
		model.online_code = packet.code
		screen.map_id = packet.map
	model.players = {1: packet.white, -1: packet.black}
	model.watch_count = packet.watch
	model.ranked = packet.ranked
	model.rematch = packet.again
	model.can_again = packet.can_again
	model.rating_change = packet.delta
	board.result = packet.result
	board.winner = packet.winner
	model.game = board
	if board.result and not finished_before:
		model.record()
	if fresh:
		enter()
		if board.result:
			screen.outcome()
	elif changed and not busy and previous_length + 1 == packet.line.size():
		_clear_pointer()
		_after_command()
	elif changed or (board.result and not finished_before):
		s.finish_motion()
		_reset_scene()
		if board.result:
			_arrive()
	else:
		screen.update(selected, skill, busy)
		if h.dialog == "war_result":
			screen.outcome()
	return true


func show_review():
	if model.review(model.latest, 0):
		enter()


func enter():
	s.finish_motion()
	fx.reset()
	_stage(model.stage)
	h.dismiss()
	h.hidden = false
	h.current_view = "free"
	cam.start(-1 if model.side == -1 else 1, not s.fast)
	s.unit_size = .89
	s.lens.set_shader_parameter("vignette", .38)
	_reset_scene()
	screen.field(s)
	host._fade_in()
	host.sound.hit("start")


func _reset_scene():
	_clear_pointer()
	busy = false
	pending = 0.
	ai_delay = .32 if not s.fast else .07
	selected = -1
	skill = false
	choices.clear()
	fx.reset()
	s.populate(model.game.b)
	arena.update_goals(model.game)
	_mark()
	if h.scene_name == "battle":
		screen.update(-1, false, false)


func _clear_pointer():
	if dragging and pressed_tile >= 0:
		s.snap(pressed_tile)
	rotate_button = 0
	dragging = false
	pressed_tile = -1
	over = -1
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if host.render_cache:
		host.render_cache.gesture(false)


func _mark():
	var last: Dictionary = model.game.last
	var tiles := []
	if last.get("from", -1) >= 0:
		tiles = [last.from, last.target]
	s.mark(selected, [], tiles, -1)
	for i in choices:
		if i == selected:
			continue
		var ally: bool = model.game.b[i] * model.game.turn > 0
		var danger: bool = model.game.b[i] * model.game.turn < 0
		if ally:
			s._mark(i, Color("71ffab"), .42, 2)
		elif danger:
			s._mark(i, Color("ff6755"), .38, 2)
		else:
			s._mark(i, Color("f0bbff" if skill else "6afee2"), .32, 1)
	over = -1
	s.frame_changed.emit()


func select(i: int, use_skill := false):
	var g = model.game
	selected = i if i >= 0 and i < Board.SIZE and g.b[i] else -1
	skill = use_skill and selected >= 0
	choices = g.targets(selected, skill) if selected >= 0 and model.is_human() else PackedInt32Array()
	_mark()
	screen.update(selected, skill, busy)
	if selected >= 0:
		cam.follow(selected)
		host.sound.hit("lift")


func _hover(i: int):
	if over == i:
		return
	over = i
	var valid := i in choices
	screen.health.preview = model.game.effects(selected, i, skill) if valid else []
	screen.redraw_positions()
	Input.set_default_cursor_shape(
		Input.CURSOR_POINTING_HAND if valid or (i >= 0 and model.game.b[i]) else Input.CURSOR_ARROW
	)
	if host.render_cache and not dragging:
		return
	s.hover(i if i >= 0 and model.game.walkable(i) else -1)
	if selected >= 0:
		s.trace(selected, i if valid else -1, skill)


func command(a: int, c: int, power := false):
	if busy or h.dialog or not model.is_human():
		return false
	if model.mode == Duel.Mode.ONLINE:
		if not (a == -1 and c == -1 and not power) and c not in model.game.targets(a, power):
			return false
		return host.online.link.play([a, c, int(power)])
	if not model.command(a, c, power):
		return false
	_after_command()
	return true


func _after_command():
	var entry := model.game.last
	pressed_tile = -1
	dragging = false
	selected = -1
	skill = false
	over = -1
	choices.clear()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	var length := fx.perform(entry, model.game.b)
	if entry.target >= 0:
		cam.follow(entry.dest, model.game.b[entry.dest])
	if entry.skill:
		host.sound.hit(host.sound.SPELLS[entry.kind], -5.)
	busy = length > 0.
	pending = length
	if busy:
		screen.update(-1, false, true)
	else:
		_arrive()


func _arrive():
	busy = false
	pending = 0.
	var g = model.game
	arena.update_goals(g)
	_mark()
	screen.update(-1, false, false)
	if not g.last.is_empty():
		if g.last.from >= 0 and (not g.last.skill or g.last.dest != g.last.from):
			host.sound.hit("take" if g.last.changes else "place", -5.)
		if g.last.gain and not g.result:
			host.sound.hit("occupy", -10.)
	if g.result:
		host.sound.hit("victory" if g.winner else "draw")
		h.dismiss()
		h.set_hidden(false)
		screen.outcome()
		return
	if (
		not g.last.is_empty()
		and g.last.side != g.turn
		and model.mode == Duel.Mode.HOTSEAT
		and host.prefs.auto
		and cam.side != g.turn
	):
		camera("flip")
	if model.progress_error:
		h.toast("전투 진행 상황을 저장하지 못했습니다.")
	ai_delay = .58 if not s.fast else .12


func process(dt: float):
	if h.scene_name == "title":
		if not s.fast:
			title_time += minf(dt, .079)
			match h.dialog:
				"war_deploy":
					deploy_shot()
				"war_units":
					unit_shot()
				"":
					hero_shot()
		return
	if h.scene_name != "battle" or not model.active:
		return
	if host.render_cache:
		host.render_cache.gesture(rotate_button != 0 or dragging)
	if cam.dirty:
		cam.update(dt)
		screen.redraw_positions()
	screen.update_dock(dt)
	if busy:
		pending -= dt
		if pending <= 0. and not fx.in_flight():
			_arrive()
		return
	if h.dialog or model.game.result:
		return
	if model.mode == Duel.Mode.SOLO and model.game.turn != model.side:
		ai_delay -= dt
		if ai_delay <= 0. and model.automate():
			_after_command()


func camera(key: String):
	match key:
		"flip":
			cam.flip()
		"free", "front", "top":
			cam.reset(key)
		"close":
			var p := selected
			if p < 0:
				p = model.game.b.find(6 * model.game.turn)
			if p >= 0:
				cam.close_up(p)
		"plus":
			cam.magnify(1.)
		"minus":
			cam.magnify(-1.)
	h.current_view = cam.view_name
	screen.camera(s)


func back():
	if h.dialog in ["war_units", "war_deploy"]:
		host._home()
	elif h.dialog == "war_guide" and previous == "war_menu":
		previous = ""
		screen.pause()
	elif h.dialog == "war_confirm_replace":
		deploy()
	elif h.dialog.begins_with("war_confirm_"):
		screen.pause()
	else:
		h.dismiss()


func action(key: String):
	var part := key.get_slice("_", 0)
	var idx := int(key.get_slice("_", 1))
	match key:
		"friends":
			host.online.menu("war")
		"copy":
			host.online.action("copy")
		"solo":
			screen.mode_select = 0
			deploy()
		"units":
			screen.info_page = 2
			parade()
		"guide":
			previous = h.dialog
			screen.guide_page = 0
			screen.guide()
		"march":
			if model.saved.is_empty():
				start()
			else:
				screen.confirm("replace")
		"yes_replace", "yes_reset":
			start()
		"again":
			if model.mode == Duel.Mode.ONLINE:
				if model.can_again and model.side != 2:
					host.online.link.event("again")
			else:
				start()
		"yes_surrender":
			if model.mode == Duel.Mode.ONLINE and model.side != 2:
				h.dismiss()
				host.online.link.event("resign")
		"yes_quit":
			host.online.exit()
		"resume":
			if model.resume_match():
				enter()
		"review":
			if host.online.entered:
				host.online.exit("review")
			else:
				show_review()
		"prev", "next":
			if model.mode == Duel.Mode.REPLAY:
				if model.review(model.latest, model.replay_step + (-1 if key == "prev" else 1)):
					_reset_scene()
		"menu":
			_clear_pointer()
			if model.game.result and model.mode != Duel.Mode.REPLAY:
				screen.outcome()
			else:
				screen.pause()
		"pass":
			command(-1, -1)
		"hp":
			screen.show_hp = not screen.show_hp
			screen.update(selected, skill, busy)
		"skill":
			if selected < 0 or not model.is_human() or busy or model.game.targets(selected, true).is_empty():
				return
			select(selected, not skill)
			if skill and choices.size() == 1 and choices[0] == selected:
				h.toast("군주를 다시 선택하면 주변 아군을 보호합니다.")
		"undo":
			if not busy and model.undo():
				_reset_scene()
		"reset", "surrender":
			screen.confirm(key)
		"result":
			screen.outcome()
		"leave":
			if host.online.entered:
				if model.side != 2 and not model.game.result:
					screen.confirm("quit")
				else:
					host.online.exit()
			else:
				host._home()
		_:
			match part:
				"help":
					screen.guide_page = idx
					screen.guide()
				"piece":
					screen.info_page = idx
					parade()
				"style":
					screen.mode_select = idx
					screen.deploy()
				"map":
					screen.map_id = idx
					deploy()
				"level":
					screen.rank_select = idx
					screen.deploy()
				"cam":
					camera(key.trim_prefix("cam_"))


func redraw(dia: String):
	if h.scene_name == "battle":
		screen.field(s)
		screen.update(selected, skill, busy)
		cam.dirty = true
	else:
		screen.title()
		hero_shot()
	match dia:
		"war_deploy":
			deploy()
		"war_guide":
			screen.guide()
		"war_menu":
			screen.pause()
		"war_result":
			screen.outcome()
		"war_units":
			parade()
		_:
			if dia.begins_with("war_confirm_"):
				screen.confirm(dia.trim_prefix("war_confirm_"))


func key(event: InputEventKey) -> bool:
	if event.keycode == KEY_ESCAPE:
		if selected >= 0:
			select(-1)
		elif h.hidden:
			h.set_hidden(false)
		else:
			action("menu")
		return true
	match event.keycode:
		KEY_Q:
			action("skill")
		KEY_SPACE:
			action("pass")
		KEY_H:
			action("hp")
		KEY_C:
			camera("close")
		KEY_T:
			camera("top")
		KEY_F:
			camera("flip")
		KEY_V:
			camera("front")
		KEY_R:
			camera("free")
		KEY_TAB:
			h.set_hidden(not h.hidden)
		KEY_MINUS, KEY_KP_SUBTRACT:
			camera("minus")
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			camera("plus")
		KEY_LEFT:
			action("prev")
		KEY_RIGHT:
			action("next")
		KEY_Z:
			if event.ctrl_pressed or event.meta_pressed:
				action("undo")
		_:
			return false
	return true


func pointer(event: InputEvent):
	if h.dialog:
		return
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == rotate_button:
			rotate_button = 0
		if event.button_index == 1 and pressed_tile >= 0:
			if dragging:
				var dest: int = s.pick(host._pixel(event.position), pressed_tile)
				s.snap(pressed_tile)
				if dest in choices and not host._over_ui():
					command(pressed_tile, dest, skill)
				else:
					_mark()
			pressed_tile = -1
			dragging = false
	elif event is InputEventMouseMotion:
		if rotate_button == MOUSE_BUTTON_RIGHT:
			cam.rotate(event.relative)
			h.current_view = cam.view_name
			screen.camera(s)
		elif rotate_button == MOUSE_BUTTON_MIDDLE:
			cam.pan(event.relative)
		elif pressed_tile >= 0 and event.position.distance_to(clicked_at) > 6. and not busy and not skill:
			dragging = true
			s.drag_piece(pressed_tile, host._pixel(event.position))
			_hover(s.pick(host._pixel(event.position), pressed_tile))
		elif host._over_ui():
			_hover(-1)


func input(event: InputEvent):
	if h.dialog:
		return
	if event is InputEventMouseMotion:
		if not busy and not dragging and not rotate_button and selected >= 0:
			_hover(s.pick(host._pixel(event.position)))
		return
	if not (event is InputEventMouseButton and event.pressed):
		return
	match event.button_index:
		MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			rotate_button = event.button_index
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			cam.magnify(1. if event.button_index == 4 else -1.)
		MOUSE_BUTTON_LEFT:
			if busy:
				return
			var i: int = s.pick(host._pixel(event.position))
			if i in choices:
				command(selected, i, skill)
			elif i == selected or i < 0 or not model.game.b[i]:
				select(-1)
			else:
				select(i)
				if model.is_human() and model.game.ready(i):
					pressed_tile = i
					clicked_at = event.position
