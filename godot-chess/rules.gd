@tool
extends RefCounted
## A1 is zero. White pieces are positive. Rules never depend on the camera.
const LETTER = "  NBRQK"
const FILES = "abcdefgh"
const HOME = [4, 2, 3, 5, 6, 3, 2, 4]
const POINTS = [0, 1, 3, 3, 5, 9, 0]
var b: Array = HOME.duplicate()
var turn := 1
var rights := [0, 7, 56, 63]
var ep := -1
var quiet := 0
var seen := {}
var result := ""
var winner := 0
var moves := []
var records := []
var notation := []
var taken := {1: [], -1: []}


func _init():
	for i in 48:
		b.append(1 if i < 8 else (-1 if i >= 40 else 0))
	for v in HOME:
		b.append(-v)
	seen[key()] = 1


func key():
	# An en passant flag matters for repetition only if a legal capture exists.
	var target := -1
	if ep >= 0:
		for i in [ep - turn * 8 - 1, ep - turn * 8 + 1]:
			if b[i] == turn and ep in legal(i):
				target = ep
	return str(b, rights, turn, target)


func reaches(i: int, j: int, attack: bool) -> bool:
	var x := j % 8 - i % 8
	var y := j / 8 - i / 8
	var u := absi(x)
	var v := absi(y)
	if i == j:
		return false
	match absi(b[i]):
		1:
			var s := signi(b[i])
			if attack:
				return u == 1 and y == s
			if u == 1:
				return y == s and (b[j] != 0 or j == ep)
			return (
				x == 0
				and b[j] == 0
				and (y == s or (y == 2 * s and i / 8 == (1 if s == 1 else 6) and b[i + s * 8] == 0))
			)
		2:
			return u * v == 2
		3:
			if u != v:
				return false
		4:
			if u * v != 0:
				return false
		5:
			if u * v != 0 and u != v:
				return false
		6:
			return maxi(u, v) == 1
		_:
			return false
	var step := signi(x) + 8 * signi(y)
	for k in range(1, maxi(u, v)):
		if b[i + k * step]:
			return false
	return true


func attacked(j: int) -> bool:
	for i in 64:
		if b[i] * turn < 0 and reaches(i, j, true):
			return true
	return false


func in_check() -> bool:
	return attacked(b.find(6 * turn))


func _place(i: int, j: int, p: int):
	if absi(b[i]) == 1:
		if j == ep:
			b[j - turn * 8] = 0
		if j < 8 or j >= 56:
			b[i] = turn * p
	elif absi(b[i]) == 6 and absi(i - j) == 2:
		var r := i + 3 if j > i else i - 4
		b[(i + j) / 2] = b[r]
		b[r] = 0
	b[j] = b[i]
	b[i] = 0


func legal(i: int) -> Array:
	var out := []
	if i < 0 or i >= 64 or b[i] * turn <= 0:
		return out
	for j in 64:
		if b[j] * turn > 0 or absi(b[j]) == 6:
			continue
		if not reaches(i, j, false):
			if b[i] != 6 * turn or absi(i - j) != 2:
				continue
			var r := i + 3 if j > i else i - 4
			var mid := (i + j) / 2
			if r not in rights or b[r] != turn * 4 or b[mid] or b[j] or (j < i and b[i - 3]):
				continue
			if attacked(i) or attacked(mid):
				continue
		var old := b.duplicate()
		_place(i, j, 5)
		if not in_check():
			out.append(j)
		b = old
	return out


func coord(i: int) -> String:
	return FILES[i % 8] + str(1 + i / 8)


func promotes(i: int, j: int) -> bool:
	return absi(b[i]) == 1 and (j < 8 or j >= 56)


func _san(i: int, j: int, p: int, capture: bool) -> String:
	var t := absi(b[i])
	if t == 6 and absi(i - j) == 2:
		return "O-O" if j > i else "O-O-O"
	var label := ""
	if t == 1:
		if capture:
			label += FILES[i % 8]
	else:
		label = LETTER[t]
		var rivals := false
		var same_file := false
		var same_rank := false
		for k in 64:
			if i == k or b[k] != b[i] or not reaches(k, j, false) or j not in legal(k):
				continue
			rivals = true
			if k % 8 == i % 8:
				same_file = true
			if k / 8 == i / 8:
				same_rank = true
		if rivals:
			if not same_file or same_rank:
				label += FILES[i % 8]
			if same_file:
				label += str(i / 8 + 1)
	return label + ("x" if capture else "") + coord(j) + ("=" + LETTER[p] if promotes(i, j) else "")


