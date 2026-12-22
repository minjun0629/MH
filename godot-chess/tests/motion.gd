extends SceneTree
## Run the actual tweens. Fast-mode rules tests alone cannot exercise delayed
## hit callbacks, travel, flinches, cast audio, promotion and effect cleanup.
const Board = preload("res://battle/board.gd")
const Duel = preload("res://battle/duel.gd")
var app
var battle
var count := 0
var failed := 0
var strikes := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	count += 1
	if not ok:
		failed += 1
		push_error(label)


func stage(units: Dictionary):
	var g := Board.new()
	g.b.fill(0)
	g.hp.fill(0)
	g.ap = 2
	g.mana[1] = 5
	units.merge({4: 6, 76: -6})
	for p in units:
		g.b[p] = units[p]
		g.hp[p] = Board.LIFE[absi(g.b[p])]
	battle.model.game = g
	battle._reset_scene()
	return g


func cast(src: int, target: int, skill := true):
	var hits := strikes
	check(battle.command(src, target, skill), "Legal command %d %d" % [src, target])
	check(battle.busy, "Lock input while moving")
	# Simulate a long frame between order acceptance and the engine's first
	# tween tick. Time elapsed alone cannot guarantee a completed impact.
	battle.process(.91)
	check(battle.busy, "Stall before impact keeps the board locked")
	var deadline := Time.get_ticks_msec() + 2800
	while battle.busy and Time.get_ticks_msec() < deadline:
		await process_frame
	check(not battle.busy and strikes == hits + 1, "One impact")
	check(app.studio.animations.is_empty(), "Travel and promotion ended before unlock")
	var g = battle.model.game
	for i in 81:
		check(app.studio.pieces.has(i) == bool(g.b[i]), "Correct occupant %d" % i)
		if g.b[i]:
			var unit = app.studio.pieces[i]
			check(unit.get_meta("code") == g.b[i], "Updated model")
			check(unit.position.distance_to(app.studio.square(i)) < .115, "Landed on tile")


func run():
	app = load("res://main.tscn").instantiate()
	root.add_child(app)
	battle = app.war
	app.prefs.motion = true
	app.prefs.auto = false
	app.sound.prepare()
	app.sound.available = true
	app._preferences(false)
	check(app.sound.march.stream.loop and app.sound.theme.stream.loop, "Both music loops")
	for key in app.sound.SPELLS.slice(1):
		check(app.sound.cues[key].get_length() > 1., "Valid sound " + key)
	battle.model.seen_rules = true
	battle.model.begin(0, Duel.Mode.HOTSEAT, 1)
	battle.enter()
	battle.fx.struck.connect(func(_e): strikes += 1)
	var board = stage({13: 1, 31: -2})
	await cast(13, 31)
	check(board.hp[31] == 2, "Charge")
	board = stage({40: 2, 42: -1, 33: -3})
	await cast(40, 41)
	check(board.hp[42] == 1 and board.hp[33] == 1, "Leap")
	board = stage({13: 3, 5: 1})
	board.hp[4] = 2
	await cast(13, 4)
	check(board.hp[4] == 5, "Recovery")
	await cast(4, 4)
	check(board.armor[5] == 2, "Guard")
	board = stage({37: 4, 41: -4, 32: 5, 42: -3})
	await cast(37, 41)
	check(board.hp[41] == 1, "Artillery")
	board.mana[1] = 5
	await cast(32, 41)
	check(not board.b[41] and board.hp[42] == 2, "Meteor")
	board = stage({66: 1})
	app.camera.close_up(66)
	await cast(66, 75, false)
	check(board.b[75] == 5, "Promotion")
	var focus: Vector3 = app.studio.square(75) + Vector3.UP * app.studio.unit_size * app.studio.HEIGHTS[5] * .47
	check(app.camera.focus_target.is_equal_approx(focus), "Close-up follows promoted unit")
	app.camera.reset("free")
	board = stage({0: 4, 3: -1})
	board.hp[3] = 1
	await cast(0, 3, false)
	check(board.b[3] == 4, "Capture")
	await create_timer(1.).timeout
	check(
		battle.fx.layer.get_child_count() == 0 and battle.screen.feedback.get_child_count() == 0,
		"Effects retired"
	)
	# Leaving during the projectile must not mutate the next board.
	stage({37: 4, 41: -4})
	check(battle.command(37, 41, true), "Start interrupted cast")
	await process_frame
	app._action("classic")
	await create_timer(1.).timeout
	check(not app.studio.tactical and app.studio.pieces[13].get_meta("code") == 2, "Classic restored")
	check(app.sound.blend == 0. and app.sound.theme.volume_db > app.sound.march.volume_db, "Music crossfade")
	app.sound.stop_all()
	app.queue_free()
	await create_timer(.36).timeout
	print("Motion ", count - failed, " passed, ", failed, " failed")
	quit(int(failed > 0))
