class_name PenRule
extends Control
## A pen line across the page, between two rows.


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, 4.0)
	add_to_group(PenPass.SHAPES)


func draw_pen(canvas: CanvasItem) -> void:
	canvas.draw_line(Vector2(0.0, 2.0), Vector2(size.x, 2.0), Paper.current.tone(Ink.SOLID), 2.5)
