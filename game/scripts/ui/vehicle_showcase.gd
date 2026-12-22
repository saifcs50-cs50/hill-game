class_name VehicleShowcase
extends Control
## Shows one vehicle, drawn with the same art as in a run. A vehicle that is not owned yet is only a
## pen sketch with a padlock; buying it colours it in.

const FILL := 0.94
const SLIDE_DISTANCE := 160.0
const SLIDE_TIME := 0.28
const GROUND_REACH := 0.44 ## half the ground line, as a fraction of the width
const LOCK_SIZE := 54.0

var _owned := true
var _slide := 0.0
var _slide_tween: Tween
var _holder := CanvasGroup.new()
var _material := ShaderMaterial.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(PenPass.SHAPES)
	_material.shader = preload("res://shaders/uncoloured.gdshader")
	_holder.material = _material


## The art lives on the pen pass's layer, not in this control, so it is moved along by hand.
func _enter_tree() -> void:
	PenPass.of(self).under.add_child(_holder)


func _exit_tree() -> void:
	_holder.queue_free()


func _process(_delta: float) -> void:
	_holder.visible = is_visible_in_tree()
	_holder.transform = get_global_transform_with_canvas() * _art_transform()


## Shows a vehicle. `slide` is -1 or 1 to slide in from the left or right, 0 for no animation.
func show_vehicle(vehicle_id: String, owned: bool, slide: int = 0) -> void:
	for old in _holder.get_children():
		old.queue_free()
	_holder.add_child(VehiclePreview.build(vehicle_id))
	set_owned(owned)
	if _slide_tween != null and _slide_tween.is_valid():
		_slide_tween.kill()
	_slide = 0.0
	if slide != 0:
		_slide_tween = UiKit.tween(self).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_slide_tween.tween_property(self, "_slide", 0.0, SLIDE_TIME).from(slide * SLIDE_DISTANCE)


func set_owned(owned: bool) -> void:
	_owned = owned
	_material.set_shader_parameter("colour", 1.0 if owned else 0.0)
	queue_redraw()


## The ground the vehicle stands on.
func draw_pen(canvas: CanvasItem) -> void:
	var ground := _art_transform() * Vector2(0.0, VehiclePreview.GROUND_Y)
	var reach := size.x * GROUND_REACH
	var left := Vector2(size.x * 0.5 - reach, ground.y)
	canvas.draw_rect(Rect2(left + Vector2(reach * 0.3, 0.0), Vector2(reach * 1.4, 12.0)), Ink.DENSE)
	canvas.draw_line(left, left + Vector2(reach * 2.0, 0.0), Ink.SOLID, 4.0)


func _draw() -> void:
	if not _owned:
		Pen.padlock(self, Vector2(size.x - LOCK_SIZE, LOCK_SIZE), LOCK_SIZE, Paper.current.red)


func _art_transform() -> Transform2D:
	var bounds := VehiclePreview.BOUNDS
	var fit := minf(size.x / bounds.size.x, size.y / bounds.size.y) * FILL
	return Transform2D(0.0, Vector2.ONE * fit, 0.0, size * 0.5 - bounds.get_center() * fit + Vector2(_slide, 0.0))
