extends Control
## A second forest line in the distance. Ripples belong to the field, not the HUD.
var game
var act := 1
var _t := 0.0
var _fade := 0.0
var _origin := Vector2.ZERO
var _tint := Color.WHITE
var _wave := 0.0
var _lines: Array[PackedVector2Array] = []


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(1152,648)
	var rng := RandomNumberGenerator.new()
	rng.seed = 47
	for i in 3:
		var pts := PackedVector2Array([Vector2(0,306)])
		var noise := 0.0
		for x in range(0,1153,6):
			noise = noise*0.85 + rng.randf_range(-4,4)
			var y := 138+i*44 + 23*sin(x*0.012+i*2)+noise
			pts.append(Vector2(x,roundf(y/3)*3))
			pts.append(Vector2(x+6,roundf(y/3)*3))
		pts.append(Vector2(1152,306))
		_lines.append(pts)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_wave = maxf(0,_wave-delta*1.25)
	_fade = maxf(0,_fade-delta*4.0)
	queue_redraw()


func pulse() -> void:
	_fade = 0.6


func wave(point: Vector2, color: Color) -> void:
	_origin = point
	_tint = color
	_wave = 1.0


func _draw() -> void:
	var night := act == 2
	if night:
		draw_rect(Rect2(0,0,1152,648),Color("#17204894"))
		for y in range(0,258,6):
			draw_rect(Rect2(0,y,1152,6),Color("#202145").lerp(Color("#856797"),float(y)/258.0))
		draw_circle(Vector2(711,146),40,Color("#ccb3ed"))
		draw_circle(Vector2(726,137),40,Color("#514772"))
	for i in 3:
		var palette := ["#84afa0","#608e84","#416f66"] if not night else ["#5e5184","#494574","#333669"]
		draw_colored_polygon(_lines[i],Color(palette[i]))
	for i in 72:
		var x := (i*1171+400) % 1221 - 30
		var y := 284 + roundi(sin(i*1.6)*15)
		var h := 18 + 16*(i%5)
		var c := Color("#212952") if night else Color("#345b53")
		draw_rect(Rect2(x-4,y-h,8,h+14),c)
		for j in 6:
			var width := (j+1)*4
			draw_rect(Rect2(x-width, y-h+j*h/9, width*2,h/3),c)
	draw_rect(Rect2(0,287,1152,20),Color("#222345") if night else Color("#577038"))
	draw_rect(Rect2(0,292,1152,6),Color("#63649b") if night else Color("#a0af4b"))
	if night:
		draw_rect(Rect2(0,306,1152,342),Color("#1f2454ac"))
	for i in (63 if night else 26):
		var x := fposmod(i*133.0+_t*(7+i%10),1160)
		var y := 121+(i*137)%280+sin(i+_t)*11
		var light := Color("#c8e1ff") if night else Color("#fff591")
		light.a = 0.4+0.32*sin(i+_t*1.73)
		draw_rect(Rect2(roundf(x),roundf(y),3,3),light)
	if game and game._player_actor.is_visible_in_tree():
		_shadow(game._player_actor.global_position,55)
		for enemy in game._enemies:
			if enemy.hp > 0 and enemy.is_visible_in_tree():
				var foot: Vector2 = enemy.image.get_global_rect().get_center()
				foot.y = enemy.image.get_global_rect().end.y-8
				if enemy.actor:
					foot = enemy.actor.global_position
				_shadow(foot,68 if enemy.rank == 2 else 51)
	if _wave > 0:
		for i in 3:
			var r := (1.0-_wave)*330-i*34
			if r>0:
				draw_arc(_origin,r,0,TAU,48,Color(_tint,_wave*0.85),5.0)
	if _fade > 0:
		draw_rect(Rect2(0,0,1152,648),Color(1,0.23,0.27,_fade*0.32))


func _shadow(foot: Vector2, half_width: int) -> void:
	var center := foot.round()
	for row in range(-3,4):
		var w := roundi(half_width * sqrt(1.0-pow(row/3.5,2)))
		draw_rect(Rect2(center.x-w, center.y+row*3-2,2*w,3),Color("#0c162b66"))
