extends Node3D
## The 3D scene, mouse controller and UI observe a single chess session.
const Director = preload("res://battle/director.gd")
var war := Director.new()
const Touch = preload("res://scripts/touch.gd")
var touch := Touch.new()
const Online = preload("res://net/online.gd")
var online := Online.new()
const Studio = preload("res://scripts/atelier.gd")
const HUD = preload("res://ui/hud.gd")
const Session = preload("res://scripts/session.gd")
const Orbit = preload("res://scripts/orbit.gd")
const Catalog = preload("res://scripts/catalog.gd")
const Sound = preload("res://scripts/sound.gd")
const Cache = preload("res://scripts/render_cache.gd")
const Profile = preload("res://scripts/profile.gd")
var profile := Profile.new()
var picker: FileDialog
const Journal = preload("res://scripts/journal.gd")
var journal := Journal.new()
var shelf_tab := 0
var shelf_page := 0
var save_warning := false
const Review = preload("res://scripts/review.gd")
var report: Review
var finale := false
var last_angle := "free"
const Coach = preload("res://scripts/coach.gd")
var coach := Coach.new()
var thinking_stamp := -1
var next_ai_time := 0
var hint_move := ""
const PREFS = "user://preferences.cfg"
@onready var studio: Studio = $Atelier
var hud := HUD.new()
var session := Session.new()
@onready var camera := Orbit.new(studio)
var sound := Sound.new()
@onready var gallery := Catalog.new(studio)
var render_cache: Cache
var prefs := {
	"muted": false,
	"level": 4,
	"color": 0,
	"fullscreen": false,
	"finish": 0,
	"skin": 0,
	"army": 4,
	"ambience": 0,
	"fade": true,
	"effects": 80,
	"musicvol": 65,
	"duration": 0,
	"sfx": true,
	"music": true,
	"high": true,
	"motion": true,
	"auto": false,
	"server": ""
}
var persist := not (
	OS.is_debug_build()
	and (
		OS.get_cmdline_args().has("-s")
		or OS.get_cmdline_args().has("--script")
		or DisplayServer.get_name() == "headless"
	)
)
var title_time := 0.
var selected := -1
var hover_index := -1
var targets := []
var pressing := -1
var pressed_selected := false
var press_point := Vector2.ZERO
var dragging := false
var rotate_button := 0
var promote_dest := -1
var dragged_move := false
var test_side := 0
var resize_pending := false
var shutting_down := false
var motion_timer := 0
var prior_dialog := ""
var hud_effect := CanvasLayer.new()
var curtain := ColorRect.new()
var curtain_anim: Tween
var prior_dialog_on_prompt := ""


func _ready():
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(880, 550)
	if persist:
		_load_options()
	if not Online.Link.valid_url(prefs.server):
		prefs.server = ""
	profile.open("user://player.json" if persist else "")
	hud.player = profile
	session.identity = profile.public_card()
	journal.open("user://games.json" if persist else "")
	hud.journal = journal
	if Cache.needed():
		render_cache = Cache.new()
		render_cache.attach(self, studio)
	studio.assemble()
	# RPC paths must match across different renderers and platforms.
	session.name = "Session"
	add_child(session)
	add_child(sound)
	add_child(coach)
	coach.answered.connect(_coach_reply)
	add_child(hud)
	hud.prefs = prefs
	hud.requested.connect(_action)
	hud.size_update.connect(_resized)
	hud.audio_level.connect(
		func(channel, value):
			prefs[channel] = value
			prefs["sfx" if channel == "effects" else "music"] = value > 0
			if value > 0:
				prefs.muted = false
			sound.configure(prefs)
			hud.update_icons()
			_store_options()
	)
	session.started.connect(_begin)
	session.moved.connect(_played)
	session.finished.connect(_finished)
	session.connection_error.connect(func(reason): hud.network(true, reason))
	session.interrupted.connect(_lost)
	session.offer_changed.connect(_offer_changed)
	session.rewound.connect(_rewound)
	session.missed.connect(_puzzle_miss)
	hud_effect.layer = 70
	add_child(hud_effect)
	hud_effect.add_child(curtain)
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.color = Color("060c13")
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(war)
	war.setup(self)
	hud.war = war
	add_child(online)
	online.setup(self)
	_preferences(false)
	if prefs.fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_home()
	var args = OS.get_cmdline_user_args()
	if OS.is_debug_build() and DisplayServer.get_name() == "headless":
		if "host-test" in args:
			test_side = 1
		if "join-test" in args:
			test_side = -1
		if test_side and session.open_room(test_side, "127.0.0.1", 0) != OK:
			push_error("Could not start network test")
			get_tree().quit(1)


func _load_options():
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) != OK:
		return
	for key in prefs:
		var value = cfg.get_value("game", key, prefs[key])
		if typeof(value) == typeof(prefs[key]):
			prefs[key] = value
	if prefs.duration not in session.TIMES:
		prefs.duration = 0
	prefs.finish = clampi(prefs.finish, 0, 2)
	for field_name in ["skin", "army", "ambience"]:
		prefs[field_name] = clampi(prefs[field_name], 0, 4)
	for field_name in ["effects", "musicvol"]:
		prefs[field_name] = clampi(prefs[field_name], 0, 100)
	prefs.level = clampi(prefs.level, 1, 10)
	prefs.color = clampi(prefs.color, 0, 2)


