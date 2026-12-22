# 아투스 6일차 전투 UI 에셋 연결표

현재 프로젝트는 Godot 4.7.2에서 실행하는 GDScript 프로젝트야. main.tscn의 TopUI 아래에 PlayerActor와 SelectedEnemyHpBar를 두고, 실제 적 슬롯은 main.gd의 _spawn_enemy()에서 생성해. EnemyImage가 클릭을 받고 자식 AnimatedSprite2D가 제자리에서 대기 동작을 재생해. _update_target_panel()이 선택된 적의 hp와 max_hp를 표시해.

## 동작과 연결 위치

아래 경로는 res://ATUS_Final_Assets/ 기준이야. 경로별 프레임 순서와 시간을 최종 에셋 문서와 PNG에서 확인했어. 첫 묶음은 대기를 재생하고, 공격 프레임은 제공 SpriteFrames의 종속 파일로 포함돼. 나머지 효과와 지도 경로는 전체 에셋 ZIP을 기준으로 적었어.

| 에셋·용도 | 프레임 폴더 | 노드·연결 위치 | 프레임 수 · 원점(x, y) |
|---|---|---|---|
| 플레이어 대기 | `assets/characters/player/idle/` | 플레이어의 PlayerActor | 8장 · (256, 452) |
| 플레이어 올려베기 · 기본 공격 | `assets/characters/player/attack_up/` | 플레이어의 PlayerActor | 8장 · (256, 452) |
| 플레이어 가로 2연격 · 강공격 | `assets/characters/player/heavy_double_slash/` | 플레이어의 PlayerActor | 8장 · (256, 452) |
|  베기 피격 효과 | `assets/effects/common/slash_hit/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 6장 · (256, 256) |
|  투척 피격의 작은 파열 | `assets/effects/common/throw_hit/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 6장 · (256, 256) |
|  독립 돌 투사체 소멸 | `assets/effects/common/stone_fade/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 6장 · (256, 256) |
| 곰 방패병 대기 | `assets/characters/enemies/bear_shield/idle/` | 일반 전투의 첫 EnemyImage | 8장 · (192, 288) |
| 곰 방패병 방패 휘두르기 | `assets/characters/enemies/bear_shield/shield_bash/` | 일반 전투의 첫 EnemyImage | 8장 · (192, 288) |
| 곰 방패병 방패 휘두르기 · 효과 레이어 | `assets/effects/enemy_actions/bear_shield/shield_bash/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 곰 방패병 방패 휘두르기 · 효과 합성본 | `variants/enemies_with_fx/bear_shield/shield_bash/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 곰 투척병 대기 | `assets/characters/enemies/bear_thrower/idle/` | 일반 전투의 두 번째 EnemyImage | 8장 · (192, 288) |
| 곰 투척병 돌 던지기 | `assets/characters/enemies/bear_thrower/throw_stone/` | 일반 전투의 두 번째 EnemyImage | 8장 · (192, 288) |
| 곰 투척병 돌 던지기 · 효과 레이어 | `assets/effects/enemy_actions/bear_thrower/throw_stone/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 곰 투척병 돌 던지기 · 효과 합성본 | `variants/enemies_with_fx/bear_thrower/throw_stone/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 래서판다 암살자 대기 | `assets/characters/enemies/red_panda/idle/` | 강적 전투의 두 번째 EnemyImage | 8장 · (192, 288) |
| 래서판다 암살자 발톱 2연격 | `assets/characters/enemies/red_panda/double_claw/` | 강적 전투의 두 번째 EnemyImage | 8장 · (192, 288) |
| 래서판다 암살자 발톱 2연격 · 효과 레이어 | `assets/effects/enemy_actions/red_panda/double_claw/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 래서판다 암살자 발톱 2연격 · 효과 합성본 | `variants/enemies_with_fx/red_panda/double_claw/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 북극곰 용병 대기 | `assets/characters/enemies/polar_bear/idle/` | 강적 전투의 첫 EnemyImage | 8장 · (192, 288) |
| 북극곰 용병 대검 크게 휘두르기 | `assets/characters/enemies/polar_bear/greatsword/` | 강적 전투의 첫 EnemyImage | 8장 · (192, 288) |
| 북극곰 용병 대검 크게 휘두르기 · 효과 레이어 | `assets/effects/enemy_actions/polar_bear/greatsword/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 북극곰 용병 대검 크게 휘두르기 · 효과 합성본 | `variants/enemies_with_fx/polar_bear/greatsword/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 판다 대장 대기 | `assets/characters/enemies/panda_boss/idle/` | 평원 보스용. 챕터 지도 연결 단계에서 배치 | 8장 · (192, 288) |
| 판다 대장 궁극기 함성 | `assets/characters/enemies/panda_boss/roar/` | 평원 보스용. 챕터 지도 연결 단계에서 배치 | 8장 · (192, 288) |
| 판다 대장 궁극기 함성 · 효과 레이어 | `assets/effects/enemy_actions/panda_boss/roar/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 판다 대장 궁극기 함성 · 효과 합성본 | `variants/enemies_with_fx/panda_boss/roar/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 판다 대장 죽창 꺼내 던지기 | `assets/characters/enemies/panda_boss/throw_javelin/` | 평원 보스용. 챕터 지도 연결 단계에서 배치 | 8장 · (192, 288) |
| 판다 대장 죽창 꺼내 던지기 · 효과 레이어 | `assets/effects/enemy_actions/panda_boss/throw_javelin/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 판다 대장 죽창 꺼내 던지기 · 효과 합성본 | `variants/enemies_with_fx/panda_boss/throw_javelin/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 판다 대장 지진 발 구르기 | `assets/characters/enemies/panda_boss/stomp/` | 평원 보스용. 챕터 지도 연결 단계에서 배치 | 8장 · (192, 288) |
| 판다 대장 지진 발 구르기 · 효과 레이어 | `assets/effects/enemy_actions/panda_boss/stomp/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 판다 대장 지진 발 구르기 · 효과 합성본 | `variants/enemies_with_fx/panda_boss/stomp/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
| 판다 대장 대나무 크게 휘두르기 | `assets/characters/enemies/panda_boss/bamboo_swing/` | 평원 보스용. 챕터 지도 연결 단계에서 배치 | 8장 · (192, 288) |
| 판다 대장 대나무 크게 휘두르기 · 효과 레이어 | `assets/effects/enemy_actions/panda_boss/bamboo_swing/` | 분리 효과를 쓸 때 액터와 같은 프레임을 쓰는 AnimatedSprite2D | 8장 · (192, 288) |
| 판다 대장 대나무 크게 휘두르기 · 효과 합성본 | `variants/enemies_with_fx/panda_boss/bamboo_swing/` | 제공 적 씬의 AnimatedSprite2D. 몸과 효과가 함께 들어 있음 | 8장 · (192, 288) |
|  큰 베기 궤적 | `assets/effects/common/slash_sweep/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 8장 · (80, 80) |
|  지진 충격파 | `assets/effects/common/ground_sweep/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 8장 · (80, 80) |
|  함성 충격파 | `assets/effects/common/roar_sweep/` | 피격점 또는 바닥의 AnimatedSprite2D. 다음 묶음에서 연결 | 8장 · (80, 80) |

## 정적 이미지와 UI

| 에셋·용도 | 이미지 경로 | 연결 위치 | 크기 · 원점 |
|---|---|---|---|
| 플레이어 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/player.png` | 정적 초상용 Sprite2D 후보 | 512×512 · (256, 452) |
| 곰 방패병 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/bear_shield.png` | 정적 초상용 Sprite2D 후보 | 384×384 · (192, 288) |
| 곰 투척병 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/bear_thrower.png` | 정적 초상용 Sprite2D 후보 | 384×384 · (192, 288) |
| 래서판다 암살자 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/red_panda.png` | 정적 초상용 Sprite2D 후보 | 384×384 · (192, 288) |
| 북극곰 용병 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/polar_bear.png` | 정적 초상용 Sprite2D 후보 | 384×384 · (192, 288) |
| 판다 대장 최종 대기 첫 프레임 · 정적 표시 | `assets/characters/static/panda_boss.png` | 정적 초상용 Sprite2D 후보 | 384×384 · (192, 288) |
| 곰 투척병 돌 단독 투사체 | `assets/projectiles/stone.png` | 투사체 Sprite2D 후보 | 14×13 · (7.0, 6.5) |
| 판다 대장 죽창 단독 투사체 | `assets/projectiles/javelin.png` | 투사체 Sprite2D 후보 | 70×9 · (35.0, 4.5) |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_01_metal_box.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_02_ice_blades.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_03_device_bag.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_04_gauge.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_05_purple_daggers.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_06_stopwatch.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_07_ghost_bottle.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_08_gold_gear.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_09_leaf.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 기존 유물 10종의 입체 음영 보강 최종 아이콘. 공식 유물 효과는 게임 데이터로 연결. | `assets/relics/relic_10_metal_cylinder.png` | RelicSlot/RelicIcon. 정식 유물 대응 확정 후 연결 | 48×48 · — |
| 닫혔을 때도 보이는 인벤토리 손잡이 | `assets/ui/inventory/handle.png` | BottomUI/InventoryHandle | 96×24 · — |
| 위아래 슬라이드 인벤토리 패널 본체 | `assets/ui/inventory/panel_body.png` | BottomUI/InventoryPanel | 552×166 · — |
| 유물 인벤토리 슬롯 1개 | `assets/ui/inventory/slot.png` | RelicSlot의 Panel | 60×60 · — |
| 전투 필드 랜덤 장식 · 작은 둥근 나무 | `assets/environment/flora/trees/tree_round.png` | 전투 배경 자식 Sprite2D | 64×64 · (32, 56) |
| 전투 필드 랜덤 장식 · 작은 침엽수 | `assets/environment/flora/trees/tree_pine.png` | 전투 배경 자식 Sprite2D | 64×64 · (32, 56) |
| 전투 필드 랜덤 장식 · 작은 묘목 | `assets/environment/flora/trees/tree_sapling.png` | 전투 배경 자식 Sprite2D | 64×64 · (32, 56) |
| 전투 필드 랜덤 장식 · 하얀 들꽃 | `assets/environment/flora/flowers/flower_white.png` | 전투 배경 자식 Sprite2D | 24×24 · (12, 20) |
| 전투 필드 랜덤 장식 · 노란 들꽃 | `assets/environment/flora/flowers/flower_yellow.png` | 전투 배경 자식 Sprite2D | 24×24 · (12, 20) |
| 전투 필드 랜덤 장식 · 분홍 들꽃 | `assets/environment/flora/flowers/flower_pink.png` | 전투 배경 자식 Sprite2D | 24×24 · (12, 20) |
| 전투 필드 랜덤 장식 · 보라 들꽃 | `assets/environment/flora/flowers/flower_purple.png` | 전투 배경 자식 Sprite2D | 24×24 · (12, 20) |
| 분기 지도용 · 평원 지도 배경 | `assets/world_map/plains/background/plains_overhead.png` | 지도 배경 Sprite2D | 1280×720 · (0, 0) |
| 분기 지도용 · 동그란 잔디 방 | `assets/world_map/plains/rooms/room_grass.png` | 지도 방 Sprite2D | 128×128 · (64.0, 64.0) |
| 분기 지도용 · 기본 전투 | `assets/world_map/plains/events/event_battle.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |
| 분기 지도용 · 강적 전투 | `assets/world_map/plains/events/event_elite.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |
| 분기 지도용 · 보스 전투 | `assets/world_map/plains/events/event_boss.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |
| 분기 지도용 · 운명 기억대 | `assets/world_map/plains/events/event_destiny.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |
| 분기 지도용 · 세계의 흠 | `assets/world_map/plains/events/event_world_scar.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |
| 분기 지도용 · 세계수 코어 | `assets/world_map/plains/events/event_world_tree.png` | 방 아래 EventIcon | 64×64 · (32.0, 32.0) |

별도 평원 전투 배경은 res://art/ATUS_plains_combat.png이고 크기는 1152×648이야. 전투 배경 TextureRect에 연결했어. 제작 부위 45개는 extras/rig_parts/에 있고 미리보기는 preview/에 있어.

유물 10종은 정식 대응표가 생기면 기존 유물 데이터에 연결해. 지금은 6일차의 테스트 유물 세 개로 선택·연속 사용·자동 사용·충전 표시를 확인할 수 있어.
