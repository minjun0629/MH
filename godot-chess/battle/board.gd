extends RefCounted
## Crown War is a deterministic 9×9 tactics game. Index 0 is the south-west
## tile. This class is shared by AI, hot-seat, the room host and replays.
const SIDE = 9
const SIZE = 81
const WIN = 7
const LIMIT = 50
const MAX_MANA = 5
const TITLES = ["", "병사", "기사", "사제", "성탑", "여왕", "군주"]
const LIFE = [0, 3, 4, 3, 5, 4, 7]
const ATTACK = [0, 1, 2, 2, 2, 2, 2]
const COST = [0, 1, 2, 2, 3, 3, 2]
const RANGE = [0, 1, 2, 4, 4, 3, 1]
const MOVE = [
	"",
	"상하좌우 한 칸 · 끝줄에서 여왕으로 승격",
	"장애물을 뛰어넘는 L자 이동",
	"대각선으로 최대 네 칸",
	"상하좌우 최대 네 칸",
	"모든 방향으로 최대 세 칸",
	"모든 방향으로 한 칸"
]
const SKILL = ["", "돌파", "천둥 강하", "치유", "공성포", "유성우", "왕의 수호"]
const EFFECT = [
	"",
	"직선 두 칸 이내로 돌진. 적에게 피해 2",
	"두 칸 안의 빈 곳으로 도약. 주변 모든 적에게 피해 2",
	"세 칸 이내 아군 한 명의 체력을 3 회복",
	"직선 여섯 칸 이내의 적에게 피해 4. 제자리 유지",
	"세 칸 안의 적에게 피해 3. 그 주위 적에게 피해 1",
	"자신을 선택해 두 칸 안의 모든 아군에게 보호막 2 부여"
]
const STAGES = ["하늘 성채", "서리 사원", "잿불 협곡"]
const MAPS = [
	{"seals": [37, 40, 43], "gaps": [9, 17, 63, 71, 27, 53], "walls": [19, 61, 24, 56, 30, 50]},
	{"seals": [29, 40, 51], "gaps": [18, 62, 27, 53, 22, 58, 35, 45], "walls": [20, 60, 34, 46, 38, 42]},
	{"seals": [28, 40, 52], "gaps": [9, 71, 24, 56, 32, 48, 36, 44, 63, 17], "walls": [21, 59, 25, 55, 39, 41]}
]
const HOME = {0: 4, 1: 2, 3: 5, 4: 6, 5: 3, 7: 2, 8: 4, 11: 1, 13: 1, 15: 1}
const STRAIGHT = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const DIAG = [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
const ALL = STRAIGHT + DIAG
const JUMP = [
	Vector2i(-2, 1),
	Vector2i(-2, -1),
	Vector2i(2, 1),
	Vector2i(2, -1),
	Vector2i(-1, 2),
	Vector2i(-1, -2),
	Vector2i(1, 2),
	Vector2i(1, -2)
]

var stage := 0
var seals: Array = []
var gaps: Array = []
var walls: Array = []
var b := PackedInt32Array()
var hp := PackedInt32Array()
var armor := PackedInt32Array()
var spent := PackedInt32Array()
var turn := 1
var ap := 1
var round_id := 1
var score := {1: 0, -1: 0}
var mana := {1: 2, -1: 2}
var kills := {1: 0, -1: 0}
var casts := {1: 0, -1: 0}
var winner := 0
var result := ""
var logbook := []
var last := {}


func _init(map_id := 0):
	stage = clampi(map_id, 0, MAPS.size() - 1)
	seals = MAPS[stage].seals
	gaps = MAPS[stage].gaps
	walls = MAPS[stage].walls
	b.resize(SIZE)
	hp.resize(SIZE)
	armor.resize(SIZE)
	for i in HOME:
		b[i] = HOME[i]
		b[80 - i] = -HOME[i]
		hp[i] = LIFE[HOME[i]]
		hp[80 - i] = hp[i]


static func distance(a: int, c: int) -> int:
	return maxi(absi(a % SIDE - c % SIDE), absi(a / SIDE - c / SIDE))


static func coord(i: int) -> String:
	return "ABCDEFGHI"[i % SIDE] + str(i / SIDE + 1)


static func tile(x: int, y: int) -> int:
	return y * SIDE + x if x >= 0 and x < SIDE and y >= 0 and y < SIDE else -1


func walkable(i: int) -> bool:
	return i >= 0 and i < SIZE and i not in walls and i not in gaps


func ready(i: int) -> bool:
	return result == "" and i >= 0 and i < SIZE and b[i] * turn > 0 and i not in spent


func occupying(side: int) -> int:
	var n := 0
	for p in seals:
		if b[p] * side > 0:
			n += 1
	return n


func _ray(out: PackedInt32Array, i: int, vectors: Array, reach: int, only_enemy := false):
	var side := signi(b[i])
	for v in vectors:
		for step in range(1, reach + 1):
			var c := tile(i % SIDE + v.x * step, i / SIDE + v.y * step)
			if not walkable(c) or b[c] * side > 0:
				break
			if b[c] or not only_enemy:
				out.append(c)
			if b[c]:
				break


func _area(out: PackedInt32Array, i: int, radius: int, filter: int):
	var side := signi(b[i])
	for y in range(maxi(0, i / SIDE - radius), mini(SIDE, i / SIDE + radius + 1)):
		for x in range(maxi(0, i % SIDE - radius), mini(SIDE, i % SIDE + radius + 1)):
			var c := tile(x, y)
			if not walkable(c):
				continue
			if filter == 0 and not b[c]:
				out.append(c)
			if filter == -1 and b[c] * side < 0:
				out.append(c)
			if filter == 1 and b[c] * side > 0 and hp[c] < LIFE[absi(b[c])]:
				out.append(c)


func targets(i: int, skill := false, threat := false) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not walkable(i) or not b[i] or (not threat and not ready(i)):
		return out
	var unit := absi(b[i])
	if not skill:
		match unit:
			1, 4:
				_ray(out, i, STRAIGHT, RANGE[unit])
			2:
				_ray(out, i, JUMP, 1)
			3:
				_ray(out, i, DIAG, 4)
			5, 6:
				_ray(out, i, ALL, RANGE[unit])
	elif mana[signi(b[i])] >= COST[unit]:
		match unit:
			1:
				_ray(out, i, STRAIGHT, 2)
			2:
				_area(out, i, 2, 0)
			3:
				_area(out, i, 3, 1)
			4:
				_ray(out, i, STRAIGHT, 6, true)
			5:
				_area(out, i, 3, -1)
			6:
				out.append(i)
	return out


func options() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for i in SIZE:
		if not ready(i):
			continue
		for mode in 2:
			for t in targets(i, mode == 1):
				out.append(Vector3i(i, t, mode))
	return out


# Preview and resolution agree even for area attacks, healing and shields.
func effects(a: int, c: int, skill: bool) -> Array:
	var changes := []
	var kind := absi(b[a])
	var side := signi(b[a])
	if not skill:
		if b[c] * side < 0:
			changes.append(Vector3i(c, -ATTACK[kind], 0))
		return changes
	match kind:
		1, 4:
			if b[c] * side < 0:
				changes.append(Vector3i(c, -2 if kind == 1 else -4, 0))
		2, 5:
			for i in SIZE:
				if b[i] * side < 0 and distance(c, i) <= 1:
					changes.append(Vector3i(i, -2 if kind == 2 else (-3 if i == c else -1), 0))
		3:
			changes.append(Vector3i(c, mini(3, LIFE[absi(b[c])] - hp[c]), 0))
		6:
			for i in SIZE:
				if b[i] * side > 0 and distance(c, i) <= 2:
					changes.append(Vector3i(i, 0, 2))
	return changes


func _clear(i: int):
	b[i] = 0
	hp[i] = 0
	armor[i] = 0


func apply(a: int, c: int, skill := false) -> bool:
	if result != "":
		return false
	if a == -1 and c == -1 and not skill:
		last = {
			"from": -1,
			"target": -1,
			"dest": -1,
			"side": turn,
			"skill": false,
			"kind": 0,
			"changes": [],
			"removed": [],
			"gain": 0
		}
		logbook.append([-1, -1, 0])
		_end_turn()
		return true
	if not ready(a) or c not in targets(a, skill):
		return false
	var kind := absi(b[a])
	var changes := effects(a, c, skill)
	last = {
		"from": a,
		"target": c,
		"dest": a,
		"side": turn,
		"skill": skill,
		"kind": kind,
		"changes": [],
		"removed": [],
		"gain": 0
	}
	if skill:
		mana[turn] -= COST[kind]
		casts[turn] += 1
	for effect in changes:
		var i: int = effect.x
		var amount: int = effect.y
		var blocked := mini(armor[i], maxi(-amount, 0))
		armor[i] = maxi(armor[i] - blocked, effect.z)
		hp[i] += amount + blocked
		last.changes.append([i, amount + blocked, effect.z, blocked])
		if hp[i] <= 0:
			if absi(b[i]) == 6:
				winner = turn
				result = "적 군주 격파"
			kills[turn] += 1
			mana[turn] = mini(MAX_MANA, mana[turn] + 1)
			last.removed.append(i)
			_clear(i)
	if (not skill or kind in [1, 2]) and b[c] == 0:
		last.dest = c
		b[c] = b[a]
		hp[c] = hp[a]
		armor[c] = armor[a]
		_clear(a)
		if kind == 1 and c / SIDE == (8 if turn == 1 else 0):
			b[c] = turn * 5
			hp[c] = LIFE[5]
			last.promoted = true
	spent.append(last.dest)
	logbook.append([a, c, int(skill)])
	ap -= 1
	if not result and (ap == 0 or not _can_act()):
		_end_turn()
	return true


func _can_act() -> bool:
	for i in SIZE:
		if ready(i) and (not targets(i).is_empty() or not targets(i, true).is_empty()):
			return true
	return false


func _end_turn():
	last.gain = occupying(turn)
	score[turn] += last.gain
	if score[turn] >= WIN:
		winner = turn
		result = "거점 점수 달성"
		return
	if round_id >= LIMIT:
		winner = signi(score[1] - score[-1])
		result = "최종 거점 점수" if winner else "무승부"
		return
	turn = -turn
	round_id += 1
	ap = 2
	spent.clear()
	for i in SIZE:
		if b[i] * turn > 0:
			armor[i] = 0
	if round_id > 2:
		mana[turn] = mini(MAX_MANA, mana[turn] + 1)


func copy_state():
	var clone = get_script().new(stage)
	clone.b = b.duplicate()
	clone.hp = hp.duplicate()
	clone.armor = armor.duplicate()
	clone.spent = spent.duplicate()
	clone.turn = turn
	clone.round_id = round_id
	clone.ap = ap
	clone.score = score.duplicate()
	clone.mana = mana.duplicate()
	clone.kills = kills.duplicate()
	clone.casts = casts.duplicate()
	clone.winner = winner
	clone.result = result
	clone.logbook = logbook.duplicate()
	clone.last = last.duplicate(true)
	return clone


static func replay(stage_index: int, commands: Array):
	if stage_index < 0 or stage_index >= MAPS.size() or commands.size() > LIMIT * 2:
		return null
	var board = load("res://battle/board.gd").new(stage_index)
	for cmd in commands:
		if typeof(cmd) != TYPE_ARRAY or cmd.size() != 3:
			return null
		for n in cmd:
			if (
				typeof(n) not in [TYPE_INT, TYPE_FLOAT]
				or not is_finite(n)
				or n < -1
				or n >= SIZE
				or n != int(n)
			):
				return null
		if int(cmd[2]) not in [0, 1] or not board.apply(int(cmd[0]), int(cmd[1]), bool(cmd[2])):
			return null
	return board
