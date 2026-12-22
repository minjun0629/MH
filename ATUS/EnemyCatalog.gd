extends RefCounted
## 적별 스탯과 크기. 방어율 0.05는 5%, rank는 공격 패턴(일반/연타/보스)이야.

enum Size { NONE, SMALL, MEDIUM, LARGE }

const BASE_EXPERIENCE := {Size.SMALL: 3, Size.MEDIUM: 7, Size.LARGE: 15}
const CHAPTER_EXPERIENCE_GROWTH := 1.5

const ENEMIES := {
	&"bear_thrower": {
		"name": "곰 투척병",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/bear_thrower.tscn"),
		"size": Size.SMALL, "rank": 0,
		"max_hp": 15, "physical_attack": 7, "defense": 1, "defense_rate": 0.02,
		"speed": 10, "additional_speed": 3, "elemental_resistance": 1,
	},
	&"bear_shield": {
		"name": "곰 방패병",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/bear_shield.tscn"),
		"size": Size.MEDIUM, "rank": 0,
		"max_hp": 25, "physical_attack": 5, "defense": 3, "defense_rate": 0.1,
		"speed": 9, "additional_speed": 0, "elemental_resistance": 1,
	},
	&"red_panda": {
		"name": "래서판다 암살자",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/red_panda.tscn"),
		"size": Size.MEDIUM, "rank": 0,
		"max_hp": 18, "physical_attack": 9, "defense": 0, "defense_rate": 0.01,
		"speed": 10, "additional_speed": 6, "elemental_resistance": 1,
	},
	&"polar_bear": {
		"name": "북극곰 용병",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/polar_bear.tscn"),
		"size": Size.LARGE, "rank": 1,
		"max_hp": 30, "physical_attack": 7, "defense": 4, "defense_rate": 0.12,
		"speed": 9, "additional_speed": 2, "elemental_resistance": 1,
	},
	&"panda_boss": {
		"name": "판다 대장",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/panda_boss.tscn"),
		"size": Size.LARGE, "rank": 2,
		"max_hp": 60, "physical_attack": 10, "defense": 4, "defense_rate": 0.03,
		"speed": 5, "additional_speed": 3, "elemental_resistance": 1,
	},
	&"ember": {
		"name": "불씨 투척병",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/bear_thrower.tscn"),
		"size": Size.SMALL, "rank": 0, "tint": Color("#ff987b"),
		"max_hp": 21, "physical_attack": 8, "defense": 1, "defense_rate": 0.04,
		"speed": 10, "additional_speed": 4, "elemental_resistance": 1,
	},
	&"mist": {
		"name": "물안개 추적자",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/red_panda.tscn"),
		"size": Size.MEDIUM, "rank": 0, "tint": Color("#80e5ff"),
		"max_hp": 23, "physical_attack": 7, "defense": 2, "defense_rate": 0.04,
		"speed": 9, "additional_speed": 5, "elemental_resistance": 2,
	},
	&"frost_knight": {
		"name": "서리 기사",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/polar_bear.tscn"),
		"size": Size.LARGE, "rank": 1, "tint": Color("#c6b6ff"),
		"max_hp": 40, "physical_attack": 9, "defense": 4, "defense_rate": 0.08,
		"speed": 10, "additional_speed": 1, "elemental_resistance": 2,
	},
	&"mirror": {
		"name": "거울 속의 검사",
		"scene": preload("res://ATUS_Final_Assets/godot/scenes/characters/player.tscn"),
		"size": Size.LARGE, "rank": 2, "tint": Color("#bfafff"),
		"max_hp": 92, "physical_attack": 11, "defense": 4, "defense_rate": 0.05,
		"speed": 10, "additional_speed": 5, "elemental_resistance": 2,
	},
	&"training_dummy": {
		"name": "훈련용 허수아비", "scene": null,
		"size": Size.NONE, "rank": 0,
		"max_hp": 100, "physical_attack": 0, "defense": 0, "defense_rate": 0.0,
		"speed": 10, "additional_speed": 0, "elemental_resistance": 1,
	},
}


static func experience_reward(enemy_size: int, chapter: int) -> int:
	# 기본 경험치에 챕터별 배율을 누적한 뒤 소수점을 버린다.
	return int(BASE_EXPERIENCE.get(enemy_size, 0) * pow(CHAPTER_EXPERIENCE_GROWTH, maxi(0, chapter - 1)))