func _preferences(save := true):
	studio.fast = not prefs.motion or render_cache != null
	studio.quality(prefs.high)
	if render_cache:
		render_cache.quality(prefs.high)
	if not studio.tactical:
		studio.change_finish(prefs.finish)
		if prefs.skin != studio.skin:
			studio.uniform_set(prefs.skin)
			if hud.scene_name == "game":
				_show_targets()
			elif hud.scene_name == "catalog":
				gallery.apply()
		if not hud.war_home:
			studio.room.surroundings(prefs.ambience, prefs.high, not studio.fast)
	else:
		var changed: bool = studio.skin != prefs.army
		studio.uniform_set(prefs.army)
		war.arena.configure(prefs.high, not studio.fast)
		if changed and hud.scene_name == "title":
			if hud.dialog == "war_units":
				war.parade()
			elif hud.dialog not in ["war_deploy", "war_confirm_replace"]:
				war.lobby()
		elif hud.scene_name == "battle":
			war._mark()
	sound.configure(prefs)
	camera.animated = prefs.motion and not render_cache
	hud.update_icons()
	if save:
		_store_options()


func _store_options():
	if not persist:
		return
	var cfg := ConfigFile.new()
	for key in prefs:
		cfg.set_value("game", key, prefs[key])
	if cfg.save(PREFS) != OK:
		hud.toast("이 기기에 설정을 저장하지 못했습니다.")


func _fade_in():
	if curtain_anim:
		curtain_anim.kill()
	curtain.modulate.a = .86 if prefs.motion and DisplayServer.get_name() != "headless" else 0.
	if curtain.modulate.a > .0:
		curtain_anim = create_tween()
		curtain_anim.tween_property(curtain, "modulate:a", 0., .42).set_trans(Tween.TRANS_SINE).set_ease(
			Tween.EASE_OUT
		)


func _save_game(manual := false):
	if session.puzzle:
		return
	if not journal.record(session, manual):
		if manual or not save_warning:
			hud.toast("대국을 저장하지 못했습니다. 저장 공간을 확인하세요.")
		save_warning = true
	elif manual:
		hud.toast("보관함에 대국을 저장했습니다.")


func _load_game(index: int):
	var list := journal.list_for(shelf_tab)
	if index < 0 or index >= list.size():
		return
	var saved := Journal.unpack(list[index])
	if saved.is_empty():
		hud.toast("기보가 손상되어 대국을 불러올 수 없습니다.")
		return
	session.restore(saved)
	if session.archived:
		_review(session.game.records.size())
	else:
		hud.toast("저장한 대국을 이어서 둡니다.")


func _home():
	if session.state == session.State.LIVE:
		_save_game()
	_end_finale()
	report = null
	hud.return_report = false
	_cancel_search()
	motion_timer += 1
	session.close()
	hud.dismiss()
	hud.hidden = false
	hud.replay_ply = -1
	hud.timeline = false
	hud.title()
	_clear_pointer()
	selected = -1
	targets.clear()
	if hud.war_home:
		war.lobby()
	else:
		war.classic()
		studio.menu_layout()
	title_time = 0.
	_fade_in()


func _begin():
	if studio.tactical:
		war.classic()
	_end_finale()
	report = null
	hud.return_report = false
	_cancel_search()
	motion_timer += 1
	hud.dismiss()
	hud.replay_ply = -1
	hud.hidden = false
	hud.timeline = false
	_clear_pointer()
	selected = -1
	targets = []
	var side := -1 if session.seat == -1 or session.bot == 1 else 1
	camera.start(session.puzzle.side if session.puzzle else side, prefs.motion)
	studio.populate(session.game.b)
	hud.game_view(session, camera.view_name, camera.side)
	_show_targets()
	_fade_in()
	sound.hit("start")
	if test_side == 1:
		session.submit.call_deferred(12, 28, 5)


func _show_targets():
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hover_index = -1
	var game = session.game
	var check = game.b.find(game.turn * 6) if game.in_check() else -1
	studio.mark(selected, targets, game.last(), check)


func _clear_pointer():
	if dragging and pressing >= 0:
		studio.snap(pressing)
	dragging = false
	dragged_move = false
	pressing = -1
	pressed_selected = false
	rotate_button = 0
	if render_cache:
		render_cache.gesture(false)
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	hover_index = -1
	studio.hover(-1)


func _select(i: int):
	hint_move = ""
	selected = i
	targets = session.game.legal(i) if i >= 0 else []
	if selected >= 0:
		sound.hit("lift")
		# A moving camera would shift the destination under an active drag.
		if pressing < 0:
			camera.follow(selected)
	_show_targets()


func _try_move(dest: int):
	if selected < 0 or dest not in targets:
		return
	if session.game.promotes(selected, dest):
		promote_dest = dest
		studio.snap(selected)
		hud.promotion()
		return
	_submit(dest, 5)


