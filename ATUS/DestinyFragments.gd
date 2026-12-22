extends RefCounted

const SET_SIZE := 5
const STARTER_OPTIONS := 3
const REWARD_OPTION_CHANCE := 0.10
const ITEMS := {
	&"strength": {
		"name": "힘의",
		"stat": &"physical_attack", "stat_name": "물리 공격력", "amount": 5,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/strength.png"),
	},
	&"flame": {
		"name": "타오르는",
		"stat": &"fire_attack", "stat_name": "불 원소 공격력", "amount": 4,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/flame.png"),
	},
	&"calm": {
		"name": "잔잔한",
		"stat": &"water_attack", "stat_name": "물 원소 공격력", "amount": 4,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/calm.png"),
	},
	&"splendid": {
		"name": "화려한",
		"stat": &"lightning_attack", "stat_name": "번개 원소 공격력", "amount": 4,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/splendid.png"),
	},
	&"radiant": {
		"name": "찬란했던",
		"stat": &"ice_attack", "stat_name": "얼음 원소 공격력", "amount": 4,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/radiant.png"),
	},
	&"guardian": {
		"name": "수호의",
		"stat": &"defense", "stat_name": "고정 방어력", "amount": 1,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/guardian.png"),
	},
	&"vitality": {
		"name": "강인한",
		"stat": &"max_hp", "stat_name": "최대 체력", "amount": 5,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/vitality.png"),
	},
	&"swift": {
		"name": "신속한",
		"stat": &"additional_speed", "stat_name": "추가 속도", "amount": 4,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/swift.png"),
	},
	&"keen": {
		"name": "예리한",
		"stat": &"critical_chance", "stat_name": "치명타 확률", "amount": 5,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/keen.png"),
	},
	&"wicked": {
		"name": "사악한",
		"stat": &"critical_damage", "stat_name": "치명타 피해", "amount": 10,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/wicked.png"),
	},
	&"diligent": {
		"name": "성실한",
		"stat": &"fixed_damage", "stat_name": "고정 피해", "amount": 2,
		"icon": preload("res://ATUS_Final_Assets/assets/destiny_fragments/diligent.png"),
	},
}


static func bonus_text(id: StringName, count: int = 1) -> String:
	var item: Dictionary = ITEMS[id]
	var unit := "%" if item.stat in [&"critical_chance", &"critical_damage"] else ""
	return "%s +%d%s" % [item.stat_name, item.amount * count, unit]
