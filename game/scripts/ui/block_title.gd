class_name BlockTitle
extends Control
## The game's name in block letters with a hatched side, like a title doodled on a book cover.

const LETTER_SIZE := 168
const DEPTH := 12
const OUTLINE := 10

var _text := ""


func _init(text: String) -> void:
	_text = text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(PenPass.SHAPES)
	custom_minimum_size = Vector2(UiKit.BLOCK.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE).x + DEPTH, 146.0)


func draw_pen(canvas: CanvasItem) -> void:
	var at := Vector2(-6.0, 130.0)
	for step in range(DEPTH, 0, -1):
		_write(canvas, at + Vector2.ONE * step, Paper.current.tone(Ink.DENSE))
	canvas.draw_string_outline(UiKit.BLOCK, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE, OUTLINE, Paper.current.tone(Color.BLACK))
	_write(canvas, at, Paper.current.tone(Ink.BARE))


func _write(canvas: CanvasItem, at: Vector2, color: Color) -> void:
	canvas.draw_string(UiKit.BLOCK, at, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, LETTER_SIZE, color)
