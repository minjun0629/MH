extends RefCounted
## Only between-room state is durable. Tasks in progress never get partially restored.
const Catalog = preload("res://RelicCatalog.gd")
const Fragments = preload("res://DestinyFragments.gd")
var run_file := "user://journey-v2.dat"
var profile_path := "user://profile.cfg"
const MODES := ["산책", "모험", "시련"]
const STATS := [
	"max_hp", "hp", "defense", "defense_rate", "elemental_resistance",
	"physical_attack", "fire_attack", "water_attack", "lightning_attack", "ice_attack",
	"fixed_damage", "speed", "additional_speed", "critical_chance", "critical_damage",
	"level", "experience",
]
const FLAGS := [
	"_revice_imprinted", "_golem_imprinted", "_medal_imprinted", "_calamity_spent",
	"_in_reverse_world", "_clock_pending",
]
const COUNTERS := ["_normal_battles_started", "_coffin_damage"]
var difficulty := 1
var map_seed := 1
var kills := 0
var rounds := 0
var wins := 0
var coins := 0
var spent := 0
var blocked := 0
var best_strike := 0
var rerolls := 2
var record := {"wins":0, "defeats":0, "best":0}
var speed := 1
var music := 0.55
var effects := 0.75
var flash := true
var save_failed := false


func read_profile() -> void:
	var file := ConfigFile.new()
	if file.load(profile_path) != OK:
		return
	speed = clampi(int(file.get_value("play","speed",1)), 1, 3)
	music = clampf(float(file.get_value("play","music",music)), 0, 1)
	effects = clampf(float(file.get_value("play","effects",effects)), 0, 1)
	flash = bool(file.get_value("play","flash",true))
	for key in record:
		record[key] = maxi(0, int(file.get_value("record",key,0)))


func save_profile() -> void:
	var file := ConfigFile.new()
	for key in ["speed","music","effects","flash"]:
		file.set_value("play",key,get(key))
	for key in record:
		file.set_value("record",key,record[key])
	if file.save(profile_path) != OK:
		push_warning("설정과 기록을 저장할 수 없습니다.")


func score(chapter: int, floor_index: int, victory: bool) -> int:
	var total := (10 if chapter == 2 else 0) + floor_index
	var points := total*120 + kills*32 + wins*50 + blocked + best_strike + (600 if victory else 0)
	return roundi(points * [0.75,1.0,1.5][difficulty])


func finish(points: int, victory: bool) -> void:
	record.best = maxi(points,record.best)
	record["wins" if victory else "defeats"] += 1
	save_profile()
	discard()


func discard() -> void:
	if FileAccess.file_exists(run_file):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run_file))


func checkpoint(game) -> bool:
	if game._training or game._phase != game.Phase.MAP or game._player.hp < 1:
		return false
	var snapshot := {
		"version": 2, "chapter": game._chapter, "floor": game._map.current_room.floor_number,
		"board": game._map.snapshot(), "relics": [], "stats": {}, "flags": {}, "totals": {},
		"fragments": game._fragments.duplicate(), "jewels": game._imprinted_jewelry.duplicate(),
	}
	for slot in game._relics:
		snapshot.relics.append([StringName(slot.relic_id), slot.charges])
	for stat in STATS:
		snapshot.stats[stat] = game._player.get(stat)
	for key in FLAGS + COUNTERS:
		snapshot.flags[key] = game.get(key)
	for key in ["difficulty","map_seed","kills","rounds","wins","coins","spent","blocked","best_strike","rerolls"]:
		snapshot.totals[key] = get(key)
	# Replace the old snapshot only after the new one has been written completely.
	var tmp := run_file+".new"
	var out := FileAccess.open(tmp,FileAccess.WRITE)
	save_failed = true
	if not out:
		return false
	out.store_var(snapshot, false)
	out.flush()
	var error := out.get_error()
	out.close()
	if error != OK:
		return false
	save_failed = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(run_file)) != OK
	return not save_failed


func load_checkpoint() -> Dictionary:
	if not FileAccess.file_exists(run_file):
		return {}
	var file := FileAccess.open(run_file,FileAccess.READ)
	if not file or file.get_length() < 16 or file.get_length() > 65536:
		return {}
	var data = file.get_var(false)
	if typeof(data) != TYPE_DICTIONARY or data.get("version") != 2:
		return {}
	for key in ["stats","totals","board","fragments","flags"]:
		if typeof(data.get(key)) != TYPE_DICTIONARY:
			return {}
	if data.get("chapter") not in [1,2] or typeof(data.get("floor")) != TYPE_INT:
		return {}
	if typeof(data.get("relics")) != TYPE_ARRAY or data.relics.size() != 32 or typeof(data.get("jewels")) != TYPE_ARRAY:
		return {}
	var owned := []
	for pair in data.relics:
		if typeof(pair) != TYPE_ARRAY or pair.size() != 2 or typeof(pair[0]) != TYPE_STRING_NAME or typeof(pair[1]) != TYPE_INT:
			return {}
		if pair[0] == &"":
			continue
		if not Catalog.ITEMS.has(pair[0]) or pair[0] in owned or pair[1] < 0 or pair[1] > Catalog.ITEMS[pair[0]].max:
			return {}
		owned.append(pair[0])
	for id in data.jewels:
		if id not in owned or not Catalog.is_jewelry(id):
			return {}
	for stat in STATS:
		if typeof(data.stats.get(stat)) not in [TYPE_INT,TYPE_FLOAT]:
			return {}
	if data.stats.hp < 1 or data.stats.hp > data.stats.max_hp or data.stats.level < 1:
		return {}
	for key in FLAGS:
		if typeof(data.flags.get(key)) != TYPE_BOOL:
			return {}
	for key in COUNTERS:
		if typeof(data.flags.get(key)) != TYPE_INT:
			return {}
	for k in data.fragments:
		if not Fragments.ITEMS.has(k) or typeof(data.fragments[k]) != TYPE_INT or data.fragments[k] < 1:
			return {}
	for key in ["difficulty","map_seed","kills","rounds","wins","coins","spent","blocked","best_strike","rerolls"]:
		if typeof(data.totals.get(key)) != TYPE_INT or data.totals[key] < 0:
			return {}
	if data.totals.difficulty >= MODES.size():
		return {}
	return data


func restore(game, data: Dictionary) -> bool:
	if data.is_empty():
		return false
	game._map.generate(data.totals.map_seed, data.chapter)
	if not game._map.restore(data.board):
		return false
	game._chapter = data.chapter
	for key in ["difficulty","map_seed","kills","rounds","wins","coins","spent","blocked","best_strike","rerolls"]:
		set(key, data.totals[key])
	for stat in STATS:
		game._player.set(stat, data.stats[stat])
	for key in FLAGS + COUNTERS:
		game.set(key,data.flags[key])
	game._fragments.assign(data.fragments)
	for id in game._fragments:
		if game._star_fragment_ids.size() < Fragments.SET_SIZE:
			game._star_fragment_ids.append(id)
	game._imprinted_jewelry.assign(data.jewels)
	for index in data.relics.size():
		var entry: Array = data.relics[index]
		if entry[0] != &"":
			game._grant_relic(entry[0],index)
			game._relics[index].charges = entry[1]
	game._map.in_reverse_world = game._in_reverse_world
	game._refresh_fragment_collection()
	game._refresh_experience_hud()
	return true
