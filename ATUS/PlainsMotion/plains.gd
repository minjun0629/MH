extends Control

@export var cloud_speed := 2.0
@export var bird_speed := 7.0
@export var wind_speed := 12.0

const BASE := preload("base.png")
const CLOUDS := preload("clouds.png")
const BIRDS := preload("birds_motion.png")
const WIND := preload("wind_motion.png")
const SOURCE_SIZE := Vector2(384, 216)
const FOREGROUND_TOP := 57.0
var animation_time := 0.0
var offsets := Vector3.ZERO

func _process(delta: float) -> void:
	animation_time = fmod(animation_time + delta, 16.0)
	offsets += Vector3(cloud_speed, bird_speed, wind_speed) * delta
	offsets = offsets.posmod(384.0)
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(BASE, Rect2(Vector2.ZERO, size), false)
	draw_layer(CLOUDS, offsets.x, 0, -9.0)
	var tick := floori(animation_time * 12.0)
	draw_layer(BIRDS, offsets.y, tick % 64)
	# 바람 줄기는 잔디 위쪽의 공중에서만 움직인다.
	draw_layer(WIND, offsets.z, tick % 24, -30.0, 0.45)
	# 흙벽과 위아래 잔디는 마지막에 원본 좌표 그대로 그린다.
	var foreground := Rect2(0.0, FOREGROUND_TOP, SOURCE_SIZE.x, SOURCE_SIZE.y - FOREGROUND_TOP)
	var pixel_scale := size / SOURCE_SIZE
	draw_texture_rect_region(BASE, Rect2(foreground.position * pixel_scale, foreground.size * pixel_scale), foreground)

# 화면 양쪽에 같은 층을 이어 그려 경계를 통과하는 픽셀도 자연스럽게 표시하는 함수
func draw_layer(layer: Texture2D, offset: float, frame: int = 0, height_offset := 0.0, height_scale := 1.0) -> void:
	var x := floorf(offset) * size.x / 384.0
	var y := height_offset * size.y / 216.0
	var region := Rect2(Vector2i(frame % 8, floori(frame / 8.0)) * Vector2i(384, 216), Vector2(384, 216))
	for left in [x - size.x, x]:
		draw_texture_rect_region(layer, Rect2(Vector2(left, y), Vector2(size.x, size.y * height_scale)), region)
