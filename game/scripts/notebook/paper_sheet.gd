class_name PaperSheet
extends Control
## A loose page laid over the game, with punched holes down the left and a hatched shadow.
## The pause note and the results are written on one.

const SHADOW_OFFSET := Vector2(12.0, 12.0)
const OUTLINE_WIDTH := 4.0
const HOLE_X := 32.0
const HOLE_RADIUS := 9.0
const HOLE_GAP := 104.0


func _init(sheet_size: Vector2, tilt_degrees: float) -> void:
	custom_minimum_size = sheet_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(PenPass.SHAPES)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	# A container resets the rotation of its children whenever it lays them out.
	draw.connect(func() -> void: rotation_degrees = tilt_degrees)


func draw_pen(canvas: CanvasItem) -> void:
	var page := Rect2(Vector2.ZERO, size)
	var solid := Paper.current.tone(Ink.SOLID)
	canvas.draw_rect(Rect2(page.position + SHADOW_OFFSET, page.size).grow(OUTLINE_WIDTH * 0.5), Paper.current.tone(Ink.DENSE))
	canvas.draw_rect(page.grow(OUTLINE_WIDTH), solid)
	canvas.draw_rect(page, Paper.current.tone(Ink.BARE))
	var y := HOLE_GAP * 0.5
	while y < size.y - HOLE_RADIUS:
		canvas.draw_circle(Vector2(HOLE_X, y), HOLE_RADIUS, solid)
		y += HOLE_GAP