func play(i: int, j: int, p := 5) -> bool:
	if result != "" or p not in [2, 3, 4, 5] or j not in legal(i):
		return false
	var pawn: bool = absi(b[i]) == 1
	var capture: int = absi(b[j - turn * 8] if pawn and j == ep else b[j])
	var san := _san(i, j, p, capture != 0)
	records.append(
		{
			"a": i,
			"b": j,
			"p": p,
			"grid": b.duplicate(),
			"castles": rights.duplicate(),
			"quiet": quiet,
			"ep": ep,
			"capture": capture
		}
	)
	quiet = 0 if pawn or capture else quiet + 1
	moves.append(coord(i) + ("×" if capture else "–") + coord(j) + ("=" + LETTER[p] if promotes(i, j) else ""))
	if capture:
		taken[turn].append(capture)
	if absi(b[i]) == 6:
		rights.erase(i - 4)
		rights.erase(i + 3)
	rights.erase(i)
	rights.erase(j)
	_place(i, j, p)
	ep = (i + j) / 2 if pawn and absi(i - j) == 16 else -1
	turn *= -1
	var id = key()
	seen[id] = seen.get(id, 0) + 1
	var can_move := false
	var remaining: Array = []
	for k in 64:
		if not can_move and not legal(k).is_empty():
			can_move = true
		if b[k] and absi(b[k]) != 6:
			remaining.append(k)
	if not can_move:
		if in_check():
			winner = -turn
			result = ("백" if winner == 1 else "흑") + " 승리 · 체크메이트"
			san += "#"
		else:
			result = "무승부 · 스테일메이트"
	else:
		if in_check():
			san += "+"
		if quiet >= 100 or seen[id] >= 3:
			result = "무승부 · " + ("50수 규칙" if quiet >= 100 else "동일 국면 3회")
		elif _dead(remaining):
			result = "무승부 · 기물 부족"
	notation.append(san)
	return true


func _dead(men: Array) -> bool:
	if men.is_empty():
		return true
	if men.size() == 1 and absi(b[men[0]]) == 2:
		return true
	var color: int = (men[0] + men[0] / 8) % 2
	for k in men:
		if absi(b[k]) != 3 or (k + k / 8) % 2 != color:
			return false
	return true


# Time forfeits can still be draws. A bare king cannot mate. With just a
# minor piece, consider whether the flagging player's pieces could help trap
# their own king. This is material-based, not a tablebase of forced positions.
func has_mating_material(color: int) -> bool:
	var bishops_on := 0
	var knights := 0
	var other_knight_or_pawn := false
	var opponent_can_block := false
	var own_bishop := false
	for i in 64:
		var piece: int = b[i] * color
		match piece:
			1, 4, 5:
				return true
			2:
				knights += 1
			3, -3:
				bishops_on |= 1 << ((i + i / 8) % 2)
				if piece == 3:
					own_bishop = true
		if piece in [-1, -2]:
			other_knight_or_pawn = true
		if piece in [-1, -2, -3, -4]:
			opponent_can_block = true
	if knights > 0:
		return knights > 1 or own_bishop or opponent_can_block
	return own_bishop and (bishops_on == 3 or other_knight_or_pawn)


func undo() -> bool:
	if records.is_empty():
		return false
	var id = key()
	seen[id] -= 1
	if seen[id] == 0:
		seen.erase(id)
	var record = records.pop_back()
	b = record.grid
	rights = record.castles
	ep = record.ep
	quiet = record.quiet
	turn *= -1
	if record.capture:
		taken[turn].pop_back()
	result = ""
	winner = 0
	moves.pop_back()
	notation.pop_back()
	return true


func last() -> Array:
	if records.is_empty():
		return []
	return [records.back().a, records.back().b]


func advantage() -> int:
	var value := 0
	for piece in b:
		value += signi(piece) * POINTS[absi(piece)]
	return value


func move_text() -> String:
	var line := ""
	for i in notation.size():
		if i % 2 == 0:
			line += "%d. " % (i / 2 + 1)
		line += notation[i] + " "
	if result != "":
		line += ("1-0" if winner == 1 else ("0-1" if winner == -1 else "1/2-1/2"))
	return line.strip_edges()


# UCI is used at the engine, replay and relay boundaries. Convert text only
# after validating the complete move. No untrusted string reaches the engine.
func uci(ply: int) -> String:
	var entry: Dictionary = records[ply]
	var suffix = ""
	if absi(entry.grid[entry.a]) == 1 and (entry.b < 8 or entry.b >= 56):
		suffix = LETTER[entry.p].to_lower()
	return coord(entry.a) + coord(entry.b) + suffix


func line(until := -1) -> PackedStringArray:
	var out := PackedStringArray()
	for ply in records.size() if until < 0 else mini(until, records.size()):
		out.append(uci(ply))
	return out


func parse_move(value: String) -> Array:
	if value.length() not in [4, 5]:
		return []
	var i := FILES.find(value[0])
	var j := FILES.find(value[2])
	if i < 0 or j < 0 or value[1] not in "12345678" or value[3] not in "12345678":
		return []
	i += (int(value[1]) - 1) * 8
	j += (int(value[3]) - 1) * 8
	if j not in legal(i) or promotes(i, j) != (value.length() == 5):
		return []
	var p := 5
	if value.length() == 5:
		p = LETTER.to_lower().find(value[4])
		if p not in [2, 3, 4, 5]:
			return []
	return [i, j, p]


func play_uci(value: String) -> bool:
	var move := parse_move(value)
	return not move.is_empty() and play(move[0], move[1], move[2])
