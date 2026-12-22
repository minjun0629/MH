extends SceneTree
## Exercise the real WebSocket path, including disconnects and stale commands.
const Hub = preload("res://net/hub.gd")
const Link = preload("res://net/link.gd")
const Board = preload("res://battle/board.gd")
const Rooms = preload("res://scripts/rooms.gd")
const PORT = 24852
const URL = "ws://127.0.0.1:24852"
var hub := Hub.new()
var white := Link.new()
var black := Link.new()
var viewer := Link.new()
var count := 0
var failed := 0
var rejects := 0
var errors := []
var leaders := []


func _initialize():
	run.call_deferred()


func verify(ok: bool, detail: String):
	count += 1
	if not ok:
		failed += 1
		push_error("Hub: " + detail)


func until(test: Callable, detail: String):
	var expiry = Time.get_ticks_msec() + 4500
	while not test.call() and Time.get_ticks_msec() < expiry:
		await process_frame
	verify(test.call(), detail)
	if failed:
		print("Failures ", errors)
		quit(1)
		await process_frame


func connect_to(peer: Link, op: String, code := "", kind := "war", map := 0, token := ""):
	var card = {"name": "민준" if peer == white else "보라", "rating": 3900}
	var request = {"op": op, "kind": kind, "map": map, "code": code}
	verify(peer.begin(URL, card, request, "", token) == OK, op)


func run():
	for server in [hub, white, black, viewer]:
		root.add_child(server)
	for c in [white, black, viewer]:
		c.rejected.connect(func(_n): rejects += 1)
		c.failure.connect(func(n): errors.append(n))
		c.leaders.connect(func(rows): leaders = rows)
	verify(hub.start(PORT, "127.0.0.1") == OK, "listen")
	for link in [URL, "ws://192.168.0.4:24682", "wss://example.org/aurum"]:
		verify(Link.valid_url(link), link)
	for link in [
		"ws://example.org",
		"ws://",
		"ws://localhost:0",
		"http://127.0.0.1",
		"wss://me@host",
		"ws://127.0.0.1:200000",
		"ws://127.0.0.1.bad"
	]:
		verify(not Link.valid_url(link), link)
	connect_to(white, "open")
	await until(func(): return white.active.get("phase") == "wait", "waiting")
	var code: String = white.active.code
	verify(Rooms.valid_code(code) and white.active.white.rating == 1200, "code, rating authority")
	connect_to(black, "join", "000000" if code != "000000" else "000001")
	await until(func(): return errors.size() == 1, "unknown room refused")
	errors.clear()
	connect_to(black, "join", code)
	await until(func(): return white.active.phase == "live" and black.active.get("side") == -1, "seated")
	verify(white.active.black.name == "보라" and black.active.white.name == "민준", "profile")
	verify(black.play([67, 58, 0]), "wrong side submitted")
	await until(func(): return rejects == 1 and not black.sent, "turn validated")
	verify(white.play([13, 22, 0]) and not white.play([13, 22, 0]), "single submission")
	await until(func(): return black.active.line.size() == 1, "first move")
	connect_to(viewer, "watch", code)
	await until(func(): return viewer.active.get("side") == 2 and white.active.watch == 1, "watch live")
	verify(not viewer.play([-1, -1, 0]), "read-only viewer")
	verify(viewer.event("resign"), "try spectator resignation")
	await until(func(): return rejects == 2, "server rejects viewer")
	verify(black.play([67, 58, 0]), "reply")
	await until(
		func(): return viewer.active.line.size() == 2 and white.active.line.size() == 2, "spectator current"
	)
	verify(Board.replay(0, viewer.active.line).b == hub.rooms[code].game.b, "snapshot replay")
	var token: String = black.hello.token
	black.ws.close()
	await until(func(): return white.active.missing == -1 and black.returning, "disconnect grace")
	verify(not white.play([0, 9, 0]), "suspended")
	await until(
		func(): return black.authenticated and not black.returning and white.active.missing == 0, "auto rejoin"
	)
	verify(black.hello.token == token and black.active.line.size() == 2, "same identity")
	black.event("resign")
	await until(func(): return white.active.phase == "end" and viewer.active.phase == "end", "all see result")
	verify(white.active.winner == 1 and hub.ranks.is_empty(), "friendly result")
	white.event("again")
	await until(func(): return black.active.again == 1, "rematch request")
	black.event("again")
	await until(
		func(): return white.active.round == 2 and black.active.round == 2 and viewer.active.round == 2,
		"rematch"
	)
	verify(white.active.line.is_empty() and white.active.phase == "live", "reset")
	white._send({"op": "action", "n": 0, "round": 1, "move": [13, 22, 0]})
	await until(func(): return rejects == 3, "stale action")
	black.leave()
	viewer.leave()
	await until(
		func(): return white.active.phase == "end" and not black.wanted and not viewer.wanted, "departure"
	)
	verify(not white.active.can_again, "cannot replay offline opponent")
	white.leave()
	await until(func(): return not white.wanted and hub.playing.is_empty(), "released seats")
	connect_to(white, "quick", "", "chess", 182)
	await until(func(): return white.active.get("ranked", false), "ranked queue")
	connect_to(black, "quick", "", "chess", 182)
	await until(func(): return black.active.get("side") == -1 and white.active.phase == "live", "match")
	verify(white.active.map == 182, "3+2")
	var n := 0
	for step in ["f2f3", "e7e5", "g2g4", "d8h4"]:
		var mover = white if n % 2 == 0 else black
		verify(mover.play(step), "chess move " + step)
		n += 1
		await until(
			func(): return black.active.line.size() == n and white.active.line.size() == n, "sync " + step
		)
	verify(white.active.phase == "end" and white.active.winner == -1, "mate")
	verify(white.active.clock[0] < 0 and black.active.clock[1] < 0, "increments")
	verify(white.active.delta == -16 and black.active.delta == 16, "rating")
	verify(white.active.get("played") == 1 and black.active.get("played") == 1, "authoritative count")
	white.event("sync")
	white.event("leaders")
	await until(func(): return leaders.size() == 2, "leaders")
	verify(leaders[0].elo == 1216 and leaders[1].elo == 1184 and leaders[0].played == 1, "rate only once")
	white.leave()
	black.leave()
	await until(func(): return hub.playing.is_empty() and not black.wanted and not white.wanted, "closed")
	verify(errors.is_empty(), "no unexpected errors")
	hub.stop()
	verify(hub.start(PORT, "127.0.0.1", "", true) == OK, "embedded")
	connect_to(black, "open")
	await until(func(): return errors.size() == 1, "cannot open on another host")
	connect_to(white, "open", "", "war", 2, hub.host_key)
	await until(func(): return white.active.get("map") == 2, "local open")
	connect_to(black, "join", white.active.code)
	await until(func(): return black.active.get("phase") == "live", "local join")
	black.ws.close()
	await until(func(): return white.active.missing == -1, "other dropped")
	hub.rooms[white.active.code].disconnected[-1] = Time.get_ticks_msec() - 1
	await until(func(): return white.active.phase == "end", "reconnect timeout")
	verify(white.active.winner == 1 and not white.active.can_again, "forfeit")
	black.close()
	white.close()
	hub.stop()
	print("WebSocket checks ", count, " passed with ", failed, " failures")
	quit(int(failed > 0))
