extends Control
## A little pixel landscape. The static planes are baked once per game session.
const SIZE := Vector2i(576, 324)
const PEAKS := [Color("#806681"), Color("#514e72"), Color("#303e60")]
const WATER := Color("#465679")
static var _land: ImageTexture
var _rng := RandomNumberGenerator.new()
var _canvas: Image
var _motes: Array[Vector3] = []
var _clock := 0.0
var _tick := 0


func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	_rng.seed = 9012
	if not _land:
		_paint()
	_rng.seed = 637
	for i in 87:
		_motes.append(Vector3(_rng.randi_range(8, 1140), _rng.randi_range(0, 642), _rng.randf_range(0, TAU)))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_clock += delta
	if _tick != floori(_clock * 15):
		_tick = floori(_clock * 15)
		queue_redraw()


func _draw() -> void:
	draw_texture_rect(_land, Rect2(0, 0, 1152, 648), false)
	for i in _motes.size():
		var star := _motes[i]
		var position_2d := Vector2(star.x, star.y)
		var strength := 0.5 + 0.5 * sin(_clock * 1.9 + star.z)
		if star.y < 315:
			if star.x < 446 and star.y > 60:
				continue
			var tint := Color(1.0, 0.95, 0.76, strength * 0.9)
			draw_rect(Rect2(position_2d, Vector2(2, 2)), tint)
			if i % 4 == 0 and strength > 0.66:
				draw_rect(Rect2(position_2d - Vector2(4,0), Vector2(10,2)), tint)
				draw_rect(Rect2(position_2d - Vector2(0,6), Vector2(2,14)), tint)
		else:
			position_2d.x = fposmod(star.x + _clock * (8.0 + star.z), 1152)
			position_2d.y += sin(_clock * 0.6 + star.z) * 13
			var tint := Color(1.0, 0.86, 0.43, 0.25 + strength * 0.7)
			draw_rect(Rect2(position_2d.round() - Vector2(2,2), Vector2(8,8)), Color(tint, 0.09))
			draw_rect(Rect2(position_2d.round(), Vector2(3,3)), tint)


func _box(x: int, y: int, w: int, h: int, c: Color) -> void:
	if w <= 0 or h <= 0:
		return
	var r := Rect2i(x,y,w,h).intersection(Rect2i(Vector2i.ZERO, SIZE))
	if r.has_area():
		_canvas.fill_rect(r,c)


func _cloud(x: int, y: int, w: int, h: int, tint: Color, edge: Color) -> void:
	for i in 17:
		var cx := _rng.randi_range(-w, w)
		var thick := _rng.randi_range(1, h)
		var span := _rng.randi_range(6, 22)
		_box(x + cx, y - thick, span, thick, tint)
		_box(x + cx, y, span + 1, 1, edge)
	_box(x-w-14, y-1, w*2+30, 2, edge)
	_box(x-w+3, y+3, w, 1, edge)


func _pine(x: int, foot: int, height: int, c: Color, highlight := Color.TRANSPARENT) -> void:
	var trunk := maxi(1, height / 24)
	_box(x-trunk, foot-height, trunk*2, height, c)
	for j in 7:
		var start := foot-height+height*j/10
		var depth := height*(j+4)/32+2
		for dy in range(depth):
			var radius := maxi(1, dy * 2 / 3 + _rng.randi_range(-1,1))
			var left := x - radius
			_box(left, start + dy, 2 * radius + 1, 1, c)
			if highlight.a > 0 and dy % 3 == 1:
				_box(left, start + dy, 1 + radius/4, 1, highlight)


func _tower(x: int, foot: int, w: int, h: int, c: Color) -> void:
	_box(x-w/2, foot-h, w, h+3, c)
	_box(x-w/2-2,foot-h+3,w+4,3,c)
	for j in range(w+4):
		_box(x-j/2,foot-h-w-2+j,j+1,1,c)
	_box(x,foot-h-w-9,1,10,c)
	_box(x+1,foot-h-w-9,9,3,Color("#de8263"))
	for y in range(foot-h+8, foot-3, 8):
		_box(x-1,y,2,4,Color("#ffc971"))


