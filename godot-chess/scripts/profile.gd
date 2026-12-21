extends RefCounted
## Only the public name, an emblem, a title and the current score can be
## shared in a match. Imported photos and game records remain on this device.
const Store = preload("res://scripts/storage.gd")
const MEDALS = [
	["첫걸음", "기본 칭호", "star"],
	["도전자", "첫 대국 완료", "flag"],
	["사냥꾼", "첫 기물 잡기", "p2"],
	["성채의 수호자", "캐슬링 성공", "p4"],
	["승격의 주인공", "폰 승격 성공", "p5"],
	["승부사", "체크메이트 승리", "crown"],
	["기계의 천적", "AI 상대 승리", "cpu"],
	["결투가", "친구와 대국 완료", "globe"],
	["문제 해결사", "오늘의 퍼즐 해결", "puzzle"],
	["일주일의 기적", "퍼즐 7일 연속 해결", "award"]
]
const EMBLEMS = ["p2", "p6", "p4", "p5", "p3", "p1"]
var path := ""
var nickname := "플레이어"
var avatar := 0
var portrait: Texture2D
var title := 0
var medals := [0]
var earned := []
var matches := 0
var wins := 0
var puzzles := 0
var streak := 0
var solved_day := -1
var rating := 1200
var rated := 0
var completed := []


static func clean_name(value) -> String:
	if typeof(value) != TYPE_STRING:
		return ""
	var out := ""
	for ch in value.left(32):
		var n := String(ch).unicode_at(0)
		if (
			(n >= 48 and n <= 57)
			or (n >= 65 and n <= 90)
			or (n >= 97 and n <= 122)
			or (n >= 0xac00 and n <= 0xd7a3)
			or (n >= 0x3131 and n <= 0x318e)
			or (n >= 0x3040 and n <= 0x30ff)
			or (n >= 0x4e00 and n <= 0x9fff)
			or ch in " _-."
		):
			out += ch
	return out.strip_edges().left(12)


static func card(value) -> Dictionary:
	var data: Dictionary = value if typeof(value) == TYPE_DICTIONARY else {}
	var alias := clean_name(data.get("name"))
	return {
		"name": alias if not alias.is_empty() else "플레이어",
		"avatar": int(data.avatar) if Store.integer(data.get("avatar"), 0, 5) else 0,
		"title": int(data.title) if Store.integer(data.get("title"), 0, MEDALS.size() - 1) else 0,
		"rating": int(data.rating) if Store.integer(data.get("rating"), 100, 4000) else 1200
	}


func public_card() -> Dictionary:
	return card({"name": nickname, "avatar": maxi(0, avatar), "title": title, "rating": rating})


func open(filename: String):
	path = filename
	var data = Store.read(path, 65536)
	if data.get("v") != 1:
		return
	var identity := card(data)
	nickname = identity.name
	avatar = identity.avatar
	rating = identity.rating
	if data.get("avatar") == -1:
		var photo = path.get_base_dir().path_join("portrait.png")
		if FileAccess.file_exists(photo):
			var pic := load_photo(photo)
			if pic:
				portrait = ImageTexture.create_from_image(pic)
				avatar = -1
	if typeof(data.get("medals")) == TYPE_ARRAY:
		for n in data.medals:
			if Store.integer(n, 1, MEDALS.size() - 1) and int(n) not in medals:
				medals.append(int(n))
	title = identity.title if identity.title in medals else 0
	for key in ["matches", "wins", "streak", "puzzles", "solved_day", "rated"]:
		if Store.integer(data.get(key), 0, 10000000):
			set(key, int(data[key]))
	if typeof(data.get("completed")) == TYPE_ARRAY:
		for code in data.completed.slice(0, 128):
			if Store.bounded_text(code, 64):
				completed.append(code)


func flush() -> bool:
	var data := public_card()
	data.merge({"v": 1, "medals": medals, "completed": completed})
	data.avatar = avatar
	for key in ["matches", "wins", "streak", "puzzles", "solved_day", "rated"]:
		data[key] = get(key)
	return Store.write(path, data)


func load_photo(filename: String) -> Image:
	var file := FileAccess.open(filename, FileAccess.READ)
	if file == null or file.get_length() > 8388608 or file.get_length() < 24:
		return null
	var data := file.get_buffer(file.get_length())
	var source := Image.new()
	var err := ERR_INVALID_DATA
	if filename.get_extension().to_lower() == "png":
		file.big_endian = true
		file.seek(16)
		if file.get_32() > 4096 or file.get_32() > 4096:
			return null
		err = source.load_png_from_buffer(data)
	elif filename.get_extension().to_lower() in ["jpg", "jpeg"]:
		err = source.load_jpg_from_buffer(data)
	if err != OK or source.is_empty() or maxi(source.get_width(), source.get_height()) > 4096:
		return null
	var edge := mini(source.get_width(), source.get_height())
	var pic := source.get_region(
		Rect2i((source.get_width() - edge) / 2, (source.get_height() - edge) / 2, edge, edge)
	)
	pic.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	return pic


func set_photo(pic: Image) -> bool:
	if not path.is_empty() and pic.save_png(path.get_base_dir().path_join("portrait.png")) != OK:
		return false
	portrait = ImageTexture.create_from_image(pic)
	avatar = -1
	return true


func award(index: int):
	if index not in medals:
		medals.append(index)
		earned.append(index)


func move(s):
	if s.archived or s.seat == 2 or s.game.records.is_empty():
		return
	var side: int = -s.game.turn
	if (s.seat != 0 and s.seat != side) or side == s.bot:
		return
	var last: Dictionary = s.game.records.back()
	var type: int = absi(last.grid[last.a])
	var n := medals.size()
	if last.capture != 0:
		award(2)
	if type == 6 and absi(last.a - last.b) == 2:
		award(3)
	if type == 1 and (last.b < 8 or last.b > 55):
		award(4)
	if medals.size() != n:
		flush()


func finish(s):
	if s.archived or s.seat == 2 or s.save_id in completed or s.game.records.is_empty():
		return
	completed.push_front(s.save_id)
	if completed.size() > 128:
		completed.pop_back()
	matches += 1
	award(1)
	if s.seat:
		award(7)
	var human: int = -s.bot if s.bot else s.seat
	if s.game.winner and (not human or s.game.winner == human):
		if s.game.result.ends_with("체크메이트"):
			award(5)
		if s.bot:
			award(6)
		if human:
			wins += 1
	flush()


func solve(day: int):
	if day <= solved_day:
		return
	puzzles += 1
	streak = streak + 1 if solved_day == day - 1 else 1
	solved_day = day
	award(8)
	if streak >= 7:
		award(9)
	flush()
