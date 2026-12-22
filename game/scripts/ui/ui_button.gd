class_name UiButton
extends Button
## A handwritten button. What it looks like says what it does: a LINK is an underlined word, the
## main action is CIRCLED in red or a yellow felt-tip PATCH, a price hangs on a TAG, ERASE is a red
## patch, and TICKED is a choice already made (it cannot be pressed).
## Use set_rows() for a title with a coin price, set_enabled() to fade it.

enum Kind { LINK, CIRCLED, PATCH, TAG, ERASE, TICKED }

const PRESS_SCALE := 0.94
const PRESS_TIME := 0.06
const RELEASE_TIME := 0.22
const SIDE_PADDING := {
	Kind.LINK: 6.0, Kind.CIRCLED: 46.0, Kind.PATCH: 34.0, Kind.TAG: 34.0, Kind.ERASE: 34.0, Kind.TICKED: 6.0,
}
const ARROW_REACH := 15.0
const ARROW_ROOM := 34.0
const TICK_SIZE := 30.0
const PATCH_INSET := 8.0
const OUTLINE_WIDTH := 3.5
const TAG_POINT := 24.0
const TAG_HOLE := 5.0
const COIN_SIZE := 28.0

## "left" or "right" draws just an arrow; "back" draws one in front of the text.
var glyph := "":
	set(value):
		glyph = value
		apply_kind(_kind, _font_size)

var _kind: Kind = Kind.LINK
var _font_size := 34
var _content: VBoxContainer
var _title: Label
var _price_row: HBoxContainer
var _price: Label
var _coin: Control
var _scale_tween: Tween


static func create(caption_text: String, kind: Kind = Kind.LINK, font_size: int = 40, min_height: float = UiKit.BUTTON_HEIGHT) -> UiButton:
	var button := UiButton.new()
	button.text = caption_text
	button.custom_minimum_size = Vector2(0.0, min_height)
	button.apply_kind(kind, font_size)
	return button


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_to_group(PenPass.SHAPES)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)
	pressed.connect(Sfx.play_ui_click)
	resized.connect(_update_pivot)


## Restyles the button. Safe to call again when the button changes role.
func apply_kind(kind: Kind, font_size: int = 40) -> void:
	_kind = kind
	_font_size = font_size
	var box := StyleBoxEmpty.new()
	box.content_margin_left = SIDE_PADDING[kind]
	box.content_margin_right = SIDE_PADDING[kind]
	if glyph == "back":
		box.content_margin_left += ARROW_ROOM
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, box)
	add_theme_font_override("font", UiKit.HAND if kind == Kind.LINK or kind == Kind.TICKED else UiKit.MARKER)
	add_theme_font_size_override("font_size", font_size)
	_refresh_colors()
	queue_redraw()


## Fades or enables the button. Use this instead of setting `disabled` so the rows fade too.
func set_enabled(enabled: bool) -> void:
	disabled = not enabled
	_refresh_colors()
	queue_redraw()


## Title with an optional price (a coin and the amount) under it. price < 0 hides the price.
func set_rows(title: String, price: int = -1, title_size: int = 26, price_size: int = 32) -> void:
	text = ""
	if _content == null:
		_build_content()
	_title.text = title
	_title.label_settings.font_size = title_size
	_title.label_settings.font = UiKit.MARKER if _kind == Kind.PATCH else UiKit.HAND
	_price_row.visible = price >= 0
	_price.text = UiKit.format_int(price) if price >= 0 else ""
	_price.label_settings.font_size = price_size
	_refresh_colors()


## The visible caption, whichever way it was set.
func caption() -> String:
	return _title.text if _title != null else text


## The part under the pen pass: patches and price tags.
func draw_pen(canvas: CanvasItem) -> void:
	if _kind != Kind.PATCH and _kind != Kind.TAG and _kind != Kind.ERASE:
		return
	var box := Rect2(Vector2.ZERO, size).grow(-PATCH_INSET)
	var outline := PackedVector2Array([box.position + Vector2(0.0, 2.0), Vector2(box.end.x - 3.0, box.position.y), box.end, Vector2(box.position.x + 3.0, box.end.y - 2.0)])
	if _kind == Kind.TAG:
		outline = PackedVector2Array([Vector2(box.position.x, box.get_center().y), box.position + Vector2(TAG_POINT, 0.0),
			Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x + TAG_POINT, box.end.y)])
	var solid := Paper.current.tone(Ink.SOLID)
	canvas.draw_colored_polygon(outline, _patch_color())
	canvas.draw_polyline(outline + PackedVector2Array([outline[0]]), solid, 2.0 if disabled else OUTLINE_WIDTH, true)
	if _kind == Kind.TAG:
		canvas.draw_circle(Vector2(box.position.x + TAG_POINT * 0.8, box.get_center().y), TAG_HOLE, solid)


