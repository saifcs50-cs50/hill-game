class_name PenPass
extends Node
## Turns a scene into a pen drawing. Everything on canvas layers below LAYER is redrawn by
## shaders/pen.gdshader; text goes on TEXT_LAYER so it stays crisp.
##
## A Control on a text layer can still have pen-drawn shapes: add it to the group SHAPES and give it a
## `draw_pen(canvas: CanvasItem)` that draws in the control's own coordinates with colours from Ink.
## Whole nodes, such as the car in the garage, can be added to `under`.

const SHAPES := "pen_shapes"
const GROUP := "pen_pass"
const UNDER_LAYER := 6
const LAYER := 8
const TEXT_LAYER := 10
const NOISE_SIZE := 64
const NOISE_SEED := 4

static var _noise: ImageTexture

var under := CanvasLayer.new()
## Above 1 the pen and the paper's lines get thicker, for a picture that is shown small.
var pen_scale := 1.0:
	set(value):
		pen_scale = value
		_on_resized()

var _rect := ColorRect.new()
var _material := ShaderMaterial.new()


## Draws every visible control of the SHAPES group, each frame because they move and squash.
class ShapeSheet:
	extends Node2D

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		for node in get_tree().get_nodes_in_group(SHAPES):
			var shape := node as Control
			if shape == null or not shape.is_visible_in_tree() or shape.get_viewport() != get_viewport():
				continue
			draw_set_transform_matrix(shape.get_global_transform_with_canvas())
			shape.call("draw_pen", self)


func _init(paper: Paper) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GROUP)
	under.layer = UNDER_LAYER
	under.add_child(ShapeSheet.new())
	add_child(under)
	_material.shader = preload("res://shaders/pen.gdshader")
	_material.set_shader_parameter("noise", _noise_texture())
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.resized.connect(_on_resized)
	var layer := CanvasLayer.new()
	layer.layer = LAYER
	layer.add_child(_rect)
	add_child(layer)
	set_paper(paper)


func _ready() -> void:
	_apply_wobble()
	GameState.settings_changed.connect(_apply_wobble)


func set_paper(paper: Paper) -> void:
	_material.set_shader_parameter("sheet", paper.sheet)
	_material.set_shader_parameter("rule", paper.rule)
	_material.set_shader_parameter("margin", paper.margin)
	_material.set_shader_parameter("ink", paper.ink)
	_material.set_shader_parameter("ruling", paper.ruling)
	_material.set_shader_parameter("dark_paper", paper.is_dark)


func _apply_wobble() -> void:
	_material.set_shader_parameter("wobble", 1.0 if GameState.wobble_on else 0.0)


## The pass that draws the viewport `node` is in.
static func of(node: Node) -> PenPass:
	for candidate in node.get_tree().get_nodes_in_group(GROUP):
		if candidate.get_viewport() == node.get_viewport():
			return candidate as PenPass
	return null


func _on_resized() -> void:
	_material.set_shader_parameter("view_size", _rect.size / pen_scale)


static func _noise_texture() -> ImageTexture:
	if _noise == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = NOISE_SEED
		var bytes := PackedByteArray()
		for i in NOISE_SIZE * NOISE_SIZE * 4:
			bytes.append(rng.randi() % 256)
		_noise = ImageTexture.create_from_image(Image.create_from_data(NOISE_SIZE, NOISE_SIZE, false, Image.FORMAT_RGBA8, bytes))
	return _noise