func _submit(dest: int, p: int):
	dragged_move = dragging
	if not session.submit(selected, dest, p) or session.seat == -1 or session.wire:
		studio.snap(selected)
		dragged_move = false
	dragging = false
	pressing = -1


func _played(a: int, b: int, capture: bool):
	if not session.puzzle:
		profile.move(session)
	if session.state == session.State.LIVE:
		_save_game()
	_cancel_search()
	motion_timer += 1
	studio.execute(a, b, session.game.b, dragged_move)
	camera.follow(b)
	dragged_move = false
	selected = -1
	targets = []
	pressing = -1
	dragging = false
	_show_targets()
	hud.refresh_game()
	_landing(motion_timer, capture, session.game.in_check())
	if test_side == -1 and session.game.moves.size() == 1:
		session.submit.call_deferred(52, 36, 5)
	if test_side and session.game.moves.size() == 2:
		print("SYNC ", session.seat, session.game.moves, session.game.key())


func _landing(stamp: int, capture: bool, check: bool):
	if not studio.fast:
		await get_tree().create_timer(.24).timeout
	if stamp != motion_timer:
		return
	sound.hit("take" if capture else "place", -3.)
	if session.game.result != "":
		return
	if check:
		sound.hit("check", -8.)
	if (
		prefs.auto
		and not session.puzzle
		and not session.bot
		and session.seat == 0
		and camera.side != session.game.turn
		and session.state == session.State.LIVE
	):
		_change_camera("flip")


func _puzzle_miss():
	_clear_pointer()
	_select(-1)
	hud.refresh_game()
	hud.toast("이 수로는 메이트할 수 없어요. 다른 수를 찾아보세요.")


func _finished():
	if session.puzzle:
		if session.puzzle.daily:
			profile.solve(session.puzzle.day)
		_cancel_search()
		_clear_pointer()
		hud.dismiss()
		hud.set_hidden(false)
		hud.refresh_game()
		var completed = session.puzzle
		if prefs.motion:
			await get_tree().create_timer(.63).timeout
		if session.puzzle == completed:
			sound.hit("victory")
			hud.puzzle_result()
		return
	profile.finish(session)
	_save_game()
	_cancel_search()
	var stamp = motion_timer
	_clear_pointer()
	if selected != -1:
		_select(-1)
	hud.dismiss()
	hud.set_hidden(false)
	hud.refresh_game()
	if prefs.motion:
		await get_tree().create_timer(.4).timeout
	if stamp != motion_timer or session.state != session.State.FINISHED or hud.dialog or hud.replay_ply >= 0:
		return
	sound.hit("victory" if session.game.winner else "draw")
	if prefs.motion and session.game.result.ends_with("체크메이트"):
		last_angle = camera.view_name
		finale = true
		var king: int = session.game.b.find(-6 * session.game.winner)
		camera.close_up(king)
		camera.target_pitch = 28.
		camera.target_zoom = 1.18
		camera.target_yaw = camera._shortest(.31 + (PI if session.game.winner == 1 else 0.))
		studio.lens.set_shader_parameter("vignette", .89)
		studio.lens.set_shader_parameter("cinematic", 1.)
		studio._light_selection(king)
		hud.set_hidden(true)
		await get_tree().create_timer(1.36).timeout
		if not finale or stamp != motion_timer or session.state != session.State.FINISHED:
			return
		hud.set_hidden(false)
	hud.outcome(true)


func _end_finale():
	if not finale:
		return
	finale = false
	studio._light_selection(-1)
	studio.board_shot()
	hud.set_hidden(false)
	_change_camera(last_angle)


func _rewound():
	_save_game()
	_end_finale()
	report = null
	hud.return_report = false
	_cancel_search()
	motion_timer += 1
	_clear_pointer()
	hud.replay_ply = -1
	studio.populate(session.game.b)
	_select(-1)
	_refocus()
	if prefs.auto and not session.bot and camera.side != session.game.turn:
		_change_camera("flip")
	hud.refresh_game()
	sound.hit("place")


func _lost():
	_clear_pointer()
	hud.set_hidden(false)
	if hud.replay_ply < 0:
		_select(-1)
	hud.refresh_game()
	hud.disconnected()


func _offer_changed():
	hud.draw_offer()
	if session.state == session.State.FINISHED and hud.dialog == "result":
		hud.outcome()
	if session.offer and session.offer != session.seat and session.seat != 2:
		hud.set_hidden(false)
		sound.hit("start")


func _show_report():
	if session.puzzle or session.state != session.State.FINISHED or session.game.records.is_empty():
		return
	_end_finale()
	if report == null:
		report = Review.new(session.game.records.size())
	hud.report(report, coach.engine_name)
	if not report.complete():
		coach.request(session.game, "analysis", report.probabilities.size())


