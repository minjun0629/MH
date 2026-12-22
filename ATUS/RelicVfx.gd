extends Node2D
## 각 효과를 고정된 크기의 프레임으로 잘라 한 번 재생한다.

const SHEETS := [
	preload("res://art/relic_vfx/01.png"), preload("res://art/relic_vfx/02.png"),
	preload("res://art/relic_vfx/03.png"), preload("res://art/relic_vfx/04.png"),
	preload("res://art/relic_vfx/05.png"), preload("res://art/relic_vfx/06.png"),
	preload("res://art/relic_vfx/water_shield.png"),
	preload("res://art/relic_vfx/reverse_compass.png"),
	preload("res://art/relic_vfx/dagger.png"),
	preload("res://art/relic_vfx/reverse_blade.png"),
	preload("res://art/relic_vfx/calamity_sword.png"),
	preload("res://art/relic_vfx/sin_sigil_spear.png"),
	preload("res://art/relic_vfx/silver_bell.png"),
	preload("res://art/relic_vfx/synergy_buff.png"),
]
const CELL := Vector2i(64, 64)
const SCREEN_CELL := Vector2i(128, 72)
const FRAME_COUNT := 8
const DEFAULT_FPS := 10.0
const CLIP := &"effect"
const EFFECTS := {
	&"wind": [0, 0, Vector2(32, 33)], &"sword": [0, 1, Vector2(32, 32)],
	&"shield": [0, 2, Vector2(32, 32)], &"soul": [0, 3, Vector2(32, 45)],
	&"fire_note": [1, 0, Vector2(40, 32)], &"water_note": [1, 1, Vector2(40, 32)],
	&"lightning_note": [1, 2, Vector2(40, 32)], &"ice_note": [1, 3, Vector2(40, 32)],
	&"shaft": [2, 0, Vector2(32, 57)], &"silver_rapier": [2, 1, Vector2(32, 57)],
	&"old_generator": [2, 2, Vector2(32, 32)], &"aksdon_ingot": [2, 3, Vector2(32, 57)],
	&"paupers_brick": [3, 0, Vector2(35, 49)], &"leaf": [3, 1, Vector2(32, 54)],
	&"bag": [3, 2, Vector2(32, 54)],
	&"bomb_flight": [4, 0, Vector2(32, 34)], &"bomb_burst": [4, 1, Vector2(32, 34)],
	&"gear": [4, 2, Vector2(32, 32)], &"mechanical_claw": [4, 3, Vector2(32, 40)],
	&"reverse_buff": [5, 0, Vector2(32, 57)], &"reverse_blade": [9, 0, Vector2(32, 32)],
	&"reverse_lock": [5, 2, Vector2(32, 36)], &"flame_brand": [5, 3, Vector2(32, 32)],
	&"water_shield": [6, 0, Vector2(32, 32)],
	&"reverse_compass": [7, 0, Vector2(64, 36)],
	&"dagger": [8, 0, Vector2(32, 32)],
	&"calamity_sword": [10, 0, Vector2(32, 32)],
	&"sin_sigil_spear": [11, 0, Vector2(32, 32)],
	&"silver_bell": [12, 0, Vector2(64, 64)],
	&"science_aura": [13, 0, Vector2(32, 57)],
	&"reverse_aura": [13, 1, Vector2(32, 57)],
	&"factory_aura": [13, 2, Vector2(32, 57)],
	&"jewelry_aura": [13, 3, Vector2(32, 57)],
	&"crusade_aura": [13, 4, Vector2(32, 57)],
	&"victory_aura": [13, 5, Vector2(32, 57)],
}
const AURAS := [&"science_aura", &"reverse_aura", &"factory_aura", &"jewelry_aura", &"crusade_aura", &"victory_aura"]
const NOTES := [&"fire_note", &"water_note", &"lightning_note", &"ice_note"]
const EFFECT_FPS := {&"old_generator": 16.0, &"dagger": 20.0, &"reverse_blade": 18.0,
	&"calamity_sword": 20.0, &"sin_sigil_spear": 24.0, &"silver_bell": 24.0}

var _clips: Dictionary[StringName, SpriteFrames] = {}


