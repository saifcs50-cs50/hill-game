class_name Pen
extends RefCounted
## Marks drawn by hand on top of the pen pass, next to the text: underlines, rings, ticks.

const RING_POINTS := 64
const RING_START := -2.2
const RING_TURNS := 1.12 ## goes round a little more than once, like a real circled word


static func stroke(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	canvas.draw_polyline(points, color, width, true)
	canvas.draw_circle(points[0], width * 0.5, color, true, -1.0, true)
	canvas.draw_circle(points[-1], width * 0.5, color, true, -1.0, true)


static func underline(canvas: CanvasItem, from: Vector2, length: float, color: Color, width: float = 3.0) -> void:
	stroke(canvas, PackedVector2Array([from, from + Vector2(length * 0.5, -3.0), from + Vector2(length, 1.0)]), color, width)


static func ring(canvas: CanvasItem, center: Vector2, radii: Vector2, color: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in RING_POINTS:
		var along := float(i) / (RING_POINTS - 1)
		var reach := 1.0 + 0.07 * along + 0.015 * sin(i * 0.55)
		points.append(center + Vector2.from_angle(RING_START + TAU * RING_TURNS * along) * radii * reach)
	stroke(canvas, points, color, width)


static func tick(canvas: CanvasItem, corner: Vector2, size: float, color: Color, width: float = 6.0) -> void:
	stroke(canvas, PackedVector2Array([corner + Vector2(-0.4, -0.36) * size, corner, corner + Vector2(0.7, -1.0) * size]), color, width)


## An arrowhead pointing left (direction -1) or right (1).
static func arrow(canvas: CanvasItem, tip: Vector2, reach: float, direction: float, color: Color, width: float) -> void:
	stroke(canvas, PackedVector2Array([tip + Vector2(-direction * reach * 0.8, -reach), tip, tip + Vector2(-direction * reach * 0.9, reach * 0.9)]), color, width)


static func coin(canvas: CanvasItem, center: Vector2, radius: float) -> void:
	canvas.draw_circle(center, radius, Ink.WRITING, true, -1.0, true)
	canvas.draw_circle(center, radius * 0.88, Ink.YELLOW, true, -1.0, true)
	canvas.draw_circle(center, radius * 0.56, Ink.YELLOW_LIGHT, true, -1.0, true)


static func padlock(canvas: CanvasItem, center: Vector2, size: float, color: Color) -> void:
	canvas.draw_arc(center + Vector2(0.0, -0.1) * size, 0.26 * size, PI, TAU, 20, color, size * 0.1, true)
	canvas.draw_rect(Rect2(center + Vector2(-0.4, -0.1) * size, Vector2(0.8, 0.6) * size), color)
	canvas.draw_circle(center + Vector2(0.0, 0.18) * size, 0.09 * size, Paper.current.sheet, true, -1.0, true)