func _inspect_best():
	if not report or report.cursor < 0:
		return
	var code := report.suggestions[report.cursor]
	var board = Session.Rules.new()
	for move in session.game.line(report.cursor):
		board.play_uci(move)
	var best = board.parse_move(code)
	if best.is_empty():
		hud.toast("이 국면에는 추천 수가 없습니다.")
		return
	hud.return_report = true
	_review(report.cursor)
	studio.trace(best[0], best[1], true)
	hud.toast("추천 수     " + code.left(2) + "  →  " + code.substr(2, 2))


func _review(ply: int):
	if session.puzzle:
		return
	if session.seat and session.state == session.State.LIVE:
		return
	_end_finale()
	var game = session.game
	hud.dismiss()
	_clear_pointer()
	selected = -1
	targets = []
	hud.timeline = true
	_cancel_search()
	session.pause_local(ply >= 0)
	if ply < 0:
		hud.replay_ply = -1
		studio.populate(game.b)
		_show_targets()
	else:
		ply = clampi(ply, 0, game.records.size())
		hud.replay_ply = ply
		var board = game.records[ply].grid if ply < game.records.size() else game.b
		studio.populate(board)
		if ply > 0:
			var entry = game.records[ply - 1]
			studio.mark(-1, [], [entry.a, entry.b], -1)
	_refocus()
	hud.refresh_game()


func _process(delta: float):
	hud.update_dock(delta)
	if hud.scene_name == "battle" or (hud.scene_name == "title" and hud.war_home):
		war.process(delta)
		return
	if hud.scene_name == "title":
		if hud.dialog == "find" and session.lan.update():
			hud.browse(session.lan)
		elif hud.dialog == "lookup" and session.lan.update():
			if not session.lan.rooms.is_empty():
				_open(false, session.lan.rooms[0].ip, session.lan.requested)
			elif not session.lan.searching:
				hud.network(true, "방을 찾지 못했습니다. 코드와 같은 네트워크인지 확인하세요.")
		if prefs.motion and not hud.dialog and not render_cache:
			title_time += minf(delta, .08)
			studio.menu_shot(title_time)
	elif hud.scene_name == "catalog":
		if render_cache:
			render_cache.gesture(rotate_button != 0)
		if not gallery.diagram and gallery.spin and prefs.motion and not render_cache:
			gallery.yaw += delta * .115
			gallery.apply()
	else:
		if render_cache:
			render_cache.gesture(rotate_button != 0 or dragging)
		camera.update(delta)
		hud.clocks()
		if (
			session.puzzle
			and session.game.turn != session.puzzle.side
			and _active_board()
			and Time.get_ticks_msec() >= next_ai_time
		):
			session.puzzle_reply()
		if (
			session.bot
			and session.bot == session.game.turn
			and _active_board()
			and thinking_stamp != motion_timer
			and Time.get_ticks_msec() >= next_ai_time
		):
			thinking_stamp = motion_timer
			coach.request(session.game, "turn", session.game.records.size(), session.bot_level)


func _resized():
	if resize_pending:
		return
	resize_pending = true
	_redraw.call_deferred()


func _redraw():
	resize_pending = false
	var dia = hud.dialog
	var err = hud.dialog_error
	var address = hud.room_ip
	if hud.scene_name == "battle" or (hud.scene_name == "title" and hud.war_home):
		war.redraw(dia)
	elif hud.scene_name == "title":
		hud.title()
		studio.menu_shot(title_time)
	elif hud.scene_name == "catalog":
		gallery.apply()
		hud.catalog(gallery)
	else:
		hud.game_view(session, camera.view_name, camera.side)
		camera.dirty = true
	if dia.begins_with("net_"):
		online.ui.redraw(dia)
	if online.notice:
		online.ui.connection(online.notice)
	match dia:
		"solved":
			hud.puzzle_result()
		"profile":
			hud.profile_view()
		"archive":
			hud.archive(shelf_tab, shelf_page)
		"cpu":
			hud.computer()
		"settings":
			hud.options()
		"guide":
			hud.guide()
		"menu":
			hud.pause_screen()
		"host", "join":
			hud.network(dia == "join", err)
		"find":
			hud.browse(session.lan)
		"lookup":
			hud.lookup(session.lan.requested)
		"waiting":
			hud.waiting(
				session.seat == 1, address, session.lan.code if session.seat == 1 and session.lan.socket else ""
			)
		"promotion":
			hud.promotion()
		"result":
			hud.outcome()
		"report":
			hud.report(report, coach.engine_name)
		"lost":
			hud.disconnected()
		_:
			if dia.begins_with("confirm_"):
				hud.confirm(dia.trim_prefix("confirm_"))


func _focal_square() -> int:
	if selected >= 0:
		return selected
	var ply: int = hud.replay_ply if hud.replay_ply >= 0 else session.game.records.size()
	if ply > 0:
		return session.game.records[ply - 1].b
	return 6 if camera.side == 1 else 57


func _refocus():
	camera.follow(_focal_square())


func _change_camera(key: String):
	match key:
		"flip":
			camera.flip()
			hud.flip = camera.side
			hud.refresh_game()
		"free", "front", "top":
			camera.reset(key)
		"close":
			camera.close_up(_focal_square())
		"plus":
			camera.magnify(1.)
		"minus":
			camera.magnify(-1.)
	hud.set_camera(camera.view_name)


