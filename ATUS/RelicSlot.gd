extends Panel

@export var charges: int = 3:
	set(value):
		charges = maxi(0, value)
		if is_node_ready():
			_update_charge_display()

var relic_id: String = ""
var tag: String = ""
var title: String = ""
var _range_border: ReferenceRect
@onready var _selection_border: Panel = $SelectionBorder

@onready var _charge_label: Label = $ChargeLabel
@onready var _relic_icon: TextureRect = $RelicIcon
@onready var _selection_label: Label = $SelectionLabel


func _ready() -> void:
	_charge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_selection_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := StyleBoxTexture.new()
	frame.texture = preload("res://ATUS_Final_Assets/assets/ui/inventory/slot.png")
	add_theme_stylebox_override("panel", frame)
	var border := StyleBoxFlat.new()
	border.bg_color = Color(1.0, 0.78, 0.33, 0.15)
	border.border_color = Color("#ffe294")
	border.set_border_width_all(3)
	_selection_border.add_theme_stylebox_override("panel", border)
	for label in [_charge_label, _selection_label]:
		label.add_theme_constant_override("outline_size", 6)
	_range_border = ReferenceRect.new()
	_range_border.editor_only = false
	_range_border.border_width = 2.0
	_range_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_range_border)
	_range_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 4)
	_range_border.hide()
	_update_charge_display()
	set_reserved(0)


func configure(id: String, item_title: String, item_tag: String, icon: Texture2D, count: int) -> void:
	relic_id = id
	title = item_title
	tag = item_tag
	_relic_icon.texture = icon
	charges = count
	set_reserved(0)


func set_reserved(count: int) -> void:
	_selection_label.text = "×%d" % count if count > 0 else ("자동" if tag == "자동 사용" else "")
	_selection_label.visible = count > 0 or tag == "자동 사용"
	_selection_border.visible = count > 0


func set_event_selection(eligible: bool, selected: bool) -> void:
	modulate = Color.WHITE if eligible or relic_id.is_empty() else Color(0.43, 0.43, 0.43)
	_selection_border.visible = selected
	_selection_label.hide()


func _update_charge_display() -> void:
	_charge_label.text = str(charges)
	_charge_label.visible = not relic_id.is_empty()
	_relic_icon.self_modulate = Color(0.4, 0.4, 0.4) if charges == 0 else Color.WHITE


func set_factory_range(color: Color) -> void:
	_range_border.border_color = color
	_range_border.visible = color.a > 0.0
