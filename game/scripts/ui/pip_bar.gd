class_name PipBar
extends Control
## A row of pen-drawn boxes, the first `filled` of them coloured in. Upgrade levels use 10, vehicle stats 5.

const GAP := 7.0
const OUTLINE_WIDTH := 2.5
const FLASH_TIME := 0.5

var _total := 10
var _filled := 0
var _felt := Ink.YELLOW
var _flash := 0.0
var _flash_tween: Tween


func _init(height: float = 18.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, height)
	add_to_group(PenPass.SHAPES)


func configure(pip_count: int, lit_count: int, felt: Color) -> void:
	_total = maxi(pip_count, 1)
	_filled = clampi(lit_count, 0, _total)
	_felt = felt


## Flashes the newest box for a moment (after buying a level).
func flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = UiKit.tween(self)
	_flash_tween.tween_property(self, "_flash", 0.0, FLASH_TIME).from(1.0)


func draw_pen(canvas: CanvasItem) -> void:
	var pip := Vector2((size.x - GAP * (_total - 1)) / _total, size.y)
	for i in _total:
		var box := Rect2(Vector2(i * (pip.x + GAP), 0.0), pip)
		var color := Ink.BARE
		if i < _filled:
			color = _felt.lerp(Ink.RED, _flash) if i == _filled - 1 else _felt
		canvas.draw_rect(box, color)
		canvas.draw_rect(box, Ink.SOLID, false, OUTLINE_WIDTH)