func _open_menu():
	_end_finale()
	_cancel_search()
	if hud.replay_ply >= 0:
		_review(-1)
	_clear_pointer()
	session.pause_local(true)
	hud.pause_screen()


func _resume():
	hud.dismiss()
	if hud.replay_ply < 0:
		session.pause_local(false)


func _back():
	if hud.dialog.begins_with("net_"):
		online.back()
		return
	if hud.dialog.begins_with("war_"):
		war.back()
		return
	if hud.dialog == "settings" and prior_dialog == "war_menu":
		war.screen.pause()
		return
	match hud.dialog:
		"report":
			_cancel_search()
			hud.outcome()
		"result":
			_end_finale()
			_resume()
		"settings", "guide":
			if prior_dialog == "menu":
				hud.pause_screen()
			else:
				_resume()
		"find", "lookup":
			session.lan.stop()
			hud.network(true)
		"waiting":
			var joining = session.seat == -1
			session.close()
			hud.network(joining)
		"promotion":
			hud.dismiss()
			studio.snap(selected)
		"confirm_resign", "confirm_restart", "confirm_leave", "confirm_draw":
			if prior_dialog_on_prompt == "menu":
				hud.pause_screen()
			else:
				_resume()
		_:
			_resume()


func _host_address() -> String:
	for value in IP.get_local_addresses():
		if ":" in value:
			continue
		if value.begins_with("192.168.") or value.begins_with("10."):
			return value
		if value.begins_with("172.") and int(value.get_slice(".", 1)) in range(16, 32):
			return value
	return "127.0.0.1"


func _open(host: bool, room_address := "", expected_code := ""):
	var ip = room_address
	if not host and ip.is_empty():
		ip = hud.ip_entry.text.strip_edges()
	var candidate = ip.replace(" ", "").replace("-", "")
	if not host and session.Rooms.valid_code(candidate):
		if session.lan.find("", candidate):
			hud.lookup(candidate)
		else:
			hud.network(true, "방 검색을 시작할 수 없습니다. 호스트 IP를 입력하세요.")
		return
	if not host and not ip.is_valid_ip_address():
		hud.network(true, "여섯 자리 방 코드 또는 IP 주소를 입력하세요.")
		return
	var err = session.open_room(1 if host else -1, ip, prefs.duration, expected_code)
	if err != OK:
		hud.network(not host, "UDP 24680 포트가 이미 사용 중입니다." if host else "이 주소에 연결할 수 없습니다.")
		return
	hud.waiting(host, _host_address() if host else ip, session.lan.code if host and session.lan.socket else "")


func _toggle_history():
	if session.puzzle:
		return
	if hud.replay_ply >= 0:
		_review(-1)
	hud.timeline = not hud.timeline
	hud.refresh_game()


func _catalog(index: int, color: int, pattern: bool):
	if studio.tactical:
		war.classic()
	_clear_pointer()
	gallery.select(index, color, pattern)
	hud.catalog(gallery)


func _open_photo():
	if not is_instance_valid(picker):
		picker = FileDialog.new()
		picker.title = "프로필 사진 선택"
		picker.access = FileDialog.ACCESS_FILESYSTEM
		picker.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		picker.filters = PackedStringArray(["*.jpg,*.jpeg,*.png; JPEG, PNG"])
		picker.use_native_dialog = true
		picker.file_selected.connect(_photo_selected)
		add_child(picker)
	picker.popup_centered_ratio(.68)


func _photo_selected(path: String):
	if hud.dialog != "profile":
		return
	var image = profile.load_photo(path)
	if image == null:
		hud.toast("8MB 이하, 4096px 이하의 PNG 또는 JPG를 선택하세요.")
		return
	hud.pending_image = image
	hud.draft_avatar = -1
	hud.profile_view()


func _apply_profile():
	var nick := Profile.clean_name(hud.draft_name)
	if nick.is_empty() or nick != hud.draft_name.strip_edges():
		hud.toast("닉네임은 한글, 영문, 숫자 등으로 1~12자까지 입력하세요.")
		return
	if hud.draft_avatar < 0 and hud.pending_image != null and not profile.set_photo(hud.pending_image):
		hud.toast("사진을 저장하지 못했습니다.")
		return
	profile.nickname = nick
	profile.avatar = hud.draft_avatar
	profile.title = hud.draft_title
	var saved := profile.flush()
	session.identity = profile.public_card()
	hud.dismiss()
	hud.title()
	hud.toast("프로필을 저장했습니다." if saved else "프로필을 기기에 저장하지 못했습니다.")


