extends RefCounted

# 기획 메모에서 계수가 비어 있는 효과의 테스트 값.
const DAGGER_RATIO := 0.25
const BOMB_RATIO := 0.25
const SOUL_ATTACK_PER_KILL := 2
const GEAR_DAMAGE_RATIO := 1.0
const GEAR_REPEAT_CHANCE_RATIO := 1.0
const SHAFT_ATTACK_RATIO := 0.25
const SYNERGY_NAME := "영과 과학"
const SYNERGY_COUNT := 3
const SYNERGY_CRIT := 5
const SYNERGY_CRIT_DAMAGE := 20
const SYNERGY_FIXED := 2
const CRIT_SYNERGY_RELICS := [&"wind", &"bag", &"sand", &"bomb", &"gear", &"shaft"]
const STARTER := &"wind"
const REVERSE_SYNERGY_NAME := "역전세계"
const REVERSE_SYNERGY_COUNT := 2
const REVERSE_RECHARGE := "역전세계 재충전"
const REVERSE_BLADE_RATIO := 1.2
const REVERSE_HP_COST := 10
const REVERSE_SPEED := {&"reverse_weight": 50, &"reverse_axle": 20}
const SCAR_RELICS := [
	&"reverse_compass", &"reverse_weight", &"reverse_clock_hand", &"reverse_blade",
	&"reverse_lock", &"reverse_axle", &"reverse_wooden_coffin",
]

const FACTORY_SYNERGY_NAME := "기계공장"
const FACTORY_SYNERGY_COUNT := 3
const FACTORY_RELICS := [&"rubber_belt", &"power_source", &"old_generator", &"mechanical_claw", &"factory_golem"]
const GENERATOR_SPEED_RATIO := 1.0
const CLAW_BIND_TURNS := 3

const JEWELRY_SYNERGY_NAME := "세인트 보석가게"
const JEWELRY_SYNERGY_COUNT := 3
const JEWELRY_SYNERGY_ATTACK := 3
const IMPERIAL_CROWN := &"saint_imperial_crown"
const IMPERIAL_CROWN_ATTACK := 10
const ABSLO_SWORD := &"saint_abslo_sword"
const ABSLO_ATTACK_RATIO := 0.50
const ELEMENTAL_ATTACK_STATS := [&"fire_attack", &"water_attack", &"lightning_attack", &"ice_attack"]
const ATTACK_STATS := [&"physical_attack", &"fire_attack", &"water_attack", &"lightning_attack", &"ice_attack"]

const CRUSADE_SYNERGY_NAME := "성전"
const CRUSADE_SYNERGY_COUNT := 3
const CRUSADE_RELICS := [
	&"aksdon_ingot", &"faith_talisman", &"catharsis_chain", &"grace", &"calamity_sword",
	&"golden_cross", &"silver_bullet", &"silver_bell", &"sin_sigil_spear",
]
const INGOT_ATTACK := 5
const CRUSADE_DEBUFF_TURNS := 2
const GRACE_RATIO := 1.0
const CROSS_TURNS := 2
const SILVER_BULLET_STACKS := 2
const BELL_FIXED_PER_STACK := 3
const SPEAR_RATIO_PER_STACK := 0.25

const VICTORY_SYNERGY_NAME := "승리의 시대"
const VICTORY_SYNERGY_COUNT := 3
const VICTORY_EXPERIENCE_RATIO := 1.5
const VICTORY_LEVEL_HEAL := 0.10
const VICTORY_RELICS := [
	&"flame_brand", &"gilded_piano", &"luxury_umbrella",
	&"paupers_brick", &"medal_of_honor", &"silver_rapier",
]
const FLAME_BRAND_RATIO := 1.5
const UMBRELLA_HP_RATIO := 0.20
const BRICK_DAMAGE_RATIO := 1.10
const RAPIER_ATTACK := 8
const RAPIER_SPEED := 5

