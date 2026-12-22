class_name Hud
extends CanvasLayer
## The run's readouts on a strip of paper along the top (distance, fuel, coins, pause) and the two pedals.
## The strip is solid, because on a steep hill the ground reaches the top of the screen.

const STRIP_HEIGHT := 92.0
const PAUSE_SIZE := 88.0
const PAUSE_MARGIN := 24.0
## Extra room around the pause button that still counts as a tap on it.
const PAUSE_TOUCH_MARGIN := 14.0
const FUEL_WIDTH := 340.0
const LOW_FUEL := 0.25
const TRICK_TOP := 124.0
const TRICK_STEP := 66.0
const TRICK_HOLD := 1.1

## Everything on screen sits in here, so a cutout inset moves it all at once.
var _root := Control.new()
var _strip := Strip.new()
var _distance: Label
var _best: Label
var _coins: Label
var _fuel := FuelGauge.new()
var _pedals := {}
var _pause: Control
var _tricks: Array[Control] = []


## The paper behind the readouts. It covers the cutout strip above them too.
class Strip:
	extends Control

	func _init() -> void:
		add_to_group(PenPass.SHAPES)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func draw_pen(canvas: CanvasItem) -> void:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Paper.current.tone(Ink.BARE))
		canvas.draw_line(Vector2(0.0, size.y), size, Paper.current.tone(Ink.SOLID), 4.0)


class FuelGauge:
	extends Control

	var level := 1.0

	func _init() -> void:
		add_to_group(PenPass.SHAPES)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func draw_pen(canvas: CanvasItem) -> void:
		var box := Rect2(Vector2.ZERO, size)
		canvas.draw_rect(box, Paper.current.tone(Ink.BARE))
		var fill := box.grow(-4.0)
		fill.size.x *= level
		canvas.draw_rect(fill, Ink.RED if level < LOW_FUEL else Ink.GREEN)
		canvas.draw_rect(box, Paper.current.tone(Ink.SOLID), false, 3.5)


## A foot pedal with ribs. Held down it sinks and gets a darker colour.
class Pedal:
	extends Control

	const RIB_TOP := 74.0
	const RIB_GAP := 24.0
	const RIB_HEIGHT := 9.0
	const TRAVEL := 8.0

	var felt := Ink.BARE
	var held_felt := Ink.ORANGE
	var is_held := false:
		set(value):
			is_held = value
			_caption.position.y = TRAVEL if value else 0.0

	var _caption: Label

	func _init(text: String, color: Color) -> void:
		add_to_group(PenPass.SHAPES)
		_caption = UiKit.label(text, 40, color, UiKit.MARKER)
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
		add_child(_caption)

	func draw_pen(canvas: CanvasItem) -> void:
		var solid := Paper.current.tone(Ink.SOLID)
		var pad := Rect2(Vector2(0.0, TRAVEL if is_held else 0.0), size)
		canvas.draw_rect(pad.grow(4.0), solid)
		canvas.draw_rect(pad, held_felt if is_held else felt)
		var y := RIB_TOP
		while y < size.y - RIB_HEIGHT:
			canvas.draw_rect(Rect2(pad.position + Vector2(18.0, y), Vector2(size.x - 36.0, RIB_HEIGHT)), Paper.current.tone(Ink.CROSS))
			y += RIB_GAP


## A slip of paper with a trick written on it in red.
class TrickSlip:
	extends Control

	func _init(text: String) -> void:
		add_to_group(PenPass.SHAPES)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var label := UiKit.label(text, 44, Paper.current.red, UiKit.MARKER)
		label.position = Vector2(20.0, -4.0)
		add_child(label)
		size = Vector2(label.get_combined_minimum_size().x + 40.0, 54.0)
		pivot_offset = size * 0.5

	func draw_pen(canvas: CanvasItem) -> void:
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Paper.current.tone(Ink.BARE))
		canvas.draw_rect(Rect2(Vector2.ZERO, size), Paper.current.tone(Ink.SOLID), false, 3.0)


