extends "res://tests/rooms.gd"
## Three independent running games. Start with LAN discovery and a real code,
## then repeat via the dedicated-server path, including a ranked chess game.
const Hub = preload("res://net/hub.gd")
var viewer
var server := Hub.new()


func wait_until(condition: Callable, what: String):
	await until(condition, what)
	if failed:
		for m in [white, black, viewer]:
			print(
				m.name, " ", m.hud.scene_name, " ", m.hud.dialog, " ", m.online.ui.message, " ", m.online.notice
			)
		quit(1)
		await process_frame


func join_war(app, code: String, watch := false):
	click(app, "war_friends")
	click(app, "net_tab_2" if watch else "net_tab_1")
	app.online.ui.entry.text = "3333"
	click(app, "net_go")
	verify(app.hud.dialog == "net_menu" and app.online.ui.message != "", "Reject incomplete code")
	app.online.ui.entry.text = code.left(3) + " " + code.right(3)
	click(app, "net_go")
	await wait_until(func(): return app.hud.scene_name == "battle", "join " + code)


func run():
	white = make_player("South")
	black = make_player("North")
	viewer = make_player("Guest")
	white.profile.nickname = "보리"
	black.profile.nickname = "라떼"
	for m in [white, black, viewer]:
		m.online.lan.search_address = "127.0.0.1"
	await process_frame
	click(white, "war_friends")
	click(white, "net_map_2")
	click(white, "net_go")
	await wait_until(func(): return white.hud.dialog == "net_wait", "waiting with six digit code")
	var code: String = white.online.link.active.code
	white._redraw()
	verify(white.hud.dialog == "net_wait" and white.online.link.active.code == code, "resize keeps room")
	await join_war(black, code)
	await wait_until(func(): return white.hud.scene_name == "battle", "both see stage")
	var a = white.war
	var b = black.war
	verify(b.model.side == -1 and black.camera.side == -1 and b.model.stage == 2, "perspective and map")
	verify(a.model.players[-1].name == "라떼" and b.model.players[1].name == "보리", "names")
	verify(not b.command(67, 58), "wrong side blocked")
	verify(a.command(13, 22), "host move")
	verify(a.model.game.b[22] == 0, "no prediction before authority")
	await wait_until(func(): return b.model.game.b[22] == 1, "opponent sees move")
	await join_war(viewer, code, true)
	await wait_until(func(): return b.model.watch_count == 1, "watch count")
	verify(viewer.war.model.side == 2 and viewer.war.model.game.b[22] == 1, "spectate mid-game")
	verify(!viewer.war.command(67, 58) and not a.model.can_undo(), "read only")
	verify(b.command(67, 58), "turn two")
	await wait_until(
		func(): return viewer.war.model.game.b[58] == -1 and not black.online.link.sent, "watch reply"
	)
	click(black, "war_pass")
	await wait_until(func(): return a.model.game.turn == 1, "passed")
	black.online.link.ws.close()
	await wait_until(
		func(): return not white.online.notice.is_empty() and black.online.link.returning, "lost banner"
	)
	await wait_until(
		func(): return not black.online.link.returning and white.online.notice.is_empty(), "reconnected"
	)
	verify(a.model.game.b == b.model.game.b and a.model.game.ap == 2, "replay applied once")
	click(black, "menu")
	click(black, "war_surrender")
	click(black, "war_yes_surrender")
	await wait_until(
		func(): return white.hud.dialog == "war_result" and viewer.hud.dialog == "war_result", "live result"
	)
	verify(a.model.game.winner == 1 and not a.model.latest.is_empty(), "record finished match")
	click(white, "war_again")
	await wait_until(func(): return b.model.rematch == 1, "rematch offered")
	click(black, "war_again")
	await wait_until(
		func(): return b.model.game.result == "" and a.model.game.logbook.is_empty(), "rematch live"
	)
	click(viewer, "war_leave")
	await wait_until(
		func(): return a.model.watch_count == 0 and viewer.hud.scene_name == "title", "spectator left"
	)
	click(black, "menu")
	click(black, "war_leave")
	verify(black.hud.dialog == "war_confirm_quit", "confirm abandoning live room")
	click(black, "war_yes_quit")
	await wait_until(
		func(): return white.hud.dialog == "war_result" and black.hud.scene_name == "title", "forfeit"
	)
	verify(white.hud.controls.war_again.disabled, "rematch unavailable")
	click(white, "war_leave")
	await wait_until(
		func(): return not white.online.hosting and white.hud.scene_name == "title", "room fully closed"
	)
	click(white, "war_friends")
	click(white, "net_go")
	await wait_until(func(): return white.hud.dialog == "net_wait", "can open second room")
	click(white, "net_cancel")
	await wait_until(func(): return white.hud.dialog == "net_menu", "cancel")
	click(white, "net_tab_3")
	click(white, "net_go")
	await wait_until(func(): return white.hud.dialog == "net_wait", "quick host")
	click(black, "war_friends")
	click(black, "net_tab_3")
	click(black, "net_map_2")
	click(black, "net_go")
	await wait_until(
		func(): return white.hud.scene_name == "battle" and black.hud.scene_name == "battle", "LAN quick match"
	)
	verify(not white.war.model.ranked and not black.war.model.ranked, "no local rank inflation")
	click(white, "menu")
	click(white, "war_leave")
	click(white, "war_yes_quit")
	await wait_until(
		func(): return white.hud.scene_name == "title" and black.hud.dialog == "war_result", "host departure"
	)
	click(black, "war_leave")
	await wait_until(func(): return black.hud.scene_name == "title", "leave closed room")
	verify(server.start(24858, "127.0.0.1") == OK, "dedicated listener")
	root.add_child(server)
	for player in [white, black, viewer]:
		click(player, "classic")
		click(player, "online")
		click(player, "net_classic")
		click(player, "net_settings")
		player.online.ui.entry.text = "ws://127.0.0.1:24858"
		player.online.ui.entry.text_changed.emit(player.online.ui.entry.text)
		click(player, "net_server")
		click(player, "net_tab_3")
		click(player, "net_time_5")
	click(white, "net_go")
	await wait_until(func(): return white.hud.dialog == "net_wait", "quick queue")
	click(black, "net_go")
	await wait_until(
		func(): return black.hud.scene_name == "game" and white.hud.scene_name == "game", "ranked matched"
	)
	verify(
		white.session.ranked and black.session.seconds == 300 and black.session.control == 303, "ranked clocks"
	)
	white._select(12)
	white._try_move(28)
	await wait_until(func(): return black.session.game.b[28] == 1, "remote e4")
	click(viewer, "net_tab_2")
	viewer.online.ui.entry.text = white.session.join_code
	click(viewer, "net_go")
	await wait_until(func(): return viewer.hud.scene_name == "game", "chess spectator")
	verify(viewer.session.seat == 2 and not viewer.session.can_move(), "no spectator moves")
	black._select(52)
	black._try_move(36)
	await wait_until(
		func(): return white.session.game.b[36] == -1 and viewer.session.game.b[36] == -1, "remote e5"
	)
	verify(black.session.game.key() == white.session.game.key(), "chess in sync")
	click(white, "draw")
	click(white, "yes_draw")
	await wait_until(func(): return black.session.offer == 1, "draw request")
	click(black, "decline")
	await wait_until(func(): return white.session.offer == 0, "declined")
	# On a desktop client the reconnection welcome already contains the
	# completed game's rating. Receiving its result must not count it twice.
	var client = white.online.link
	client.path = "user://test-reconnect-%d.json" % Time.get_ticks_usec()
	client.credentials[client.url] = client.hello.token
	client.ws.close()
	await wait_until(func(): return client.returning and black.online.notice != "", "ranked disconnect")
	client.next_attempt = Time.get_ticks_msec() + 10000
	click(black, "menu")
	click(black, "resign")
	click(black, "yes_resign")
	await wait_until(func(): return black.hud.dialog == "result", "match ended during reconnect")
	client.next_attempt = 0
	await wait_until(
		func():
			return (
				black.hud.dialog == "result" and white.hud.dialog == "result" and viewer.hud.dialog == "result"
			),
		"ranked result"
	)
	verify(
		white.profile.rating == 1216 and black.profile.rating == 1184 and viewer.profile.rating == 1200,
		"ratings"
	)
	verify(white.profile.rated == 1 and black.profile.rated == 1, "ranked count")
	for player in [viewer, white, black]:
		click(player, "home")
		await wait_until(func(): return player.hud.scene_name == "title", "return to menu")
	click(white, "online")
	click(white, "net_classic")
	click(white, "net_ranks")
	await wait_until(func(): return white.hud.dialog == "net_ranking", "ranking")
	verify(white.online.ui.table.size() == 2 and white.online.ui.table[0].name == "보리", "top player")
	server.stop()
	print("Room UI ", count - failed, " passed, ", failed, " failed")
	quit(int(failed > 0))
