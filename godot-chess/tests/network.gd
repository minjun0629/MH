extends SceneTree
## Two separate SceneMultiplayer roots, an actual UDP socket and RPC routing.
const Session = preload("res://scripts/session.gd")
var count := 0
var failed := 0
var host
var guest


func _initialize():
	run.call_deferred()


func side(label_text):
	var branch := Node.new()
	branch.name = label_text
	root.add_child(branch)
	set_multiplayer(SceneMultiplayer.new(), branch.get_path())
	var player := Session.new()
	player.name = "Session"
	branch.add_child(player)
	return player


func verify(ok: bool, what: String):
	count += 1
	if ok:
		return
	failed += 1
	push_error("network: " + what)


func until(test: Callable, desc: String):
	var deadline = Time.get_ticks_msec() + 4000
	while not test.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	verify(test.call(), desc)


func same():
	verify(host.game.key() == guest.game.key(), "position")
	verify(host.game.notation == guest.game.notation, "notation")
	verify(host.game.result == guest.game.result, "result")
	verify(host.game.taken == guest.game.taken, "captures")
	verify(host.state == guest.state, "phase")


func run():
	host = side("White")
	guest = side("Black")
	verify(host.open_room(1, "", 303) == OK, "listen on UDP 24680")
	verify(guest.lan.find("127.0.0.1"), "open a local discovery socket")
	await until(
		func():
			guest.lan.update()
			return not guest.lan.rooms.is_empty(),
		"hear the host in loopback"
	)
	if guest.lan.rooms.is_empty():
		quit(1)
		return
	var room = guest.lan.rooms[0]
	verify(room.ip == "127.0.0.1" and room.seconds == 303, "only host IP and time control are advertised")
	verify(guest.open_room(-1, room.ip, 0) == OK, "connect")
	await until(func(): return guest.state == Session.State.LIVE, "handshake")
	if failed:
		quit(1)
		return
	same()
	verify(not guest.lan.socket and not host.lan.socket, "stop discovery during the game")
	verify(host.seconds == 300 and guest.seconds == 300, "host time control")
	verify(host.control == 303 and guest.control == 303, "Same increment")
	verify(not guest.submit(52, 36), "black waits")
	verify(not host.submit(12, 44), "pawn cannot jump four squares")
	var line = [[12, 28], [52, 36], [6, 21], [57, 42], [5, 33], [48, 40], [33, 42], [51, 42], [4, 6], [62, 45]]
	var ply = 0
	for move in line:
		var player = host if ply % 2 == 0 else guest
		verify(player.submit(move[0], move[1]), "send " + str(move))
		ply += 1
		await until(
			func(): return host.game.moves.size() == ply and guest.game.moves.size() == ply,
			"commit " + str(move)
		)
		same()
		var moved = -host.game.turn
		verify(
			is_equal_approx(host.elapsed[moved] + 3., host.before_moves.back()[moved]),
			"Earn exactly one increment"
		)
		verify(absf(guest.elapsed[moved] - host.elapsed[moved]) < .001, "Bonus replicated")
	verify(guest.game.notation[8] == "O-O", "castling")
	guest.action("draw")
	await until(func(): return host.offer == -1 and guest.offer == -1, "black offers")
	host.action("decline")
	await until(func(): return guest.offer == 0, "white declines")
	host.action("draw")
	await until(func(): return guest.offer == 1, "white offers")
	guest.action("draw")
	await until(func(): return guest.state == Session.State.FINISHED, "draw accepted")
	same()
	verify(guest.game.result == "무승부 · 합의", "agreed draw")
	guest.action("rematch")
	await until(func(): return host.rematch == -1, "rematch request")
	host.action("rematch")
	await until(func(): return guest.state == Session.State.LIVE, "rematch starts")
	same()
	verify(host.game.moves.is_empty(), "fresh board")
	verify(host.control == 303 and guest.control == 303, "Rematch keeps pace")
	guest.action("resign")
	await until(func(): return guest.state == Session.State.FINISHED, "guest resigns")
	same()
	verify(host.game.winner == 1, "resignation outcome")
	host.action("rematch")
	await until(func(): return guest.rematch == 1, "host requests")
	guest.action("rematch")
	await until(func(): return guest.state == Session.State.LIVE, "second rematch")
	# A stale move from game one must be ignored.
	guest._propose.rpc_id(1, 1, 0, 52, 36, 5)
	host.last_tick -= 301000
	await until(func(): return guest.state == Session.State.FINISHED, "clock synchronized")
	same()
	verify(guest.game.winner == -1, "time loss")
	host.action("rematch")
	await until(func(): return guest.rematch == 1, "third challenge")
	guest.action("rematch")
	await until(func(): return guest.state == Session.State.LIVE, "third rematch")
	guest.close()
	await until(func(): return host.state == Session.State.LOST, "guest leaves the room")
	host.close()
	verify(host.open_room(1, "", 0) == OK, "new room on the same port")
	verify(guest.open_room(-1, "127.0.0.1", 0) == OK, "reconnect")
	await until(func(): return guest.state == Session.State.LIVE, "new game after leaving")
	host.close()
	await until(func(): return guest.state == Session.State.LOST, "host leaves the room")
	guest.close()
	host.local(182)
	verify(host.time_label(1) == "03:00", "Three minute base")
	host.last_tick -= 5000
	verify(not host.submit(12, 44) and host.elapsed[1] >= 5., "No bonus on illegal moves")
	verify(host.submit(12, 28) and host.time_label(1) == "02:57", "Two seconds increment")
	host.undo()
	verify(host.time_label(1) == "02:55", "Undo removes bonus")
	host.local(60)
	host.last_tick -= 61000
	verify(not host.submit(12, 28) and host.game.winner == -1, "Time loss before late submission")
	print("Network: ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