func _ready() -> void:
	layer = PenPass.TEXT_LAYER
	add_child(_strip)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	set_insets(UiKit.screen_insets(get_viewport()))
	_distance = _label(Vector2.ZERO, Vector2(56, 8), Vector2(240, 76), 54, UiKit.MARKER)
	_best = _label(Vector2.ZERO, Vector2(270, 22), Vector2(190, 50), 30, UiKit.HAND)
	_place(_fuel, Vector2(0.5, 0.0), Vector2(-FUEL_WIDTH * 0.5 + 40.0, 30.0), Vector2(FUEL_WIDTH, 34.0))
	_label(Vector2(0.5, 0.0), Vector2(-FUEL_WIDTH * 0.5 - 40.0, 20.0), Vector2(70, 50), 36, UiKit.HAND).text = "fuel"
	_coins = _label(Vector2(1.0, 0.0), Vector2(-300, 8), Vector2(150, 76), 48, UiKit.MARKER)
	_place(UiKit.coin_icon(40.0), Vector2(1.0, 0.0), Vector2(-354, 26), Vector2(40, 40))
	_pedals[false] = _add_pedal("BRAKE", Paper.current.text(), Paper.current.tone(Ink.BARE), Ink.RED, Vector2(0.0, 1.0), Vector2(48, -184), Vector2(210, 148))
	_pedals[true] = _add_pedal("GAS", Ink.WRITING, Ink.YELLOW, Ink.ORANGE, Vector2(1.0, 1.0), Vector2(-198, -246), Vector2(150, 210))
	_pause = _add_pause_button()


## Keeps the HUD clear of the strips (left, top, right, bottom) that the screen's cutout covers.
func set_insets(insets: Vector4) -> void:
	_root.offset_left = insets.x
	_root.offset_top = insets.y
	_root.offset_right = -insets.z
	_root.offset_bottom = -insets.w
	_strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_strip.offset_bottom = insets.y + STRIP_HEIGHT


## Where a touch means pause instead of gas. The run scene reads touches itself, because Android
## only turns the first finger into button presses and that finger is usually on the gas.
func pause_rect() -> Rect2:
	return _pause.get_global_rect().grow(PAUSE_TOUCH_MARGIN)


func set_stats(distance_m: float, best_m: float, coins: int, fuel: float) -> void:
	_distance.text = UiKit.format_int(int(distance_m)) + " m"
	_best.text = "best %s m" % UiKit.format_int(int(best_m))
	_coins.text = UiKit.format_int(coins)
	_fuel.level = clampf(fuel, 0.0, 1.0)


func set_pedals(gas: bool, brake: bool) -> void:
	_pedals[true].is_held = gas
	_pedals[false].is_held = brake


## Drops in a slip with the trick on it, which fades; older slips move down out of the way.
func show_trick(text: String, coins: int, combo: int) -> void:
	for older in _tricks:
		create_tween().tween_property(older, "position:y", older.position.y + TRICK_STEP, 0.15)
	var slip := TrickSlip.new("%s  +%d" % [text.to_lower(), coins] + ("  x%d" % combo if combo > 1 else ""))
	slip.position = Vector2(PAUSE_MARGIN * 2.0, TRICK_TOP)
	slip.rotation_degrees = -1.5
	slip.scale = Vector2.ONE * 1.3
	_root.add_child(slip)
	_tricks.append(slip)
	var tween := create_tween()
	tween.tween_property(slip, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(TRICK_HOLD)
	tween.tween_callback(func() -> void:
		_tricks.erase(slip)
		slip.queue_free())


func _add_pedal(text: String, color: Color, felt: Color, held_felt: Color, anchor: Vector2, offset: Vector2, pad_size: Vector2) -> Pedal:
	var pedal := Pedal.new(text, color)
	pedal.felt = felt
	pedal.held_felt = held_felt
	_place(pedal, anchor, offset, pad_size)
	return pedal


func _add_pause_button() -> Control:
	var button := Control.new()
	button.name = "PauseButton"
	_place(button, Vector2(1.0, 0.0), Vector2(-PAUSE_SIZE - PAUSE_MARGIN, 2.0), Vector2.ONE * PAUSE_SIZE)
	button.draw.connect(func() -> void:
		for x: float in [32.0, 56.0]:
			Pen.stroke(button, PackedVector2Array([Vector2(x + 1.0, 24.0), Vector2(x - 1.0, 64.0)]), Paper.current.text(), 9.0))
	return button


func _label(anchor: Vector2, offset: Vector2, box: Vector2, font_size: int, font: Font) -> Label:
	var label := UiKit.label("", font_size, Paper.current.text(), font)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(label, anchor, offset, box)
	return label


func _place(control: Control, anchor: Vector2, offset: Vector2, box: Vector2) -> void:
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = offset.x
	control.offset_top = offset.y
	control.offset_right = offset.x + box.x
	control.offset_bottom = offset.y + box.y
	_root.add_child(control)
