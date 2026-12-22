class_name StageThumb
extends Control
## A small picture of a stage, taped onto the page. It is the real stage, drawn once on its own paper.

const SCENE_SIZE := Vector2i(1000, 760)
const SCENE_X := 5200.0
const PEN_SCALE := 2.0 ## thicker pen, because the picture is shown at about a third of its size
const TILT := 1.4
const FRAME_WIDTH := 3.0
const SELECTED_WIDTH := 7.0
const LOCKED_WASH := 0.55
const LOCK_SIZE := 72.0
const TAPE := Vector2(74.0, 24.0)
const TAPE_COLOR := Color(0.93, 0.86, 0.62, 0.85)

var stage_id := "meadow"
var tilt := TILT
var is_locked := false:
	set(value):
		is_locked = value
		queue_redraw()
var is_selected := false:
	set(value):
		is_selected = value
		queue_redraw()

var _picture := SubViewport.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: pivot_offset = size * 0.5)


func _ready() -> void:
	_picture.size = SCENE_SIZE
	_picture.world_2d = World2D.new()
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	var spec := StageLibrary.get_spec(stage_id)
	var backdrop := Backdrop.new()
	backdrop.configure(stage_id)
	_picture.add_child(backdrop)
	var terrain := Terrain.new()
	terrain.configure(stage_id)
	_picture.add_child(terrain)
	terrain.update(SCENE_X)
	terrain.flush_decor()
	var camera := Camera2D.new()
	camera.position = Vector2(SCENE_X, terrain.height_at(SCENE_X) - 110.0)
	_picture.add_child(camera)
	camera.make_current()
	var pass_ := PenPass.new(spec.paper)
	pass_.pen_scale = PEN_SCALE
	_picture.add_child(pass_)
	# The backdrop finds its place in its first _process, so the picture is taken after that.
	await get_tree().process_frame
	await get_tree().process_frame
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	draw_set_transform(size * 0.5, deg_to_rad(tilt))
	var frame := Rect2(-size * 0.5, size)
	var paper := StageLibrary.get_spec(stage_id).paper
	draw_texture_rect_region(_picture.get_texture(), frame, _crop())
	if is_locked:
		draw_rect(frame, Color(paper.sheet, LOCKED_WASH))
		Pen.padlock(self, Vector2.ZERO, LOCK_SIZE, paper.red)
	draw_rect(frame, Paper.current.red if is_selected else Paper.current.ink, false, SELECTED_WIDTH if is_selected else FRAME_WIDTH, true)
	draw_rect(Rect2(Vector2(-TAPE.x * 0.5, frame.position.y - TAPE.y * 0.5), TAPE), TAPE_COLOR)


## The middle of the picture, in the shape of this control.
func _crop() -> Rect2:
	var scene := Vector2(SCENE_SIZE)
	var fit := minf(scene.x / size.x, scene.y / size.y)
	var part := size * fit
	return Rect2((scene - part) * 0.5, part)
