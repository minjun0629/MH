extends SceneTree
## Pure rules checks. Add "-- deep" for the initial position through four plies.
const Rules = preload("res://rules.gd")
var failed := 0
var checks := 0


func verify(condition: bool, label_text: String):
	checks += 1
	if condition:
		return
	push_error(label_text)
	failed += 1


func count(game, depth: int) -> int:
	var total := 0
	for i in 64:
		for j in game.legal(i):
			var choices = [2, 3, 4, 5] if game.promotes(i, j) else [5]
			if depth == 1:
				total += choices.size()
				continue
			for promotion in choices:
				if not game.play(i, j, promotion):
					verify(false, "Legal move unexpectedly rejected")
					continue
				total += count(game, depth - 1)
				if not game.undo():
					verify(false, "Undo unexpectedly rejected")
	return total


func position(men: Dictionary, castles := [], passing := -1):
	var g = Rules.new()
	g.b.fill(0)
	for i in men:
		g.b[i] = men[i]
	g.rights = castles.duplicate()
	g.ep = passing
	g.seen = {g.key(): 1}
	return g


func play_line(game, line: Array):
	for pair in line:
		verify(game.play(pair[0], pair[1]), "Expected legal move " + str(pair))


func _initialize():
	var g = Rules.new()
	var initial = g.key()
	var expected = [1, 20, 400, 8902, 197281]
	var depth = 4 if "deep" in OS.get_cmdline_user_args() else 3
	for n in range(1, depth + 1):
		var leaves = count(g, n)
		verify(leaves == expected[n], "Depth %d got %d leaves" % [n, leaves])
		print("perft(%d) = %d" % [n, leaves])
	verify(g.key() == initial and g.records.is_empty() and g.seen.size() == 1, "Perft undoes every move")
	verify(not g.play(0, 63) and not g.play(-1, 1) and not g.play(12, 64), "Reject invalid squares")
	play_line(g, [[13, 21], [52, 36], [14, 30], [59, 31]])
	verify(g.winner == -1 and "체크메이트" in g.result, "Fool's mate")
	verify(g.move_text() == "1. f3 e5 2. g4 Qh4# 0-1", "Algebraic notation with checkmate and result")
	verify(not g.play(11, 19) and g.undo() and not g.result and not g.winner, "Undo after mate")
	g = Rules.new()
	play_line(g, [[12, 28], [48, 40], [28, 36], [51, 35], [36, 43]])
	verify(g.b[35] == 0 and g.notation.back() == "exd6" and g.taken[1] == [1], "En passant capture")
	verify(g.undo() and g.b[35] == -1 and g.ep == 43 and g.taken[1].is_empty(), "Restore en passant")
	g = position({4: 6, 36: 1, 35: -1, 60: -4, 56: -6}, [], 43)
	verify(43 not in g.legal(36), "En passant cannot expose the king")
	var pinned_key = g.key()
	g.ep = -1
	verify(g.key() == pinned_key, "A pinned pawn does not affect the repetition key")
	g = position({4: 6, 7: 4, 56: -6, 61: -4}, [7])
	verify(6 not in g.legal(4), "Cannot castle through check")
	g = position({4: 6, 7: 4, 0: 4, 60: -6}, [0, 7])
	verify(g.play(4, 6) and g.b[5] == 4 and g.notation == ["O-O"], "Castle short")
	verify(g.undo() and g.play(4, 2) and g.b[3] == 4 and g.notation == ["O-O-O"], "Castle long")
	g = position({4: 6, 7: 4, 56: -6}, [7])
	play_line(g, [[7, 15], [56, 57], [15, 7], [57, 56]])
	verify(6 not in g.legal(4), "Returning a rook does not restore castling rights")
	g = position({4: 6, 60: -6, 48: 1})
	verify(not g.play(48, 56, 6), "Cannot promote to king")
	for piece in [2, 3, 4, 5]:
		verify(
			g.play(48, 56, piece) and g.b[56] == piece and "=" in g.notation.back(), "Promotion " + str(piece)
		)
		verify(g.undo() and g.b[48] == 1, "Undo promotion")
	g = position({42: 6, 56: -6, 51: 5})
	verify(g.play(51, 50) and "스테일메이트" in g.result, "Stalemate")
	g = position({4: 6, 60: -6, 1: 2})
	verify(g.play(1, 18) and "기물 부족" in g.result, "Lone knight")
	g = position({4: 6, 60: -6, 2: 3, 61: -3})
	verify(g.play(2, 11) and "기물 부족" in g.result, "Same color bishops")
	g = Rules.new()
	for k in 2:
		play_line(g, [[6, 21], [62, 45], [21, 6], [45, 62]])
	verify("동일 국면 3회" in g.result and g.seen[initial] == 3, "Threefold repetition")
	verify(g.undo() and not g.result and g.seen[initial] == 2, "Undo repetition")
	g = Rules.new()
	g.quiet = 99
	verify(g.play(1, 18) and "50수" in g.result, "Fifty-move rule")
	verify(g.undo() and g.play(12, 28) and g.quiet == 0, "Pawn move resets counter")
	g = position({4: 6, 60: -6, 1: 2, 59: -5})
	verify(not g.has_mating_material(1) and g.has_mating_material(-1), "Single knight versus queen on time")
	g = position({4: 6, 60: -6, 1: 2, 52: -1})
	verify(g.has_mating_material(1) and g.has_mating_material(-1), "Pawn could allow mate")
	g = position({4: 6, 60: -6, 2: 3, 61: -3})
	verify(not g.has_mating_material(1) and not g.has_mating_material(-1), "Bishops on the same color")
	g = position({4: 6, 60: -6, 2: 3, 58: -3})
	verify(g.has_mating_material(1) and g.has_mating_material(-1), "Bishops on opposite colors")
	print("Rules: ", checks - failed, " passed, ", failed, " failed")
	quit(1 if failed else 0)
