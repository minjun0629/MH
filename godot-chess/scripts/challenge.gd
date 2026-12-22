extends RefCounted
## Two evenly balanced sets with one forced win in one or two moves.
const Book = preload("res://scripts/puzzle_book.gd")
const Rules = preload("res://rules.gd")
var game := Rules.new()
var line: PackedStringArray
var side: int
var step := 0
var day: int
var index: int
var hints := 0
var misses := 0
var daily: bool


static func today() -> int:
	# Use Korean midnight even when friends play in different time zones.
	return floori((Time.get_unix_time_from_system() + 32400.) / 86400.)


func _init(which := -1):
	day = today()
	daily = which == -1
	index = posmod(day if daily else which, Book.GAMES.size())
	var pair: Array = Book.GAMES[index]
	for code in pair[0].split(" "):
		if not game.play_uci(code):
			push_error("Invalid puzzle prefix at %d" % index)
			break
	side = game.turn
	line = pair[1].split(" ")


func expected() -> Array:
	return game.parse_move(line[step]) if step < line.size() else []


func correct(a: int, b: int, p: int) -> bool:
	var args := expected()
	if args.size() == 3 and args[0] == a and args[1] == b and (not game.promotes(a, b) or args[2] == p):
		return true
	misses += 1
	return false


func length() -> int:
	return (line.size() + 1) / 2


func notation() -> String:
	return "   ".join(game.notation.slice(game.notation.size() - step))
