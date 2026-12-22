extends RefCounted
## Rank attacks, captures, threats, healing and control of the shrines.
## Expert looks ahead into a second action or the enemy's strongest reply.
const Board = preload("res://battle/board.gd")
const VALUE = [0., 1., 1.6, 1.6, 1.85, 2.3, 4.2]
const PASS = Vector3i(-1, -1, 0)
var rng := RandomNumberGenerator.new()


func _init(seed_value := 0):
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value


func _danger(state) -> PackedInt32Array:
	var danger := PackedInt32Array()
	danger.resize(Board.SIZE)
	for i in Board.SIZE:
		if state.b[i] * state.turn >= 0:
			continue
		for j in state.targets(i, false, true):
			danger[j] = maxi(danger[j], Board.ATTACK[absi(state.b[i])])
	return danger


func _goal(state, p: int) -> float:
	var near := 20.
	for shrine in state.seals:
		if state.b[shrine] * state.turn > 0:
			continue
		var d: float = Vector2(p % 9, p / 9).distance_to(Vector2(shrine % 9, shrine / 9))
		near = minf(near, d)
	return near if near < 20 else 0.


func _score(state, m: Vector3i, danger: PackedInt32Array, level: int) -> float:
	var a := m.x
	var t := m.y
	var side: int = state.turn
	var skill := m.z == 1
	var kind := absi(state.b[a])
	var value: float = -1.45 * Board.COST[kind] if skill else 0.
	var lands := not skill or kind in [1, 2]
	var clear: bool = state.b[t] == 0
	var activity := 0.
	for impact in state.effects(a, t, skill):
		var i: int = impact.x
		var price: float = VALUE[absi(state.b[i])]
		if impact.y < 0:
			var damage := mini(-impact.y, state.hp[i] + state.armor[i])
			if damage >= state.hp[i] + state.armor[i]:
				if absi(state.b[i]) == 6:
					return 100000.
				if i == t:
					clear = true
				activity += 11. * price + (24. if i in state.seals else 0.)
			activity += damage * (3. + price) + (6. if i in state.seals else 0.)
		elif impact.y > 0:
			activity += impact.y * price * 3.5 + danger[i] * 1.5
		elif danger[i] and state.armor[i] == 0:
			activity += danger[i] * price * 2.4
	if skill and activity == 0. and kind in [3, 4, 5, 6]:
		return -100.
	value += activity
	if lands and clear:
		var delta = int(t in state.seals) - int(a in state.seals)
		if delta > 0 and state.occupying(side) + 1 + state.score[side] >= Board.WIN:
			return 50000.
		value += delta * 29. + (_goal(state, a) - _goal(state, t)) * 3.5
		value += (t / 9 - a / 9) * side * (.24 if kind != 6 else -.2)
		value -= danger[t] * (2.2 if level > 0 else .75)
		if danger[t] >= state.hp[a] + state.armor[a]:
			value -= 700. if kind == 6 else 12.
		if danger[a] and not danger[t]:
			value += 3. + VALUE[kind]
		if kind == 6 and danger[t] and level:
			value -= 21.
		if kind == 1 and t / 9 == (8 if side == 1 else 0):
			value += 17.
		if kind == 6 and state.round_id < 7:
			value -= 3.
	return value


func choose(state, level: int) -> Vector3i:
	if state.result:
		return PASS
	var danger := _danger(state)
	var moves: Array = state.options()
	if moves.is_empty():
		return PASS
	var ranked := []
	var noise: float = [19., 3., .45][clampi(level, 0, 2)]
	for move in moves:
		var amount := _score(state, move, danger, level)
		if amount > 40000.:
			return move
		ranked.append([amount + rng.randf_range(-noise, noise), move])
	ranked.sort_custom(func(left, right): return left[0] > right[0])
	if level < 2:
		return ranked.front()[1]
	var choice := PASS
	var high := -INF
	for row in ranked.slice(0, 7):
		var next = state.copy_state()
		var step: Vector3i = row[1]
		next.apply(step.x, step.y, step.z == 1)
		if next.winner == state.turn:
			return step
		var risk := _danger(next)
		var reply := 0.
		for action in next.options():
			reply = maxf(reply, _score(next, action, risk, level))
		var merit: float = row[0] + reply * (.74 if next.turn == state.turn else -.6)
		if merit > high:
			high = merit
			choice = step
	return choice