func play(id: StringName, point: Vector2, effect_scale := Vector2.ONE) -> AnimatedSprite2D:
	var spec: Array = EFFECTS[id]
	var frame_size := SCREEN_CELL if id == &"reverse_compass" else CELL
	if id == &"silver_bell":
		frame_size = Vector2i(128, 128)
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = _get_clip(id, spec[0], spec[1], frame_size)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.offset = Vector2(frame_size) * 0.5 - Vector2(spec[2])
	sprite.scale = effect_scale
	add_child(sprite)
	sprite.global_position = point.round()
	sprite.animation_finished.connect(sprite.queue_free)
	sprite.play(CLIP)
	return sprite


func play_compass(area: Rect2) -> AnimatedSprite2D:
	return play(&"reverse_compass", area.get_center(), area.size / Vector2(SCREEN_CELL))


func fly(id: StringName, from: Vector2, to: Vector2, impact: StringName = &"", factor := 1.8) -> void:
	await fly_series(id, from, to, 1, impact, factor)


func fly_series(id: StringName, from: Vector2, to: Vector2, count: int, impact: StringName = &"", factor := 1.8, on_arrival := Callable()) -> void:
	if count <= 0:
		return
	var repeat_ratio := clampf(float(count - 1) / 14.0, 0.0, 1.0)
	var interval := lerpf(0.093, 0.028, repeat_ratio)
	var duration := clampf(from.distance_to(to) / 1950.0, 0.14, 0.38) * lerpf(1.0, 0.59, repeat_ratio)
	if id in NOTES:
		interval = lerpf(0.155, 0.105, repeat_ratio)
		duration = clampf(from.distance_to(to) / 1650.0, 0.24, 0.42)
	elif id == &"bomb_flight":
		interval = lerpf(0.12, 0.075, repeat_ratio)
	var last_flight: Tween
	for index in count:
		last_flight = _launch(id, from, to, impact, factor, duration, on_arrival)
		if index + 1 < count:
			await get_tree().create_timer(interval).timeout
	await last_flight.finished


func _launch(id: StringName, from: Vector2, to: Vector2, impact: StringName, factor: float, duration: float, on_arrival: Callable) -> Tween:
	var projectile := play(id, from, Vector2.ONE * factor)
	# 프레임은 충분히 보이게 하고, 도착 시 비행 그림을 지워 타격과 맞춘다.
	projectile.speed_scale = 0.7 * FRAME_COUNT / (DEFAULT_FPS * duration)
	if id in NOTES:
		# 꼬리의 잔상이 음표 여러 개처럼 보이지 않도록 비행 중 음표 한 장을 유지한다.
		projectile.pause()
		projectile.frame = 0
	projectile.flip_h = to.x < from.x
	var flight := create_tween()
	flight.tween_property(projectile, "global_position", to.round(), duration)
	flight.tween_callback(func() -> void:
		projectile.queue_free()
		if impact != &"":
			play(impact, to, Vector2.ONE * 2.9)
		if on_arrival.is_valid():
			on_arrival.call()
	)
	return flight


func play_silver_bell(feet: Vector2, area: Rect2) -> void:
	# 일곱 번째 프레임의 반경 61px이 가장 먼 화면 모서리에 닿게 한다.
	var farthest := Vector2(
		maxf(absf(feet.x - area.position.x), absf(feet.x - area.end.x)),
		maxf(absf(feet.y - area.position.y), absf(feet.y - area.end.y))
	)
	var horizontal := Vector2(farthest.x, farthest.y / 0.55).length() / 61.0
	play(&"silver_bell", feet, Vector2(horizontal, horizontal * 0.55))


func spin_gear(point: Vector2) -> void:
	var effect := play(&"gear", point, Vector2.ONE * 1.35)
	effect.speed_scale = 3.4
	var spin := effect.create_tween()
	spin.tween_property(effect, "rotation", TAU, 0.20)


func _get_clip(id: StringName, sheet_index: int, row: int, frame_size: Vector2i) -> SpriteFrames:
	if _clips.has(id):
		return _clips[id]
	var frames := SpriteFrames.new()
	frames.add_animation(CLIP)
	frames.set_animation_loop(CLIP, false)
	frames.set_animation_speed(CLIP, 16.0 if id in AURAS else EFFECT_FPS.get(id, DEFAULT_FPS))
	for column in FRAME_COUNT:
		var texture := AtlasTexture.new()
		texture.atlas = SHEETS[sheet_index]
		texture.filter_clip = true
		texture.region = Rect2(column * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
		frames.add_frame(CLIP, texture)
	_clips[id] = frames
	return frames
