class_name UiKit
extends RefCounted
## Shared parts of the menus and the HUD: fonts, labels, boxes, screen insets and number format.
## Colours come from Paper.current, pen marks from Pen.

const HAND: Font = preload("res://fonts/PatrickHand-Regular.ttf")
const MARKER: Font = preload("res://fonts/PermanentMarker-Regular.ttf")
const BLOCK: Font = preload("res://fonts/ArchivoBlack-Regular.ttf")

const MARGIN := 48
const BUTTON_HEIGHT := 88


## The left, top, right and bottom strips of the window that a camera hole or rounded corner covers,
## in viewport units. `window` and `safe` (the display's safe area) are in pixels.
static func insets_for(window: Vector2, safe: Rect2, viewport: Vector2) -> Vector4:
	var unit := viewport / window
	return Vector4(
		maxf(safe.position.x, 0.0) * unit.x,
		maxf(safe.position.y, 0.0) * unit.y,
		maxf(window.x - safe.end.x, 0.0) * unit.x,
		maxf(window.y - safe.end.y, 0.0) * unit.y)


## The insets of this device. Only phones are asked: on a desktop the safe area is about the whole
## screen, not the game window.
static func screen_insets(viewport: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets_for(Vector2(DisplayServer.window_get_size()),
		Rect2(DisplayServer.get_display_safe_area()), viewport.get_visible_rect().size)


## A line of handwriting in the pen colour of the current paper, or in `color`.
static func label(caption: String, font_size: int, color: Color = Paper.current.text(), font: Font = HAND) -> Label:
	var settings := LabelSettings.new()
	settings.font = font
	settings.font_size = font_size
	settings.font_color = color
	var node := Label.new()
	node.label_settings = settings
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.text = caption
	return node


static func vbox(separation: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hbox(separation: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func spacer() -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return node


## Tween that keeps running at normal speed while Engine.time_scale is slowed (crash slow motion).
static func tween(owner_node: Node) -> Tween:
	var tw := owner_node.create_tween()
	tw.set_ignore_time_scale(true)
	return tw


## 12345 -> "12,345".
static func format_int(value: int) -> String:
	var digits := str(absi(value))
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += ","
		out += digits[i]
	return ("-" if value < 0 else "") + out


static func coin_icon(icon_size: float) -> Control:
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(icon_size, icon_size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.draw.connect(func() -> void: Pen.coin(icon, icon.size * 0.5, icon_size * 0.5))
	return icon