func _action(key: String):
	if key == "draw_menu":
		key = "draw"
	sound.hit("switch")
	if key.begins_with("net_"):
		online.action(key.trim_prefix("net_"))
		return
	if key == "classic" or key == "war_title":
		hud.war_home = key == "war_title"
		_home()
		return
	if key.begins_with("war_") or (hud.scene_name == "battle" and key == "menu"):
		war.action(key.trim_prefix("war_"))
		return
	match key:
		"catalog":
			_catalog(2, 1, false)
			_fade_in()
		"diagram":
			_catalog(gallery.kind, gallery.side, not gallery.diagram)
		"home_exit":
			_home()
		"puzzle":
			session.training()
		"puzzle_reset":
			session.training(-1 if session.puzzle.daily else session.puzzle.index)
		"puzzle_more":
			session.training(session.puzzle.index + 1)
		"profile":
			hud.profile_view(true)
		"profile_save":
			_apply_profile()
		"pick_photo":
			_open_photo()
		"archive":
			shelf_tab = int(journal.list_for(0).is_empty() and not journal.finished.is_empty())
			shelf_page = 0
			hud.archive(shelf_tab, shelf_page)
		"save":
			if not session.seat and session.state == session.State.LIVE:
				_save_game(true)
		"local":
			session.local(prefs.duration)
		"cpu":
			hud.computer()
		"cpu_start":
			_preferences()
			var bot = [-1, 1, [-1, 1].pick_random()][prefs.color]
			session.local(prefs.duration, bot, prefs.level)
		"hint":
			_hint()
		"online", "room_0":
			hud.network(false)
		"room_1":
			hud.network(true)
		"find":
			if session.lan.find():
				hud.browse(session.lan)
			else:
				hud.network(true, "방을 찾지 못했습니다. 호스트 IP를 입력하세요.")
		"create", "connect":
			_open(key == "create")
		"cancel_wait":
			var joining = session.seat == -1
			session.close()
			hud.network(joining)
		"copy_code":
			DisplayServer.clipboard_set(session.lan.code)
			hud.toast("방 코드를 복사했습니다.")
		"copy_ip":
			DisplayServer.clipboard_set(hud.room_ip)
			hud.toast("호스트 IP를 복사했습니다.")
		"next_theme", "prev_theme":
			prefs.finish = posmod(prefs.finish + (1 if key == "next_theme" else -1), 3)
			_preferences()
		"volume":
			prefs.muted = not prefs.muted
			_preferences()
		"fullscreen":
			prefs.fullscreen = not prefs.fullscreen
			DisplayServer.window_set_mode(
				DisplayServer.WINDOW_MODE_FULLSCREEN if prefs.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
			)
			_preferences()
		"menu":
			_open_menu()
		"back":
			_back()
		"resume":
			_resume()
		"settings", "guide":
			prior_dialog = hud.dialog
			if key == "settings":
				hud.options()
			else:
				hud.guide()
		"free", "front", "top", "close", "plus", "minus", "flip":
			_change_camera(key)
		"undo":
			if hud.replay_ply < 0:
				session.undo()
		"history", "history_close":
			_toggle_history()
		"history_menu":
			_resume()
			hud.timeline = true
			hud.refresh_game()
		"copy_moves":
			DisplayServer.clipboard_set(session.game.move_text())
			hud.toast("기보를 복사했습니다.")
		"zen":
			hud.set_hidden(not hud.hidden)
			if hud.hidden:
				hud.toast("Tab 키로 화면을 다시 표시합니다.")
		"restart", "resign", "leave", "exit", "draw":
			prior_dialog_on_prompt = hud.dialog
			if key == "draw" and session.offer != 0:
				if session.offer == session.seat:
					session.action("decline")
				else:
					session.action("draw")
				_resume()
			else:
				session.pause_local(true)
				hud.confirm(key)
		"yes_exit":
			_shutdown()
		"yes_leave", "home":
			if online.entered:
				online.exit()
			else:
				_home()
		"yes_restart":
			session.local(session.control, session.bot, session.bot_level)
		"yes_resign", "yes_draw", "accept", "decline":
			_resume()
			session.action("draw" if key == "accept" else key.trim_prefix("yes_"))
		"report":
			_show_report()
		"report_next":
			for step in report.grades.size():
				var target := (report.cursor + step + 1) % report.grades.size()
				if report.grades[target] >= 2:
					report.cursor = target
					report.manual = true
					break
			hud.update_report(report, coach.engine_name)
		"show_best":
			_inspect_best()
		"back_result":
			_back()
		"again":
			session.action("rematch")
		"review":
			_review(session.game.moves.size())
		"past":
			_review(maxi(hud.replay_ply - 1, 0))
		"future":
			_review(hud.replay_ply + 1)
		"present":
			_review(-1)
		_:
			var index := int(key.get_slice("_", 1))
			match key.get_slice("_", 0):
				"avatar":
					hud.draft_avatar = index
					hud.profile_view()
					return
				"medal":
					if index in profile.medals:
						hud.draft_title = index
						hud.profile_view()
					return
				"load":
					_load_game(index)
					return
				"shelf", "page":
					if key.begins_with("shelf"):
						shelf_tab = index
						shelf_page = 0
					else:
						shelf_page = index
					hud.archive(shelf_tab, shelf_page)
					return
				"focus":
					if report and index >= 0 and index < report.grades.size():
						report.cursor = index
						report.manual = true
						hud.update_report(report, coach.engine_name)
					return
				"near":
					if index < 0 or index >= session.lan.rooms.size():
						return
					var address: String = session.lan.rooms[index].ip
					session.lan.stop()
					hud.last_input = address
					_open(false, address, session.lan.rooms[index].code)
					return
				"figure":
					_catalog(index, gallery.side, gallery.diagram)
					return
				"stone":
					_catalog(gallery.kind, 1 if index == 0 else -1, gallery.diagram)
					return
				"ply":
					_review(index)
					return
				"promote":
					hud.dismiss()
					_submit(promote_dest, index)
					return
				"level":
					prefs.level = index + 1
					hud.computer()
					return
				"color":
					prefs.color = index
					hud.computer()
					return
				"audio":
					prefs.muted = index == 0
				"tab":
					hud.option_tab = index
					hud.options()
					return
				"skin", "army", "ambience":
					prefs[key.get_slice("_", 0)] = index
				"limit":
					prefs.duration = session.TIMES[index]
				"theme":
					prefs.finish = index
				"sfx", "music", "gfx", "motion", "auto", "fade":
					var setting = key.get_slice("_", 0)
					prefs["high" if setting == "gfx" else setting] = bool(index)
					if setting in ["music", "sfx"] and index:
						prefs.muted = false
				_:
					return
			_preferences()
			if hud.dialog == "cpu":
				hud.computer()
			elif hud.dialog == "host":
				hud.network(false)
			else:
				hud.options()