func _draw() -> void:
	var color := _text_color()
	if not glyph.is_empty():
		_draw_arrow(color)
	match _kind:
		Kind.LINK:
			if not text.is_empty() and not disabled:
				var box := get_theme_stylebox("normal")
				var from := Vector2(box.content_margin_left, size.y * 0.5 + _font_size * 0.56)
				Pen.underline(self, from, size.x - from.x - box.content_margin_right, color, 4.5 if is_hovered() else 3.0)
		Kind.CIRCLED:
			var radii := Vector2(size.x * 0.46, size.y * 0.42)
			Pen.ring(self, size * 0.5, radii, color, 9.0 if button_pressed else 6.0)
		Kind.TICKED:
			var word := _title.get_minimum_size().x if _title != null else 0.0
			Pen.tick(self, Vector2((size.x + TICK_SIZE - word) * 0.5 - 28.0, size.y * 0.5 + 12.0), TICK_SIZE, Paper.current.red)


func _draw_arrow(color: Color) -> void:
	if glyph == "back":
		Pen.arrow(self, Vector2(8.0, size.y * 0.5 + 2.0), ARROW_REACH, -1.0, color, 4.5)
		return
	var direction := 1.0 if glyph == "right" else -1.0
	Pen.arrow(self, size * 0.5 + Vector2(direction * ARROW_REACH * 0.6, 0.0), ARROW_REACH * 1.6, direction, color, 7.0)


func _build_content() -> void:
	_content = UiKit.vbox(-6)
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	_title = UiKit.label("", 26)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(_title)
	_price_row = UiKit.hbox(8)
	_price_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coin = UiKit.coin_icon(COIN_SIZE)
	_price_row.add_child(_coin)
	_price = UiKit.label("", 32)
	_price_row.add_child(_price)
	_content.add_child(_price_row)


func _refresh_colors() -> void:
	var color := _text_color()
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		add_theme_color_override(state, color)
	for state in ["font_pressed_color", "font_hover_pressed_color"]:
		add_theme_color_override(state, Paper.current.red if _kind == Kind.LINK else color)
	add_theme_color_override("font_disabled_color", color)
	if _title == null:
		return
	# The word moves right to make room for the tick, or for the point of the tag.
	var room := {Kind.TICKED: TICK_SIZE, Kind.TAG: TAG_POINT * 0.6}
	_content.offset_left = room.get(_kind, 0.0)
	_title.label_settings.font_color = color
	_price.label_settings.font_color = color
	_coin.modulate.a = 0.4 if disabled else 1.0


func _text_color() -> Color:
	if _kind == Kind.TICKED:
		return Paper.current.text()
	if disabled:
		return Paper.current.faded()
	match _kind:
		Kind.CIRCLED:
			return Paper.current.red
		Kind.PATCH, Kind.TAG, Kind.ERASE:
			return Ink.WRITING
	return Paper.current.red if button_pressed and not toggle_mode else Paper.current.text()


func _patch_color() -> Color:
	if disabled:
		return Paper.current.tone(Ink.BARE)
	var felt := Ink.RED if _kind == Kind.ERASE else Ink.YELLOW
	if button_pressed:
		return felt.darkened(0.2)
	return felt.lightened(0.25) if is_hovered() else felt


func _update_pivot() -> void:
	pivot_offset = size * 0.5


func _on_down() -> void:
	_scale_to(PRESS_SCALE, PRESS_TIME, Tween.TRANS_QUAD)


func _on_up() -> void:
	_scale_to(1.0, RELEASE_TIME, Tween.TRANS_BACK)


func _scale_to(target: float, duration: float, transition: Tween.TransitionType) -> void:
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	_scale_tween = UiKit.tween(self)
	_scale_tween.set_trans(transition).set_ease(Tween.EASE_OUT)
	_scale_tween.tween_property(self, "scale", Vector2.ONE * target, duration)
