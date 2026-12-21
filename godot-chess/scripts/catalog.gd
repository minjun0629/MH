extends RefCounted
## Live model viewer with a second perspective on its move pattern.
const Stage = preload("res://scripts/atelier.gd")
const Rules = preload("res://rules.gd")
const EN = ["", "Pawn", "Knight", "Bishop", "Rook", "Queen", "King"]
const KR = ["", "폰", "나이트", "비숍", "룩", "퀸", "킹"]
const NOTES = [
	"",
	"앞으로 한 칸, 첫 수에는 두 칸까지 갑니다.\n상대 기물은 앞 대각선에서 잡습니다.\n끝 줄에 닿으면 다른 기물로 승격합니다.",
	"한 방향으로 두 칸, 직각으로 한 칸을\n이동합니다. 유일하게 다른 기물을\n뛰어넘을 수 있습니다.",
	"대각선으로 원하는 만큼 이동합니다.\n처음 놓인 칸과 같은 색의 칸으로만\n다닐 수 있습니다.",
	"가로와 세로로 원하는 만큼 이동합니다.\n킹과 함께 캐슬링에 참여하는\n유일한 기물입니다.",
	"가로, 세로, 대각선으로 원하는 만큼\n이동합니다. 룩과 비숍의 이동 능력을\n모두 갖고 있습니다.",
	"공격받지 않는 인접한 칸으로 한 칸씩\n움직입니다. 체크를 피할 수 없게 되면\n체크메이트로 대국이 끝납니다."
]
var stage: Stage
var kind := 2
var side := 1
var diagram := false
var yaw := .36
var elevation := 11.
var zoom := 1.
var spin := true


func _init(board: Stage):
	stage = board


func select(id: int, color: int, pattern: bool):
	kind = id
	side = color
	diagram = pattern
	spin = true
	zoom = 1.
	elevation = 11.
	yaw = .36 if kind == 2 else .22
	var position := 28 if side == 1 else 36
	if kind == 1 and diagram:
		position = 12 if color == 1 else 52
	var rules = Rules.new()
	rules.b.fill(0)
	rules.b[position] = kind * side
	stage.unit_size = 1.
	stage.populate(rules.b)
	stage.pieces[position].rotation.y = PI + .145 if kind == 2 else 0.
	if diagram:
		var squares = []
		for i in 64:
			if rules.reaches(position, i, false):
				squares.append(i)
		stage.mark(-1, squares, [], -1)
		stage._mark(position, Color("f5c65d"), .27, 3)
		if kind == 1:
			for j in [position + 8 * side - 1, position + 8 * side + 1]:
				stage._mark(j, Color("f36a4c"), .25, 2)
	apply()


func rotate(delta: Vector2):
	if diagram:
		return
	spin = false
	yaw -= delta.x * .007
	elevation = clampf(elevation + delta.y * .17, 3.5, 69.)
	apply()


func wheel(direction: float):
	if diagram:
		return
	zoom = clampf(zoom * pow(.91, direction), .72, 1.55)
	apply()


func apply():
	var aspect := stage.get_viewport().get_visible_rect().size.aspect()
	if diagram:
		var dist := maxf(22.1, 33.6 / aspect)
		var x_shift := dist * tan(deg_to_rad(13.5)) * aspect * .32
		stage.pose(0., 62., dist, Vector3(-x_shift, .07, .57), 27.)
		stage.lens.set_shader_parameter("aperture", 0.)
	else:
		var height: float = stage.HEIGHTS[kind]
		var d = (height + .17) * 3.49 * zoom
		var rail := Vector3(cos(yaw), 0, -sin(yaw))
		var right := Vector3(.5, height * .455, .5 if side == 1 else -.5)
		var pan: Vector3 = rail * d * tan(deg_to_rad(12.)) * aspect * .32
		stage.pose(yaw, elevation, d, right - pan, 24.)
		stage.lens.set_shader_parameter("distance_to_plane", d)
		stage.lens.set_shader_parameter("aperture", .94)
		stage.lens.set_shader_parameter("cinematic", 1.)
		stage.lens.set_shader_parameter("vignette", .48)