func _pixel(where: Vector2) -> Vector2:
	return render_cache.logical_to_pixel(where) if render_cache else where


func _input(event: InputEvent):
	hud.last_activity = Time.get_ticks_msec()
	if touch.handle(self, event):
		return
	if hud.scene_name == "battle" and not event is InputEventKey:
		war.pointer(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if _key(event):
			get_viewport().set_input_as_handled()
		return
	if hud.scene_name == "catalog":
		if event is InputEventMouseButton and not event.pressed:
			rotate_button = 0
		if event is InputEventMouseMotion and rotate_button:
			gallery.rotate(event.relative)
			get_viewport().set_input_as_handled()
		return
	if hud.scene_name != "game" or hud.dialog != "":
		return
	# Releasing off the board or over a UI element must still end a drag.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == rotate_button:
			rotate_button = 0
		if event.button_index == MOUSE_BUTTON_LEFT and pressing >= 0:
			if dragging:
				var j := studio.pick(_pixel(event.position), pressing)
				if _over_ui():
					j = -1
				if j in targets:
					_try_move(j)
				else:
					studio.snap(pressing)
					_show_targets()
				get_viewport().set_input_as_handled()
			elif pressed_selected:
				_select(-1)
			else:
				camera.follow(selected)
			pressing = -1
			pressed_selected = false
			dragging = false
	if event is InputEventMouseMotion:
		if rotate_button == MOUSE_BUTTON_RIGHT:
			camera.rotate(event.relative)
			hud.set_camera(camera.view_name)
			get_viewport().set_input_as_handled()
		elif rotate_button == MOUSE_BUTTON_MIDDLE:
			camera.pan(event.relative)
			get_viewport().set_input_as_handled()
		elif pressing >= 0 and event.position.distance_to(press_point) > 6. and session.can_move():
			dragging = true
		if dragging:
			studio.drag_piece(pressing, _pixel(event.position))
			_hover(studio.pick(_pixel(event.position), pressing))
		elif _over_ui() or rotate_button:
			_hover(-1)


func _over_ui():
	var node = get_viewport().gui_get_hovered_control()
	return node != null and node.mouse_filter != Control.MOUSE_FILTER_IGNORE


func _hover(i: int):
	if hover_index == i:
		return
	hover_index = i
	# On software drivers a full redraw per hovered square causes input lag.
	if not render_cache or dragging:
		studio.hover(i)
		if selected >= 0 and hint_move.is_empty() and not dragging:
			studio.trace(selected, i if i in targets else -1)
	var can_click = i >= 0 and (i in targets or session.game.b[i] * session.game.turn > 0)
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if can_click else Input.CURSOR_ARROW)


