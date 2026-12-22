@tool
extends RefCounted
const Workshop = preload("res://scripts/workshop.gd")
const SETS = ["상아", "흑요석", "수정", "황금", "기사단"]
const ARMY = [
	null,
	preload("res://assets/legion/pawn.glb"),
	preload("res://assets/legion/knight.glb"),
	preload("res://assets/legion/bishop.glb"),
	preload("res://assets/legion/rook.glb"),
	preload("res://assets/legion/queen.glb"),
	preload("res://assets/legion/king.glb")
]
var models := {}


func mesh(kind: int) -> Mesh:
	if not models.has(kind):
		var scene: Node = ARMY[kind].instantiate()
		var instance: MeshInstance3D = scene.find_children("*", "MeshInstance3D")[0]
		models[kind] = instance.mesh
		scene.free()
	return models[kind]


func material(w: Workshop, type: String, white: bool, skin: int, war: bool) -> ShaderMaterial:
	var legion := skin == 4
	match type:
		"Aureate":
			if skin == 2:
				return w.surface("bad3eb" if white else "ed9b89", .82, .114)
			if skin == 3:
				return w.surface("784328" if white else "ffbe67", .89, .21)
			if war and not white:
				return w.surface("f18854", .9, .18)
			return w.brass()
		"Onyx":
			return w.surface("100e14", .24, .34)
		"Antique":
			return w.bronze()
		"Velvet":
			return w.surface("106a88" if white else "a71931", .12, .32, 8)
		"Gem":
			return w.surface("65ffff" if white else "ff5130", .15, .14, 9)
		"Plate":
			return w.surface("b9cfde" if white else "684050", .67, .26, 8)
	if legion:
		return w.surface("fff2d3" if white else "373049", .26 if white else .45, .2, 8)
	if skin == 1:
		return w.surface("adcad1" if white else "211f2b", .32, .092, 5)
	if skin == 2:
		return w.surface("79e6ff" if white else "9b2864", .07, .065, 6)
	if skin == 3:
		return w.surface("ffce74" if white else "8b4325", .88, .225, 7)
	return w.surface("f7e4bf", .018, .24, 0) if white else w.surface("24334a", .14, .215, 0)
