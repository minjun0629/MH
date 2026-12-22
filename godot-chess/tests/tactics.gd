extends SceneTree
const Board = preload("res://battle/board.gd")
const Bot = preload("res://battle/tactician.gd")
var count := 0
var failed := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, desc: String):
	count += 1
	if not ok:
		failed += 1
		if failed < 8:
			push_error(desc)


func state():
	var b = Board.new(0)
	b.b.fill(0)
	b.hp.fill(0)
	b.ap = 2
	b.mana[1] = 5
	place(b, 4, 6)
	place(b, 76, -6)
	return b


func place(game, p: int, id: int):
	game.b[p] = id
	game.hp[p] = Board.LIFE[absi(id)]


func run():
	var g = Board.new()
	check(g.ap == 1 and not g.apply(80, 79), "Initiative")
	check(not g.apply(-2, 44) and not g.apply(4, -40) and not g.apply(88, 1), "Invalid command")
	check(g.apply(13, 22) and g.turn == -1 and g.ap == 2, "First turn handicap")
	check(g.apply(67, 58) and not g.apply(58, 49), "A unit can only act once")
	check(g.apply(-1, -1) and g.turn == 1 and g.mana[1] == 3, "Pass and replenish")
	g = state()
	place(g, 40, 2)
	place(g, 42, -1)
	place(g, 33, -3)
	check(
		g.apply(40, 41, true) and g.b[41] == 2 and g.hp[42] == 1 and g.hp[33] == 1,
		"Leap damages adjacent enemies"
	)
	check(g.spent.has(41) and not g.ready(41) and g.mana[1] == 3, "Skill cost and fatigue")
	place(g, 43, 4)
	check(g.apply(43, 42) and g.kills[1] == 1 and g.b[42] == 4 and g.mana[1] == 4, "Advance on elimination")
	g = state()
	place(g, 37, 4)
	place(g, 41, -4)
	check(g.apply(37, 41, true) and g.b[37] == 4 and g.hp[41] == 1 and g.mana[1] == 2, "Long range artillery")
	place(g, 32, 5)
	check(not g.apply(32, 41, true), "Cannot overspend")
	g.mana[1] = 3
	place(g, 42, -3)
	check(g.apply(32, 41, true) and not g.b[41] and g.hp[42] == 2 and g.b[32] == 5, "Meteor")
	g = state()
	place(g, 13, 3)
	g.hp[4] = 2
	check(g.apply(13, 4, true) and g.hp[4] == 5, "Healing")
	place(g, 5, 1)
	place(g, 6, -4)
	check(g.apply(4, 4, true) and g.armor[5] == 2 and g.turn == -1, "Guard self and allies")
	check(g.apply(6, 5) and g.armor[5] == 0 and g.hp[5] == 3, "Armor prevents damage")
	g.apply(-1, -1)
	check(g.armor[4] == 0, "Armor expires")
	g = state()
	place(g, 66, 1)
	check(g.apply(66, 75) and g.b[75] == 5 and g.hp[75] == 4, "Promote")
	g = state()
	place(g, 40, 1)
	g.score[1] = 6
	g.apply(-1, -1)
	check(g.winner == 1 and g.result and not g.apply(-1, -1), "Objective victory")
	g = state()
	place(g, 75, 4)
	g.hp[76] = 4
	check(g.apply(75, 76, true) and g.winner == 1 and g.result, "Regicide")
	check(
		Board.replay(1, [[3, 90, 1]]) == null and Board.replay(2, [[false, 11, 1]]) == null,
		"Reject invalid replay"
	)
	for i in 3:
		g = Board.new(i)
		for p in Board.SIZE:
			check(
				g.walkable(p) == g.walkable(80 - p) and ((p in g.seals) == (80 - p in g.seals)),
				"Symmetric arena"
			)
			check((not g.b[p] or g.walkable(p)) and g.b[p] == -g.b[80 - p], "Deployment")
		for p in g.seals:
			check(g.walkable(p) and not g.b[p], "Open shrine")
	var ai = Bot.new(62)
	var stats := []
	for i in 12:
		g = Board.new(i % 3)
		for j in 104:
			if g.result:
				break
			var pick := ai.choose(g, 2 if i == 11 else (i / 3) % 2)
			check(g.apply(pick.x, pick.y, pick.z == 1), "Legal AI action")
			for pos in Board.SIZE:
				check(
					(
						(g.b[pos] == 0) == (g.hp[pos] == 0)
						and g.hp[pos] <= Board.LIFE[absi(g.b[pos])]
						and g.armor[pos] >= 0
					),
					"Units invariant"
				)
			check(g.ap in [0, 1, 2] and g.mana[1] >= 0 and g.mana[-1] >= 0, "Resources")
		check(g.result != "" and g.logbook.size() <= 100, "Bounded result")
		var restored = Board.replay(g.stage, JSON.parse_string(JSON.stringify(g.logbook)))
		check(
			(
				restored
				and restored.b == g.b
				and restored.hp == g.hp
				and restored.score == g.score
				and restored.result == g.result
				and restored.armor == g.armor
				and restored.mana == g.mana
			),
			"Deterministic replay"
		)
		stats.append([g.stage, g.round_id, g.winner, g.kills[1] + g.kills[-1], g.casts[1] + g.casts[-1]])
	print(stats)
	print("Tactics ", count - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