func _key(e: InputEventKey) -> bool:
	if hud.scene_name == "battle" and not hud.dialog and e.keycode not in [KEY_M, KEY_F11]:
		return war.key(e)
	if e.keycode == KEY_ESCAPE:
		if finale and not hud.dialog:
			_end_finale()
			hud.outcome()
		elif hud.dialog:
			_back()
		elif hud.scene_name == "title":
			_action("exit")
		elif hud.scene_name == "catalog":
			_home()
		elif hud.hidden:
			hud.set_hidden(false)
		elif hud.replay_ply >= 0:
			_review(-1)
		elif selected >= 0:
			_clear_pointer()
			_select(-1)
		else:
			_open_menu()
		return true
	if e.keycode == KEY_F11:
		_action("fullscreen")
		return true
	if hud.dialog != "":
		return false
	if e.keycode == KEY_M:
		_action("volume")
		return true
	if hud.scene_name == "catalog":
		if e.keycode in [KEY_LEFT, KEY_RIGHT]:
			_catalog(
				posmod(gallery.kind - 1 + (1 if e.keycode == KEY_RIGHT else -1), 6) + 1,
				gallery.side,
				gallery.diagram
			)
		elif e.keycode == KEY_SPACE:
			_action("diagram")
		return true
	if hud.scene_name != "game":
		return false
	match e.keycode:
		KEY_TAB:
			_action("zen")
		KEY_H:
			_action("history")
		KEY_I:
			_hint()
		KEY_V:
			_change_camera("front")
		KEY_C:
			_change_camera("close")
		KEY_T:
			_change_camera("top")
		KEY_R:
			_change_camera("free")
		KEY_F:
			_change_camera("flip")
		KEY_MINUS, KEY_KP_SUBTRACT:
			_change_camera("minus")
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			_change_camera("plus")
		KEY_Z:
			if e.ctrl_pressed or e.meta_pressed:
				_action("undo")
		KEY_LEFT:
			if hud.replay_ply >= 0:
				_action("past")
		KEY_RIGHT:
			if hud.replay_ply >= 0:
				_action("future")
		_:
			return false
	return true


func _unhandled_input(event: InputEvent):
	if touch.synthesized(event):
		return
	if hud.scene_name == "battle":
		war.input(event)
		return
	if hud.scene_name == "catalog" and event is InputEventMouseButton and event.pressed:
		if event.button_index in [1, 2] and not gallery.diagram:
			rotate_button = event.button_index
		elif event.button_index in [4, 5]:
			gallery.wheel(1. if event.button_index == 4 else -1.)
		return
	if hud.scene_name != "game" or hud.dialog != "":
		return
	if (
		event is InputEventMouseMotion
		and not dragging
		and not rotate_button
		and session.can_move()
		and hud.replay_ply < 0
	):
		_hover(studio.pick(_pixel(event.position)))
	if not (event is InputEventMouseButton and event.pressed):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if not dragging:
				camera.magnify(
					(1. if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.) * maxf(1., event.factor)
				)
		MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			if not dragging:
				rotate_button = event.button_index
		MOUSE_BUTTON_LEFT:
			if not session.can_move() or hud.replay_ply >= 0 or rotate_button:
				return
			studio.finish_motion()
			var i := studio.pick(_pixel(event.position))
			if i in targets:
				_try_move(i)
			elif i >= 0 and session.game.b[i] * session.game.turn > 0:
				pressed_selected = i == selected
				pressing = i
				press_point = event.position
				if not pressed_selected:
					_select(i)
			else:
				_select(-1)


func _cancel_search():
	coach.cancel()
	hint_move = ""
	thinking_stamp = -1
	next_ai_time = Time.get_ticks_msec() + (420 if prefs.motion else 40)


func _active_board() -> bool:
	return (
		session.state == session.State.LIVE
		and not session.paused
		and hud.dialog == ""
		and hud.replay_ply < 0
		and hud.scene_name == "game"
	)


func _hint():
	if not _active_board() or session.seat or not session.can_move():
		return
	_clear_pointer()
	if session.puzzle:
		session.puzzle.hints += 1
		_coach_reply("hint", session.game.records.size(), session.puzzle.line[session.puzzle.step], 0)
		hud.refresh_game()
	else:
		coach.request(session.game, "hint", session.game.records.size())


func _coach_reply(kind: String, ply: int, code: String, score: int):
	if kind == "analysis":
		if not report or hud.dialog != "report" or session.state != session.State.FINISHED:
			return
		if report.accept(session.game, ply, code, score):
			hud.update_report(report, coach.engine_name)
			if not report.complete():
				coach.request(session.game, "analysis", ply + 1)
		return
	if ply != session.game.records.size() or session.seat:
		return
	if kind == "turn":
		thinking_stamp = -1
		if _active_board() and not session.computer_move(code):
			next_ai_time = Time.get_ticks_msec() + 500
		return
	if kind == "hint" and _active_board() and session.can_move():
		var move = session.game.parse_move(code)
		if move.is_empty():
			return
		_select(move[0])
		hint_move = code
		studio.trace(move[0], move[1], true)
		hud.toast(
			(
				"추천 수     "
				+ code.left(2)
				+ "  →  "
				+ code.substr(2, 2)
				+ ("  = " + code.right(1).to_upper() if code.length() == 5 else "")
			)
		)


func _shutdown():
	if shutting_down:
		return
	shutting_down = true
	if session.state == session.State.LIVE:
		_save_game()
	if online.entered:
		online.exit("quit")
		var deadline := Time.get_ticks_msec() + 1300
		while online.entered and Time.get_ticks_msec() < deadline:
			await get_tree().process_frame
	session.close()
	sound.stop_all()
	get_tree().quit()


func _notification(what):
	if what == NOTIFICATION_WM_CLOSE_REQUEST and is_node_ready():
		_shutdown()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_node_ready():
		touch.reset()
		if hud.scene_name == "battle":
			war._clear_pointer()
		else:
			_clear_pointer()
