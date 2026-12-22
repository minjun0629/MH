extends RefCounted
## The HUD, AI and damage code read the same attack description. Never roll a
## new intent after the player has already seen the danger for this turn.
const ELEMENT := {
	&"fire": "불", &"water": "물", &"lightning": "번개",
	&"ice": "얼음", &"fixed": "고정", &"physical": "물리", &"": "휴식"
}
const MODE_HP := [0.85, 1.0, 1.23]
const MODE_ATK := [-1, 0, 1]
const ACTIONS := [&"basic", &"heavy", &"ultimate", &"guard"]
const CLIPS := {
	&"bear_shield": [&"shield_bash", 3],
	&"bear_thrower": [&"throw_stone", 3],
	&"red_panda": [&"double_claw", 3],
	&"polar_bear": [&"greatsword", 4],
}


static func move(title: String, damage: int, kind := &"physical", animation := &"", frame := 3) -> Dictionary:
	return {"name":title, "hits":[[maxi(0,damage),kind]], "animation":animation, "frame":frame}


static func plan(game, enemy) -> Dictionary:
	var t: int = game._turn
	var p: int = enemy.physical_attack
	var action: Dictionary
	match enemy.enemy_id:
		&"training_dummy":
			var element: StringName = game.TRAINING_ATTACK_ELEMENTS[game._training_attack_index]
			action = move(ELEMENT[element],p if element else 0,element)
		&"panda_boss":
			match (t-1)%3:
				0: action = move("대나무 베기",p,&"physical",&"bamboo_swing")
				1: action = move("지진",p+5,&"physical",&"stomp",4)
				_:
					action = move("투창",p-2,&"physical",&"throw_javelin",4)
					action.hits.append([2,&"fixed"])
		&"mirror":
			match (t-1)%4:
				0: action = move("그림자 검",p,&"physical",&"attack_up")
				1: action = move("별의 균열",p+2,&"lightning",&"heavy_double_slash",4)
				2:
					action = move("분광 연격",p-3,&"physical",&"heavy_double_slash",3)
					action.hits.append([p-3,&"physical"])
				_: action = move("거울 파편",p-3,&"ice",&"attack_up")
		&"bear_thrower", &"ember":
			if t%3 == 0 or enemy.enemy_id == &"ember":
				action = move("불씨 투척",p-2,&"fire")
			else:
				action = move("돌 던지기",p)
		&"bear_shield":
			action = move("방패 돌진",p+3) if t%3 == 0 else move("밀치기",p)
		&"red_panda", &"mist":
			if enemy.enemy_id == &"mist" or t%2 == 0:
				action = move("물안개",p-2,&"water")
				action["drench"] = true
			else:
				action = move("할퀴기",p)
		&"polar_bear", &"frost_knight":
			if enemy.enemy_id == &"frost_knight" and t%2 == 0:
				action = move("얼음 가르기",p,&"ice")
			else:
				action = move("대검 2연타",p)
				action.hits.append([maxi(0,p-2),&"physical"])
		_:
			action = move("타격",p)
	if enemy.actor and action.animation == &"":
		var clip: Array = CLIPS[enemy.actor.name]
		action.animation = clip[0]
		action.frame = clip[1]
	return action


static func forecast(game, enemy) -> Dictionary:
	var action := plan(game,enemy)
	var net := 0
	var kind: StringName = action.hits[0][1]
	var shield: int = game._water_guard_points
	if game._phase == game.Phase.RELICS:
		shield += floori(game._player.max_hp * game.RelicCatalog.UMBRELLA_HP_RATIO) * game._reserved_relic_count(&"luxury_umbrella")
	for hit in action.hits:
		var amount: int = game._incoming_damage(hit[0],hit[1],true)
		amount = int(amount * enemy.statuses.damage_multiplier() * game._player_statuses.incoming_multiplier())
		if hit[1] == &"water":
			var used := mini(amount,shield)
			amount -= used
			shield -= used
		net += amount
	var immobilized: bool = enemy.statuses.blocks_attack() or (game._selected_enemy == enemy and game._reserved_relic_count(game.CLAW) > 0)
	if enemy.summoned_turn >= game._turn:
		return {"text":"합류 중", "total":0, "kind":&""}
	if immobilized:
		return {"text":"행동 불가", "total":0, "kind":&""}
	if kind == &"":
		return {"text":"대기", "total":0, "kind":kind}
	return {"text":"%s  %d" % [action.name, net], "total":net, "kind":kind}


static func strike_power(game, id: StringName, preview: bool) -> int:
	var power: int = game._attack_power(&"physical_attack") + game._physical_bonus(preview)
	match id:
		&"heavy": return floori(power*1.3)
		&"ultimate": return power + floori(game._total_elemental_attack() * 0.25) + (6 if game._star_fragment_ids.size() >= 5 else 0)
		_: return power


static func estimate(game, id: StringName) -> int:
	var target = game._selected_enemy
	if not is_instance_valid(target) or not target.hp:
		return 0
	var defense: int = target.statuses.flat_defense(target.defense)
	if game._reserved_relic_count(&"catharsis_chain") > 0 and not target.statuses.active.has(&"defense_down"):
		defense -= 5
	var multiplier: float = target.statuses.incoming_multiplier() * game._player_statuses.damage_multiplier()
	var base: int = game._calculate_damage(strike_power(game,id,true),defense,target.defense_rate)
	return int(base * multiplier) + int(game._fixed_damage(true) * multiplier)