func _paint() -> void:
	_canvas = Image.create_empty(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)
	var sky := Gradient.new()
	sky.colors = PackedColorArray([Color("#151d40"),Color("#344779"),Color("#9a6e93"),Color("#ffac79"),Color("#ffdf93")])
	sky.offsets = PackedFloat32Array([0,0.3,0.63,0.85,1])
	for y in 202:
		var c := sky.sample(float(y / 3 * 3)/202.0)
		_box(0, y, SIZE.x, 1, c)
		var dy := y - 104
		for radius in [75, 59, 48, 41]:
			if abs(dy) > radius:
				continue
			var dx := roundi(sqrt(float(radius * radius - dy * dy)))
			var sun := Color("#fff3bc")
			_box(418-dx, y, 2*dx+1, 1, sun if radius == 41 else c.lerp(sun, 0.12 if radius == 75 else (0.23 if radius == 59 else 0.39)))
	for point in [Vector2i(398,88),Vector2i(434,109),Vector2i(433,76),Vector2i(400,121),Vector2i(411,81)]:
		_box(point.x,point.y,5,3,Color("#ffe7a4"))
	_cloud(329, 90, 26, 6, Color("#986689"),Color("#e59681"))
	_cloud(481, 115, 47, 8, Color("#ce8293"),Color("#ffc389"))
	_cloud(278, 128, 65, 7, Color("#c98593"),Color("#fbbb88"))
	_cloud(64, 107, 52, 9, Color("#b07992"),Color("#f2a281"))
	_cloud(512, 58, 34, 5, Color("#6b5684"),Color("#a77693"))
	_cloud(180, 69, 36, 5, Color("#644f7b"),Color("#9e7294"))
	# Stepped ridges, a distant keep, then the last glints on the water.
	for i in 3:
		var jitter := 0.0
		for x in SIZE.x:
			jitter = jitter * 0.95 + _rng.randf_range(-1.05, 1.05)
			var wave := sin(x*0.031+2.4*i) * 14 + sin(x*0.074+i) * 6 + sin(x*0.158) * 2
			var y := roundi(151 + i*22 + wave + jitter)
			_box(x,y,1,223-y,PEAKS[i])
			if i > 0 and _rng.randf() < 0.30:
				_pine(x,y+4,_rng.randi_range(5,13),PEAKS[i])
		if i == 1:
			_box(288,135,48,48,Color("#403b63"))
			_tower(316,169,12,54,Color("#403b63"))
			_tower(300,170,8,37,Color("#403b63"))
			_tower(330,162,6,32,Color("#403b63"))
			_tower(290,174,6,26,Color("#403b63"))
	for y in range(213,293):
		_box(0,y,SIZE.x,1,WATER.lerp(Color("#21334f"),float(y-213)/80.0))
		for i in 3:
			var x := _rng.randi_range(120, 540)
			_box(x,y,_rng.randi_range(4,30),1,Color("#695c83") if i else Color("#92819e"))
		_box(400+_rng.randi_range(-15,15),y,_rng.randi_range(4,39),1,Color("#ec9b78"))
	for x in SIZE.x:
		var y := int(221 - 26*cos(x*0.012) + 6*sin(x*0.063))
		if x > 240 and x < 505:
			continue
		_box(x,y,1,325-y,Color("#192d46"))
		if _rng.randf() < 0.21:
			_pine(x,y+7,_rng.randi_range(20,52),Color("#192d46"))
	for x in [8,38,80,213,230,522,553,577]:
		_pine(x,273,_rng.randi_range(65,148) if x not in [8,553] else 235,Color("#101f35"),Color("#2d4855"))
	for x in SIZE.x:
		var ground := 263 + roundi(sin(x*0.036)*3+sin(x*0.061)*3)
		_box(x,ground,1,324-ground,Color("#101b2d"))
		_box(x,ground,1,6+_rng.randi_range(0,6),Color("#263f44"))
		_box(x,ground-2,1,4,Color("#6b7555"))
		var blade := _rng.randi_range(1, 9)
		_box(x,ground-blade,1,blade,Color("#89805a") if x%7 == 0 else Color("#445645"))
		if x % 17 == 0:
			_box(x,ground-blade-1,2,2,Color("#ffc577"))
	for i in 840:
		var x := _rng.randi_range(4,568)
		var y := _rng.randi_range(269,323)
		_box(x,y,_rng.randi_range(1,7),1,Color("#293550") if i % 4 else Color("#34454f"))
	# Darken the left edge for the title lettering.
	for x in 310:
		var strength := 0.72 * (1.0 - smoothstep(160.0,310.0,float(x)))
		for y in SIZE.y:
			_canvas.set_pixel(x,y,_canvas.get_pixel(x,y).lerp(Color("#0b1429"),strength))
	_land = ImageTexture.create_from_image(_canvas)
	_canvas = null