const ITEMS := {
	&"wind": {
		"name": "칼바람 생성기", "max": 2, "tags": "처형 · 고정피해",
		"detail": "모든 적에게 고정피해 5. 피해 적용 후 체력 10 이하인 적 처형.",
		"lore": "방패로는 막지 못한다.", "effect": "전체 고정피해 및 처형",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_01_metal_box.png"),
	},
	&"sword": {
		"name": "호르비스 환영검", "max": 3, "tags": "적 처치 시 재충전 · 추가피해 · 고정피해",
		"detail": "이번 턴 고정피해 +1. 공격한 적에게 현재 고정피해의 1.5배를 추가로 준다. 적 처치 시 충전 +1.",
		"lore": "과거 호르비스가 갈구하던 전투법.", "effect": "고정피해 +1 · 환영검",
		"on_kill": true,
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_02_ice_blades.png"),
	},
	&"bag": {
		"name": "전파 가능 배낭", "max": 2, "tags": "재충전 · 원소 내성",
		"detail": "이번 턴 원소 내성 +5.", "lore": "자기장을 막아준다.",
		"effect": "원소 내성 +5",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_03_device_bag.png"),
	},
	&"sand": {
		"name": "모래바람 예측기", "max": 2, "tags": "재충전 · 보호막 · 불 원소 공격력",
		"detail": "이번 턴 받는 불 원소 피해를 막는다.", "lore": "사막에서 인기가 많다.",
		"effect": "불 원소 보호막",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_04_gauge.png"),
	},
	&"dagger": {
		"name": "크로보스 살생단검", "max": 2, "tags": "적 처치 시 재충전 · 처형 · 추가피해 · 원소 공격력",
		"detail": "이번 턴 공격한 적에게 원소 공격력 합의 %d%%로 추가피해를 주고, 남은 체력이 5 이하면 처형한다. 적 처치 시 충전 +1." % int(DAGGER_RATIO * 100),
		"lore": "크로보스가 이루어낸 최종비기.", "effect": "살생단검 · 처형", "on_kill": true,
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_05_purple_daggers.png"),
	},
	&"bomb": {
		"name": "전자기장 융합 폭발탄", "max": 15, "tags": "재충전 · 연속 사용 · 추가피해 · 불 원소 공격력 · 번개 원소 공격력",
		"detail": "이번 턴 공격 시 (불 + 번개 공격력)의 %d%% × 사용 횟수만큼 추가피해. 여러 번 선택할 수 있다." % int(BOMB_RATIO * 100),
		"lore": "괴물같은 무기.", "effect": "공격 시 폭발탄", "repeat": true,
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_06_stopwatch.png"),
	},
	&"soul": {
		"name": "혼 측정기", "max": 2, "tags": "물리 공격력",
		"detail": "이번 턴에 처치한 적 하나마다 물리 공격력 +%d." % SOUL_ATTACK_PER_KILL, "lore": "혼을 측정한다.",
		"effect": "혼 측정기",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_07_ghost_bottle.png"),
	},
	&"gear": {
		"name": "금빛 톱니바퀴", "max": 2, "tags": "추가피해 · 고정피해 · 치명타 확률",
		"detail": "이번 턴 공격 시 고정피해의 %d%%를 추가로 준다. 치명타 확률의 %d%%에 해당하는 확률로 한 번 더 발동한다." % [int(GEAR_DAMAGE_RATIO * 100), int(GEAR_REPEAT_CHANCE_RATIO * 100)],
		"lore": "한번 움직인 톱니는 멈추지 않는다.", "effect": "톱니바퀴 · 추가 발동",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_08_gold_gear.png"),
	},
	&"leaf": {
		"name": "선목 찻잎", "max": 3, "tags": "속도",
		"detail": "이번 턴 추가 속도 +5, 다음 턴 추가 속도 +10.", "lore": "선목은 산 정상에서만 자란다.",
		"effect": "추가 속도",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_09_leaf.png"),
	},
	&"shaft": {
		"name": "강화 축", "max": 2, "tags": "물리 공격력",
		"detail": "이번 턴 기본 물리 공격력의 %d%%만큼 물리 공격력이 오른다." % int(SHAFT_ATTACK_RATIO * 100),
		"lore": "대부분의 장치에 들어간다.", "effect": "강화 축",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/relic_10_metal_cylinder.png"),
	},
	&"reverse_compass": {
		"name": "역방향 나침반", "max": 1, "tags": REVERSE_RECHARGE + " · 방해효과",
		"detail": "이번 턴 플레이어의 선공과 후공을 뒤집는다.",
		"lore": "세계의 흠에서 발견됐다.", "effect": "이번 턴 선후공 교체",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_compass.png"),
	},
	&"reverse_weight": {
		"name": "역방향 무게추", "max": 1, "tags": REVERSE_RECHARGE + " · 속도",
		"detail": "이번 턴 추가 속도 +%d." % REVERSE_SPEED[&"reverse_weight"],
		"lore": "세계의 흠에서 올라왔다.", "effect": "이번 턴 추가 속도 +50",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_weight.png"),
	},
	&"reverse_clock_hand": {
		"name": "역방향 시계침", "max": 1, "tags": REVERSE_RECHARGE + " · 충전",
		"detail": "다음 턴 시작 시 충전이 부족한 다른 유물 하나의 충전을 무작위로 1 회복한다.",
		"lore": "세계의 흠에서 지나왔다.", "effect": "다음 턴 유물 충전 +1",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_clock_hand.png"),
	},
	&"reverse_blade": {
		"name": "역방향 칼날", "max": 1, "tags": REVERSE_RECHARGE + " · 추가공격 · 체력",
		"detail": "체력을 %d 잃는다. 이번 턴 공격할 때마다 현재 잃은 체력의 %d%%를 추가피해로 준다." % [REVERSE_HP_COST, int(REVERSE_BLADE_RATIO * 100)],
		"lore": "세계의 흠에서 이어졌다.", "effect": "잃은 체력의 120% 추가공격",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_blade.png"),
	},
	&"reverse_lock": {
		"name": "역방향 자물쇠", "max": 1, "tags": REVERSE_RECHARGE + " · 1회 사용제한 · 조건부 사용",
		"detail": "역방향 열쇠를 소지해야 사용할 수 있다. 사용한 턴이 끝나면 자물쇠와 열쇠의 충전이 0이 되고 정령 리바이스를 얻는다.",
		"lore": "세계의 흠에서 열렸다.", "effect": "이번 턴 종료 시 정령 리바이스 획득",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_lock.png"),
	},
	&"reverse_key": {
		"name": "역방향 열쇠", "max": 0, "tags": REVERSE_RECHARGE + " · 0회 사용제한",
		"detail": "역방향 자물쇠를 소지한 뒤 일반 보상에서 얻을 수 있다. 역방향 자물쇠와 함께 사용된다.",
		"lore": "세계의 흠에서 닫혔다.",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_key.png"),
	},
	&"spirit_revice": {
		"name": "정령 리바이스", "max": 1, "tags": "각인 · 충전",
		"detail": "각인대에서 충전 1을 소모해 각인한다. 이후 매 턴 시작 시 충전 가능한 역전세계 유물의 충전을 각각 1 회복한다.",
		"lore": "역전세계를 만들어냈다.",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/spirit_revice.png"),
	},
	&"reverse_axle": {
		"name": "역방향 축", "max": 1, "tags": REVERSE_RECHARGE + " · 체력 · 속도",
		"detail": "체력을 %d 잃고 이번 턴 추가 속도 +%d." % [REVERSE_HP_COST, REVERSE_SPEED[&"reverse_axle"]],
		"lore": "세계의 흠에서 멈췄다.", "effect": "이번 턴 추가 속도 +20",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_axle.png"),
	},
	&"reverse_wooden_coffin": {
		"name": "역방향 나무 관", "max": 1, "tags": REVERSE_RECHARGE + " · 체력",
		"detail": "이번 턴 받는 피해를 저장하고 다음 턴 시작 시 한 번에 받는다.",
		"lore": "세계의 흠에서 버렸다.", "effect": "받는 피해를 다음 턴으로 미룸",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/reverse_world/reverse_wooden_coffin.png"),
	},
	&"rubber_belt": {
		"name": "고무 벨트", "max": 2, "tags": "재충전 · 조건부 자동사용",
		"detail": "왼쪽과 오른쪽 칸의 기계공장 유물을 충전 소모 없이 발동한다. 충전이 0이어도 발동하며, 기계공장 시너지 활성화 시 다른 계열 유물도 발동할 수 있다.",
		"lore": "멈추지 않는 공장의 멈추지 않는 도로", "effect": "좌우 유물 발동",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/machine_factory/rubber_belt.png"),
	},
	&"power_source": {
		"name": "동력원", "max": 1, "tags": "충전",
		"detail": "대각선 네 칸의 기계공장 유물을 각각 1회 충전한다. 기계공장 시너지 활성화 시 다른 계열 유물도 충전할 수 있다.",
		"lore": "거대하고 웅장한 풍차", "effect": "대각선 유물 충전",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/machine_factory/power_source.png"),
	},
	&"old_generator": {
		"name": "구형 발전기", "max": 1, "tags": "속도 · 추가 발동",
		"detail": "이번 턴 번개 원소 공격력의 %d%%만큼 추가 속도가 오른다. 직접 사용하면 오른쪽 칸의 기계공장 유물 충전을 1 소모해 발동한다. 기계공장 시너지 활성화 시 다른 계열 유물도 발동할 수 있다." % int(GENERATOR_SPEED_RATIO * 100),
		"lore": "언제 터질지 모르는 짜릿한 장치", "effect": "이번 턴 추가 속도",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/machine_factory/old_generator.png"),
	},
	&"mechanical_claw": {
		"name": "기계 집게 손", "max": 1, "tags": "조건부 자동사용 · 방해효과 · 고정피해",
		"detail": "기계공장 유물에 의해 발동한다. 선택한 적에게 고정피해의 2배만큼 고정피해를 주고 %d턴간 행동을 막는다. 기계공장 시너지 활성화 시 직접 사용할 수 있다." % CLAW_BIND_TURNS,
		"lore": "무엇이든 놓아주지 않는다", "effect": "고정피해 · 바인드",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/machine_factory/mechanical_claw.png"),
	},
	&"factory_golem": {
		"name": "공장 골렘", "max": 1, "tags": "각인 · 추가피해 · 고정피해",
		"detail": "각인대에서 충전 1을 소모해 각인한다. 각인 후 공격할 때마다 이번 턴 유물 발동 횟수만큼 고정피해를 추가로 준다.",
		"lore": "끝 없이 움직인다", "effect": "유물 발동 횟수만큼 추가 고정피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/machine_factory/factory_golem.png"),
	},
	&"saint_ruby_ring": {
		"name": "세인트 루비반지", "max": 1, "tags": "각인 · 불 원소 공격력",
		"imprint_stat": &"fire_attack", "imprint_amount": 5,
		"detail": "각인 시 불 원소 공격력 +5.", "lore": "세인트 보석가게",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_ruby_ring.png"),
	},
	&"saint_sapphire_ring": {
		"name": "세인트 사파이어반지", "max": 1, "tags": "각인 · 물 원소 공격력",
		"imprint_stat": &"water_attack", "imprint_amount": 5,
		"detail": "각인 시 물 원소 공격력 +5.", "lore": "세인트 보석가게",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_sapphire_ring.png"),
	},
	&"saint_topaz_ring": {
		"name": "세인트 토파즈반지", "max": 1, "tags": "각인 · 번개 원소 공격력",
		"imprint_stat": &"lightning_attack", "imprint_amount": 5,
		"detail": "각인 시 번개 원소 공격력 +5.", "lore": "세인트 보석가게",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_topaz_ring.png"),
	},
	&"saint_diamond_ring": {
		"name": "세인트 다이아몬드반지", "max": 1, "tags": "각인 · 얼음 원소 공격력",
		"imprint_stat": &"ice_attack", "imprint_amount": 5,
		"detail": "각인 시 얼음 원소 공격력 +5.", "lore": "세인트 보석가게",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_diamond_ring.png"),
	},
	&"saint_silver_ring": {
		"name": "세인트 은 반지", "max": 1, "tags": "각인 · 물리 공격력",
		"imprint_stat": &"physical_attack", "imprint_amount": 3,
		"detail": "각인 시 물리 공격력 +3.", "lore": "세인트 보석가게",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_silver_ring.png"),
	},
	IMPERIAL_CROWN: {
		"name": "세인트 황실 보석 왕관", "max": 1, "tags": "각인 · 모든 공격력",
		"imprint_stat": &"all", "imprint_amount": IMPERIAL_CROWN_ATTACK,
		"detail": "세인트 보석가게 시너지 활성화 시 등장. 각인 시 모든 공격력 +%d." % IMPERIAL_CROWN_ATTACK, "lore": "세인트 보석가게 프리미엄 상품",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_imperial_crown.png"),
	},
	&"saint_abslo_sword": {
		"name": "세인트 압슬로 소드", "max": 1, "tags": "각인 · 모든 공격력",
		"imprint_stat": &"", "imprint_amount": 0,
		"detail": "각인 후 현재 네 원소 공격력 합계의 %d%%만큼 물리 공격력이 증가한다." % int(ABSLO_ATTACK_RATIO * 100), "lore": "수십 개의 보석이 박힌 사치스러운 검",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/saint_jewelry/saint_abslo_sword.png"),
	},
	&"aksdon_ingot": {
		"name": "악스돈 주괴", "max": 3, "tags": "물리 공격력",
		"detail": "이번 턴 물리 공격력 +%d." % INGOT_ATTACK, "lore": "악마의 금속이라 불리는 금속. 제사 물건을 만드는데 주로 사용했다.", "effect": "이번 턴 물리 공격력 증가",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/aksdon_ingot.png"),
	},
	&"faith_talisman": {
		"name": "신앙의 부적", "max": 2, "tags": "방해제거",
		"detail": "플레이어의 방해 효과를 모두 제거한다. 빙결이나 잠듦 중에도 사용할 수 있다.", "lore": "평생을 바쳐 기도했지만 남은 건 이거 한 장 뿐이야.", "effect": "플레이어 방해 효과 제거",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/faith_talisman.png"),
	},
	&"catharsis_chain": {
		"name": "카타르시스 쇠약의 사슬", "max": 3, "tags": "재충전 · 방해효과",
		"detail": "선택한 적에게 방어력 감소를 %d턴 부여한다. 고정 방어력 -5. 중첩은 지속시간이 끝날 때 이어진다." % CRUSADE_DEBUFF_TURNS, "lore": "지옥불로 제련되어 닿자마자 피부가 타오른다.", "effect": "고정 방어력 감소",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/catharsis_chain.png"),
	},
	&"grace": {
		"name": "은총", "max": 6, "tags": "재충전 · 방해효과 · 물리 공격력",
		"detail": "선택한 적에게 물리 공격력의 %d%%만큼 물리 피해를 준 뒤 명중률 감소를 %d턴 부여한다. 명중률 -30%%p. 중첩은 지속시간이 끝날 때 이어진다." % [int(GRACE_RATIO * 100), CRUSADE_DEBUFF_TURNS], "lore": "동포들의 피로 도금된 총은 더 이상 기도는 필요 없다.", "effect": "물리 피해 · 명중률 감소",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/grace.png"),
	},
	&"calamity_sword": {
		"name": "재앙검", "max": 1, "tags": "1회 사용 제한 · 추가피해",
		"detail": "이번 턴 공격할 때마다 물리와 네 원소 공격력 합계만큼 추가 고정 피해를 준다. 여정에서 한 번만 발동한다.", "lore": "세상의 종결을 막기 위해 제작되었다.", "effect": "공격할 때마다 모든 공격력 합계만큼 추가 고정 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/calamity_sword.png"),
	},
	&"golden_cross": {
		"name": "금색 십자가", "max": 3, "tags": "재충전 · 방해효과",
		"detail": "이번 턴 모든 적의 시간 제한이 있는 방해 효과를 %d턴 연장한다." % CROSS_TURNS, "lore": "신앙심과 함께한다.", "effect": "적 방해 효과 지속시간 연장",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/golden_cross.png"),
	},
	&"silver_bullet": {
		"name": "은탄", "max": 1, "tags": "방해효과",
		"detail": "이번 턴 적에게 방해 효과를 부여할 때 중첩 +%d." % SILVER_BULLET_STACKS, "lore": "한 때 기도받았다.", "effect": "이번 턴 방해 효과 중첩 증가",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/silver_bullet.png"),
	},
	&"silver_bell": {
		"name": "은 종", "max": 1, "tags": "추가피해 · 고정피해",
		"detail": "선택한 적의 모든 방해 효과를 제거하고 제거한 중첩당 고정 피해 %d를 준다." % BELL_FIXED_PER_STACK, "lore": "아침을 알리는 종은 이제 없다.", "effect": "제거한 중첩에 비례한 고정 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/silver_bell.png"),
	},
	&"sin_sigil_spear": {
		"name": "죄악 심벌의 창", "max": 1, "tags": "방해효과 · 물리 공격력",
		"detail": "선택한 적에게 방해 효과 중첩 하나당 현재 물리 공격력의 %d%%만큼 물리 피해를 준다." % int(SPEAR_RATIO_PER_STACK * 100), "lore": "결국 창은 동포를 향했다.", "effect": "대상의 방해 효과 중첩 비례 물리 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/crusade/sin_sigil_spear.png"),
	},
	&"flame_brand": {
		"name": "화염낙인", "max": 3, "tags": "방해 효과 · 불 원소 공격력",
		"detail": "모든 적에게 화상을 부여한다. 이미 화상 상태였던 적에게는 불 원소 공격력의 150%만큼 불 피해를 준다.",
		"lore": "패배자에게 부여되는 따뜻한 낙인", "effect": "전체 화상 · 기존 화상 대상에 불 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/flame_brand.png"),
	},
	&"gilded_piano": {
		"name": "도금된 피아노", "max": 15, "tags": "연속 사용 · 원소 피해", "repeat": true,
		"detail": "선택한 적에게 해당 원소 공격력의 100%만큼 피해를 준다. 가방의 왼쪽 1~4열은 불/물/번개/얼음, 5~8열은 같은 순서가 반복된다.",
		"lore": "언제나 맑고 청아한 소리가 난다", "effect": "가방 위치에 따른 원소 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/gilded_piano.png"),
	},
	&"luxury_umbrella": {
		"name": "명품 우산", "max": 3, "tags": "재충전 · 보호막 · 체력 · 물 원소 공격력",
		"detail": "최대 체력의 20%만큼 물 원소 보호막을 얻는다. 보호막은 물 피해를 흡수하며 전투가 끝날 때까지 유지된다.",
		"lore": "비가 자주 오던 때에는 하루 백만개도 팔렸다", "effect": "물 원소 보호막",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/luxury_umbrella.png"),
	},
	&"paupers_brick": {
		"name": "가난한 자의 벽돌", "max": 1, "tags": "물리 공격력",
		"detail": "선택한 적에게 현재 물리 공격력의 110%만큼 물리 피해를 준다.",
		"lore": "가난한 자의 원성이 담겨있다", "effect": "선택한 적에게 물리 피해",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/paupers_brick.png"),
	},
	&"medal_of_honor": {
		"name": "명예 훈장", "max": 1, "tags": "각인 · 경험치",
		"detail": "각인 후 전투에서 승리할 때마다 현재 챕터의 중형 적 한 마리만큼 추가 경험치를 얻는다.",
		"lore": "전쟁 영웅만이 받을 수 있다는 훈장", "effect": "전투 승리 시 추가 경험치",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/medal_of_honor.png"),
	},
	&"silver_rapier": {
		"name": "은색 레이피어", "max": 2, "tags": "속도 · 물리 공격력",
		"detail": "이번 턴 물리 공격력 +8, 추가 속도 +5.",
		"lore": "귀족들이 사용했다", "effect": "물리 공격력 +8 · 추가 속도 +5",
		"icon": preload("res://ATUS_Final_Assets/assets/relics/age_of_victory/silver_rapier.png"),
	},
}

static func has_tag(id: StringName, tag: String) -> bool:
	return String(ITEMS[id].tags).split(" · ").has(tag)



static func is_reverse(id: StringName) -> bool:
	return id in SCAR_RELICS or id in [&"reverse_key", &"spirit_revice"]


static func is_jewelry(id: StringName) -> bool:
	return ITEMS.get(id, {}).has("imprint_stat")


static func synergy_group(id: StringName) -> String:
	if is_reverse(id):
		return REVERSE_SYNERGY_NAME
	if id in FACTORY_RELICS:
		return FACTORY_SYNERGY_NAME
	if is_jewelry(id):
		return JEWELRY_SYNERGY_NAME
	if id in CRUSADE_RELICS:
		return CRUSADE_SYNERGY_NAME
	if id in VICTORY_RELICS:
		return VICTORY_SYNERGY_NAME
	return SYNERGY_NAME
