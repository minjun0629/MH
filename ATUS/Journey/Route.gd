extends Control
## Map rails stay fixed while the original forest artwork scrolls behind them.
const UI := preload("res://Journey/UI.gd")
const Map := preload("res://PlainsMap.gd")
const Items := preload("res://RelicCatalog.gd")
const Enemies := preload("res://EnemyCatalog.gd")
const Run := preload("res://Journey/RunData.gd")
const NOTES := {
	Map.Kind.REST: "체력 +8  ·  보상 하나",
	Map.Kind.RECHARGE: "역전세계 유물",
	Map.Kind.DESTINY: "운명 조각 또는 휴식",
	Map.Kind.IMPRINT: "유물 하나에 영구 효과",
	Map.Kind.MARKET: "회복  ·  강화  ·  유물",
}
var g
var _left: Panel
var _right: Panel


func build(game) -> void:
	g = game
	mouse_filter = MOUSE_FILTER_IGNORE
	name = "Route"
	size = Vector2(1152,648)
	texture_filter = TEXTURE_FILTER_NEAREST
	_left = UI.panel(self,Rect2(14,14,243,620),Color("#101a2ff7"),UI.LINE,true)
	_right = UI.panel(self,Rect2(895,14,243,620),Color("#101a2ff7"),UI.LINE,true)


func refresh() -> void:
	UI.clear_children(_left)
	UI.clear_children(_right)
	var here = g._map.current_room
	var hp: int = g._player.hp
	var max_hp: int = g._player.max_hp
	var title := "별빛 평원" if g._chapter == 1 else "거울숲"
	UI.label(_left,"제%d장   /   %s" % [g._chapter,Run.MODES[g._run.difficulty]],Rect2(20,17,204,24),15,UI.MINT)
	UI.label(_left,title,Rect2(19,45,205,38),28,UI.GOLD)
	UI.label(_left,"%d / %d층" % [here.floor_number,g._map.last_floor],Rect2(20,92,137,25),17)
	UI.label(_left,"Lv. %d" % g._player.level,Rect2(158,92,65,25),17,UI.MUTED,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in g._map.last_floor:
		var stride: float = 203.0/g._map.last_floor
		UI.rect(_left,Rect2(20+stride*i,124,stride-3,6),UI.GOLD if i<here.floor_number else Color("#364860"))
	UI.label(_left,"체력",Rect2(20,151,60,23),15,UI.MUTED)
	UI.label(_left,"%d / %d" % [hp,max_hp],Rect2(90,151,133,23),16,UI.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rect(_left,Rect2(20,181,203,9),Color("#462e43"))
	UI.rect(_left,Rect2(20,181,203.0*hp/max_hp,9),Color("#f68876"))
	for i in 3:
		var row := 204 + 29*i
		var word: String = ["별가루","유물","운명 조각"][i]
		var val: String = [str(g._run.coins),"%d종" % g._owned_relics.size(),"%d / 5" % g._star_fragment_ids.size()][i]
		UI.label(_left,word,Rect2(20,row,104,23),16,UI.MUTED)
		UI.label(_left,val,Rect2(122,row,100,23),16,UI.GOLD if i==0 else UI.PAPER,HORIZONTAL_ALIGNMENT_RIGHT)
	UI.rect(_left,Rect2(20,302,203,1),UI.LINE)
	UI.label(_left,"유물 시너지",Rect2(20,316,210,26),17,UI.MINT)
	var counts := {}
	for id in g._owned_relics:
		var key := Items.synergy_group(id)
		counts[key] = counts.get(key,0)+1
	var row := 0
	for key in counts:
		var need := 2 if key==Items.REVERSE_SYNERGY_NAME else 3
		var color := UI.GOLD if counts[key]>=need else UI.MUTED
		UI.label(_left,key,Rect2(20,348+row*21,164,21),14,color)
		UI.label(_left,"%d/%d" % [counts[key],need],Rect2(167,348+row*21,55,21),14,color,HORIZONTAL_ALIGNMENT_RIGHT)
		row += 1
	UI.button(_left,"I    유물 정리",Rect2(17,493,209,44),g._toggle_relic_arrangement)
	UI.button(_left,"V    운명 조각",Rect2(17,547,209,44),g._toggle_fragment_collection)
	UI.label(_right,"다음 방",Rect2(19,19,209,36),24,UI.GOLD)
	UI.label(_right,"길을 누르거나 숫자로 이동",Rect2(19,58,209,24),14,UI.MUTED)
	for i in here.exits.size():
		var room = g._map.rooms[here.exits[i]]
		var visited: bool = g._map.visited.has(room.id)
		var b := UI.button(_right,"",Rect2(13,100+i*105,217,94),_travel.bind(i))
		var name_text: String = Map.ROOM_NAMES[room.kind] if not visited else "지나온 길"
		var info: String = NOTES.get(room.kind,"")
		var names := PackedStringArray()
		for id in g._map.formation(room):
			names.append(Enemies.ENEMIES[id].name)
		if not names.is_empty():
			info = " · ".join(names)
		if room.kind == Map.Kind.IMPRINT and not g._has_imprint():
			info = "대신 별가루 8개 획득"
		if visited:
			info = "아무 일도 일어나지 않음"
		UI.icon(b,Map.ICONS[room.kind],Rect2(10,8,35,35))
		UI.label(b,"%d   %s" % [i+1,name_text],Rect2(54,8,158,35),17,UI.PAPER)
		var blurb := UI.center(b,info,Rect2(8,45,201,42),14,UI.RED if room.kind in [Map.Kind.BOSS,Map.Kind.ELITE] else UI.MINT)
		blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var result: String = g._last_loot
	if result.is_empty():
		result = "거울 속의 검사를 쓰러뜨리세요." if g._chapter == 2 else "10층에서 판다 대장을 만나세요."
	var note := UI.label(_right,result,Rect2(19,415,207,76),15,UI.PAPER)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var state := "역전세계   ·   " if g._in_reverse_world else ""
	UI.label(_right,state+("저장 실패" if g._run.save_failed else "자동 저장됨"),Rect2(19,498,210,27),14,UI.RED if g._run.save_failed else UI.MINT)
	UI.button(_right,"Esc   모험 수첩",Rect2(17,547,209,44),g._open_settings)


func _travel(index: int) -> void:
	if not g._arranging and not g._fragment_overlay.visible and g._phase == g.Phase.MAP:
		g._map.travel(index)
