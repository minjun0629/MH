extends SceneTree
const Coach = preload("res://scripts/coach.gd")
const Rules = preload("res://rules.gd")
var engine := Coach.new()
var pos := Rules.new()
var response: Array = []
var frames := 0
var errors := 0
var calls := 0


func _initialize():
	run.call_deferred()


func check(condition: bool, reason: String):
	calls += 1
	if not condition:
		push_error(reason)
		errors += 1


func evaluate(kind: String, level: int):
	response.clear()
	engine.request(pos, kind, pos.records.size(), level)
	var end = Time.get_ticks_msec() + 9500
	while response.is_empty() and Time.get_ticks_msec() < end:
		await process_frame
		frames += 1
	check(not response.is_empty(), "Timeout")
	if response.is_empty():
		return ""
	check(response[0] == kind and response[1] == pos.records.size(), "Context")
	check(not pos.parse_move(response[2]).is_empty(), "Legal move " + response[2])
	return response[2]


func run():
	root.add_child(engine)
	engine.answered.connect(func(a, b, c, d): response = [a, b, c, d])
	for bad in ["", "e4", "E2E4", "e2e4q", "a2a9", "z5z6", "d2d6", "e2e4\nquit"]:
		check(pos.parse_move(bad).is_empty(), "Reject malformed move " + bad)
	for level in range(1, 11):
		var code = await evaluate("turn", level)
		check(pos.play_uci(code), "Level %d moves" % level)
		check(pos.uci(level - 1) == code, "Round trip UCI")
	check(frames > 10, "Non-blocking search")
	if OS.get_name() in ["Linux", "Windows"] and Engine.get_architecture_name() == "x86_64":
		check("Stockfish" in engine.engine_name and not engine.disabled, "Bundled UCI process")
		print("Engine ", engine.engine_name)
	pos = Rules.new()
	for code in ["f2f3", "e7e5", "g2g4"]:
		check(pos.play_uci(code), code)
	engine.request(pos, "turn", 3, 10)
	await process_frame
	var mate = await evaluate("hint", 10)
	if not engine.disabled:
		check(mate == "d8h4", "Find mate in one")
		check(response[3] < -9900, "Scores are from White's perspective")
	engine.force_native = true
	await evaluate("turn", 1)
	print("Engine checks ", calls - errors, " passed, ", errors, " failed")
	quit(1 if errors else 0)
