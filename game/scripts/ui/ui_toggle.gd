class_name UiToggle
extends UiButton
## A settings line: a hand-drawn box that gets a red tick when the setting is on, and its name.

const BOX := 44.0
const TEXT_GAP := 26.0


static func make_toggle(caption_text: String, is_on: bool) -> UiToggle:
	var toggle := UiToggle.new()
	toggle.custom_minimum_size = Vector2(0.0, UiKit.BUTTON_HEIGHT)
	toggle.toggle_mode = true
	toggle.apply_kind(Kind.LINK)
	toggle.set_pressed_no_signal(is_on)
	toggle.set_meta("caption", caption_text)
	toggle.toggled.connect(func(_is_on: bool) -> void: toggle.queue_redraw())
	return toggle


func draw_pen(canvas: CanvasItem) -> void:
	canvas.draw_rect(_box(), Ink.BARE)
	canvas.draw_rect(_box(), Ink.SOLID, false, 3.5)


func _draw() -> void:
	var ink := Paper.current.text()
	var baseline := size.y * 0.5 + 15.0
	var text_x := BOX + TEXT_GAP
	draw_string(UiKit.HAND, Vector2(text_x, baseline), get_meta("caption"), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 44, ink)
	draw_string(UiKit.HAND, Vector2(0.0, baseline), "on" if button_pressed else "off", HORIZONTAL_ALIGNMENT_RIGHT, size.x,
		40, ink if button_pressed else Paper.current.faded())
	if button_pressed:
		Pen.tick(self, _box().get_center() + Vector2(-4.0, 13.0), 38.0, Paper.current.red, 7.0)


func _box() -> Rect2:
	return Rect2(4.0, (size.y - BOX) * 0.5, BOX, BOX)
