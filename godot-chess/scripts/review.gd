extends RefCounted
## Analysis is tied to one completed game. One point is evaluated before
## the first move and one after each ply, always from White's perspective.
const NAMES := ["최선", "좋은 수", "부정확", "실수", "블런더"]
var probabilities: Array[float] = []
var suggestions: Array[String] = []
var grades: Array[int] = []
var losses: Array[float] = []
var totals := [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
var precision := [0., 0.]
var cursor := -1
var length := 0
var manual := false


func _init(size := 0):
	length = size


static func estimate(cp: int) -> float:
	# Logistic approximation, not an engine-reported or calibrated WDL.
	return 100. / (1. + exp(-.003682 * clampi(cp, -10000, 10000)))


static func grade(loss: float, best: bool) -> int:
	if best:
		return 0
	if loss >= 20.:
		return 4
	if loss >= 10.:
		return 3
	if loss >= 5.:
		return 2
	return 1


func complete() -> bool:
	return probabilities.size() == length + 1


func accept(game, ply: int, move: String, cp: int) -> bool:
	if ply != probabilities.size() or ply > length or length != game.records.size():
		return false
	var chance := estimate(cp)
	if ply == length:
		if game.result.ends_with("체크메이트"):
			chance = 100. if game.winner == 1 else 0.
		elif game.result in ["무승부 · 스테일메이트", "무승부 · 50수 규칙", "무승부 · 동일 국면 3회", "무승부 · 기물 부족"]:
			chance = 50.
	probabilities.append(chance)
	if ply < length:
		suggestions.append(move)
	if ply == 0:
		return true
	var k := ply - 1
	var side := k % 2
	var best: bool = game.uci(k) == suggestions[k] or game.notation[k].ends_with("#")
	var drop := (probabilities[k] - chance) * (1 if side == 0 else -1)
	var loss := 0. if best else maxf(0., drop)
	var rating := grade(loss, best)
	losses.append(loss)
	grades.append(rating)
	totals[side][rating] += 1
	precision[side] += 100. * exp(-loss / 19.)
	if not manual and (cursor == -1 or loss > losses[cursor]):
		cursor = k
	return true


func accuracy(side: int) -> String:
	var n := (grades.size() + 1 - side) / 2
	return "%.1f%%" % (precision[side] / n) if n > 0 else "—"
