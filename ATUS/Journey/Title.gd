extends Control
const UI := preload("res://Journey/UI.gd")
const Horizon := preload("res://Journey/Horizon.gd")
const HERO := preload("res://ATUS_Final_Assets/godot/scenes/characters/player.tscn")
const GLYPHS := [
	["000111000","001111100","011101110","111000111","111000111","111111111","111111111","111000111","111000111","111000111","111000111"],
	["111111111","111111111","000111000","000111000","000111000","000111000","000111000","000111000","000111000","000111000","001111100"],
	["111000111","111000111","111000111","111000111","111000111","111000111","111000111","111000111","111000111","011111110","001111100"],
	["011111110","111111111","111000011","111000000","111100000","011111110","000001111","000000111","110000111","111111111","011111110"],
]
var _options: Array[Button] = []
var _pointer: Label
var _index := 0
var _cover: Control


func build(game, checkpoint: Dictionary, record: Dictionary) -> void:
	name = "Title"
	size = Vector2(1152,648)
	texture_filter = TEXTURE_FILTER_NEAREST
	var sky := Horizon.new()
	add_child(sky)
	sky.size = size
	var logo := Control.new()
	add_child(logo)
	logo.position = Vector2(96,115)
	logo.draw.connect(_lettering.bind(logo))
	_ornament(76)
	_ornament(242)
	var subtitle := UI.center(self, "아 투 스    ·    별 이  잠 든  평 원",Rect2(86,248,402,34),20,UI.GOLD)
	subtitle.add_theme_constant_override("outline_size", 4)
	subtitle.add_theme_color_override("font_outline_color", UI.INK)
	var shadow := Control.new()
	shadow.position = Vector2(823,518)
	shadow.scale = Vector2(1,0.13)
	shadow.draw.connect(func(): shadow.draw_circle(Vector2.ZERO,145,Color("#10162ac2")))
	add_child(shadow)
	var hero := HERO.instantiate() as AnimatedSprite2D
	hero.scale = Vector2(1.04,1.04)
	hero.position = Vector2(825,518)
	hero.speed_scale = 0.85
	add_child(hero)
	var y := 304
	if not checkpoint.is_empty():
		var stage := "별빛 평원" if int(checkpoint.chapter) == 1 else "거울숲"
		_option("이어하기    ·    %s  %d층" % [stage,checkpoint.floor], y, game._continue_run)
		y += 60
	_option("새로운 여정", y, game._choose_difficulty)
	_option("전투 훈련소", y+60, game._start_training)
	_option("모험 수첩  ·  설정", y+120, game._open_settings)
	_pointer = UI.center(self,"◆",Rect2(48,304,32,48),19,UI.GOLD)
	_point_to(0)
	var byline := "판다 대장을 지나, 거울 너머 잃어버린 별을 찾아서"
	if int(record.get("wins",0)) + int(record.get("defeats",0)) > 0:
		byline = "여정 완주  %d회    ·    최고 기록  %d점" % [record.get("wins",0), record.get("best",0)]
	UI.label(self,byline,Rect2(87,570,545,28),15,UI.MUTED)
	UI.label(self,"방향키로 이동    Enter 선택",Rect2(87,602,480,22),14,Color("#90a6bc"))
	UI.label(self,"2.0    /    STARLIT PLAINS",Rect2(867,597,242,26),14,UI.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	_cover = UI.rect(self, Rect2(0,0,1152,648), UI.INK)
	create_tween().tween_property(_cover, "modulate:a",0.0,0.45)


func _option(title: String, y: int, action: Callable) -> void:
	var index := _options.size()
	var b := UI.button(self,title,Rect2(90,y,378,48),action,index==0,20)
	b.mouse_entered.connect(_point_to.bind(index))
	_options.append(b)


func _point_to(index: int) -> void:
	_index = posmod(index, _options.size())
	if _pointer:
		_pointer.position.y = _options[_index].position.y
	for i in _options.size():
		UI.paint(_options[i], i==_index)


func handle(key: int) -> void:
	match key:
		KEY_UP, KEY_W: _point_to(_index-1)
		KEY_DOWN, KEY_S: _point_to(_index+1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE: _options[_index].pressed.emit()


func _ornament(y: int) -> void:
	for i in [0, 1]:
		UI.rect(self,Rect2(98+i*202,y,171,2),Color("#d0905d"))
		UI.rect(self,Rect2(93+i*378,y-1,4,4),UI.GOLD)
	for i in 5:
		var h: int = [3,7,19,7,3][i]
		UI.rect(self,Rect2(276+4*i,y+1-h/2,4,h),UI.GOLD)


func _lettering(c: Control) -> void:
	const PALETTE := ["#fffadc","#fff5c6","#ffe9a7","#ffdf8b","#ffd979","#ffca68","#fbb35b","#f8a452","#ee924e","#db7f4b","#ffc775"]
	for layer in 4:
		for i in GLYPHS.size():
			var letter: Array = GLYPHS[i]
			for row in letter.size():
				for column in letter[row].length():
					if letter[row][column] == "0":
						continue
					var pos := Vector2(99*i + 9*column,9*row)
					match layer:
						0: c.draw_rect(Rect2(pos-Vector2(5,5), Vector2(19,28)), Color("#0a0e21"))
						1: c.draw_rect(Rect2(pos+Vector2(0,6), Vector2(10,12)), Color("#7f3b35"))
						2: c.draw_rect(Rect2(pos, Vector2(9,10)),Color(PALETTE[row]))
						3:
							if not row or letter[row-1][column] == "0":
								c.draw_rect(Rect2(pos, Vector2(9,3)),Color("#fffbd8"))
