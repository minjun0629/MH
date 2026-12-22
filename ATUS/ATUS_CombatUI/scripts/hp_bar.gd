extends Control
## 플레이어·적 공용 HP 표시용 코드. 전투 계산은 게임의 기존 코드를 사용한다.
signal hp_changed(value: int, maximum: int)
signal depleted

@export var max_hp: int = 20
@export var current_hp: int = 20
@export var show_numbers: bool = true

@onready var _fill: TextureProgressBar = $Fill
@onready var _text: Label = $HPText
const ELEMENT_COLORS := {&"fire": "#ff555e", &"water": "#438aff", &"lightning": "#b474ff", &"ice": "#70e4ff"}
var _shields: Dictionary = {}
var _shield_strips: Dictionary[StringName, ColorRect] = {}

## set_hp는 현재 체력과 최대 체력을 화면에 반영하는 함수 이름이다.
func set_hp(value: int, maximum: int = -1) -> void:
    var previous_hp: int = current_hp
    if maximum > 0:
        max_hp = maximum
    max_hp = maxi(max_hp, 1)
    current_hp = clampi(value, 0, max_hp)
    if not is_instance_valid(_fill):
        return
    _fill.max_value = max_hp
    _fill.value = current_hp
    _text.text = "%d/%d" % [current_hp, max_hp]
    _text.visible = show_numbers
    _layout_shields()
    hp_changed.emit(current_hp, max_hp)
    if previous_hp > 0 and current_hp == 0:
        depleted.emit()

func _ready() -> void:
    _fill.resized.connect(_layout_shields)
    set_hp(current_hp, max_hp)


## 각 원소는 독립된 띠로 표시한다. -1은 해당 원소 피해를 전부 막는 효과다.
func set_elemental_shields(amounts: Dictionary) -> void:
    if _shields == amounts:
        return
    _shields = amounts.duplicate()
    _layout_shields()


func _layout_shields() -> void:
    if not is_instance_valid(_fill):
        return
    var row := 0
    for element: StringName in ELEMENT_COLORS:
        var amount: int = _shields.get(element, 0)
        var strip: ColorRect = _shield_strips.get(element)
        if amount == 0:
            if is_instance_valid(strip):
                strip.hide()
            continue
        if not is_instance_valid(strip):
            strip = ColorRect.new()
            strip.color = Color(ELEMENT_COLORS[element])
            strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
            _fill.add_child(strip)
            _shield_strips[element] = strip
        var fraction := 1.0 if amount < 0 else minf(1.0, float(amount) / max_hp)
        strip.position = Vector2(0.0, _fill.size.y - (row + 1) * 3.0)
        strip.size = Vector2(_fill.size.x * fraction, 3.0)
        strip.show()
        row += 1
