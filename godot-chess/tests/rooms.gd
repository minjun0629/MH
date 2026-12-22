extends SceneTree
## Two complete game scenes and HUDs, each with a separate multiplayer branch.
## Search is deliberately confined to loopback for this integration test.
const APP = preload("res://main.tscn")
var failed := 0
var count := 0
var white
var black


func _initialize():
	run.call_deferred()


func make_player(label_text: String):
	var view = SubViewport.new()
	view.name = label_text
	view.size = Vector2i(1600, 900)
	view.own_world_3d = true
	root.add_child(view)
	set_multiplayer(SceneMultiplayer.new(), view.get_path())
	var m = APP.instantiate()
	view.add_child(m)
	m.prefs.motion = false
	m.prefs.duration = 300
	m._preferences(false)
	return m


func verify(ok: bool, desc: String):
	count += 1
	if ok:
		return
	failed += 1
	push_error(desc)


func click(m, key: String):
	var btn = m.hud.controls.get(key)
	var usable = is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled
	verify(usable, "Button usable: " + key)
	if usable:
		btn.pressed.emit()


func until(test: Callable, desc: String):
	var deadline = Time.get_ticks_msec() + 4000
	while not test.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	verify(test.call(), desc)


func run():
	white = make_player("Host")
	black = make_player("Guest")
	white.profile.nickname = "은하"
	black.profile.nickname = "별빛"
	black.profile.avatar = 3
	for app in [white, black]:
		app.session.identity = app.profile.public_card()
	await process_frame
	click(white, "classic")
	click(black, "classic")
	click(white, "online")
	click(white, "create")
	verify(white.hud.dialog == "waiting", "Host sees waiting room")
	click(black, "online")
	click(black, "room_1")
	black.session.lan.find("127.0.0.1")
	black.hud.browse(black.session.lan)
	await until(func(): return is_instance_valid(black.hud.controls.get("near_0")), "Found room button")
	click(black, "near_0")
	await until(func(): return black.hud.scene_name == "game", "Join from room list")
	if failed:
		quit(1)
		return
	verify(white.hud.seat == 1 and black.hud.seat == -1 and black.camera.side == -1, "Seat and perspective")
	verify(
		(
			white.session.players[-1].name == "별빛"
			and white.session.players[-1].avatar == 3
			and black.session.players[1].name == "은하"
		),
		"Public identity exchanged"
	)
	verify(black.session.seconds == 300 and white.session.seconds == 300, "Host controls both timers")
	click(white, "menu")
	verify(not white.session.paused, "Online clock runs in the menu")
	click(white, "resume")
	await process_frame
	white._select(12)
	white._try_move(28)
	await until(func(): return black.studio.pieces.has(28), "Black sees e4")
	black._select(52)
	black._try_move(36)
	await until(func(): return white.studio.pieces.has(36), "White sees e5")
	verify(white.session.game.key() == black.session.game.key(), "Positions match")
	click(white, "draw")
	click(white, "yes_draw")
	await until(func(): return black.session.offer == 1, "Draw invitation")
	click(black, "decline")
	await until(func(): return white.session.offer == 0, "Offer declined")
	click(black, "menu")
	click(black, "draw_menu")
	click(black, "yes_draw")
	await until(func(): return white.session.offer == -1, "Draw offered via menu")
	click(white, "accept")
	await until(func(): return black.hud.dialog == "result", "Both see result")
	click(white, "again")
	await until(func(): return black.session.rematch == 1, "Rematch requested")
	click(black, "again")
	await until(func(): return black.hud.dialog == "" and white.hud.dialog == "", "Rematch started")
	click(white, "menu")
	click(white, "leave")
	click(white, "yes_leave")
	await until(func(): return black.hud.dialog == "lost", "Host left")
	click(black, "home")
	click(white, "online")
	click(white, "create")
	click(black, "online")
	click(black, "room_1")
	black.hud.ip_entry.text = "127.0.0.1"
	click(black, "connect")
	await until(func(): return black.hud.scene_name == "game", "Direct IP join")
	verify(white.hud.scene_name == "game", "Host starts direct game")
	black._home()
	await until(func(): return white.hud.dialog == "lost", "Guest left")
	white._home()
	black.session.lan.search_address = "127.0.0.1"
	click(white, "online")
	click(white, "create")
	var code = white.session.lan.code
	verify(white.session.Rooms.valid_code(code), "Host has a six digit code")
	click(black, "online")
	click(black, "room_1")
	black.hud.ip_entry.text = "%06d" % ((int(code) + 1) % 1000000)
	click(black, "connect")
	await until(
		func(): return black.hud.dialog == "join" and black.hud.dialog_error != "", "Reject unknown room code"
	)
	verify(white.hud.dialog == "waiting", "Host unaffected by a mistyped code")
	black.hud.ip_entry.text = code.left(3) + " " + code.right(3)
	click(black, "connect")
	await until(func(): return black.hud.scene_name == "game", "Join by six digits only")
	verify(white.hud.scene_name == "game", "Code matched the waiting host")
	black._home()
	await until(func(): return white.hud.dialog == "lost", "Clean up code room")
	white._home()
	print("Rooms: ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
