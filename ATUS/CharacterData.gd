extends RefCounted

# 체력과 방어 능력치
var max_hp: int = 30
var hp: int = 30
var defense: int = 3
var defense_rate: float = 0.01
var elemental_resistance: int = 1

# 물리, 원소, 고정 피해 능력치
var physical_attack: int = 9
var fire_attack: int = 4
var water_attack: int = 4
var lightning_attack: int = 4
var ice_attack: int = 4
var fixed_damage: int = 0

# 속도와 치명타 능력치
var speed: int = 10
var additional_speed: int = 0
var critical_chance: int = 5
var critical_damage: int = 20

const FIRST_LEVEL_EXPERIENCE := 10
const LEVEL_EXPERIENCE_GROWTH := 1.5
const LEVEL_HEAL_RATIO := 0.10

var level := 1
var experience := 0


func experience_to_level_up() -> int:
	return int(FIRST_LEVEL_EXPERIENCE * pow(LEVEL_EXPERIENCE_GROWTH, level - 1))


func gain_experience(amount: int, extra_heal_ratio := 0.0) -> void:
	experience += maxi(0, amount)
	var required := experience_to_level_up()
	# 한 번에 여러 레벨이 오를 때도 남은 경험치를 다음 레벨로 넘긴다.
	while experience >= required:
		experience -= required
		level += 1
		hp = mini(max_hp, hp + floori(max_hp * (LEVEL_HEAL_RATIO + extra_heal_ratio)))
		required = experience_to_level_up()


func add_fragment_bonus(stat: StringName, amount: int) -> void:
	# 최대 체력이 늘어날 때 현재 체력도 같은 양만큼 늘린다.
	set(stat, int(get(stat)) + amount)
	if stat == &"max_hp":
		hp += amount
