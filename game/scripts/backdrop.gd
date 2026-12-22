class_name Backdrop
extends CanvasLayer
## A stage's sky and parallax scenery, all drawn in code and built once.
##
## Usage: `var backdrop := Backdrop.new(); backdrop.configure("arctic"); add_child(backdrop)`.
## Ridges are periodic meshes that are only moved each frame
## (see ScrollLayer), so nothing is re-triangulated while playing.

const PERIOD := 2560.0
const DESIGN_HEIGHT := 720.0
const SNOW_LAYER := 5
const EARTH_ANCHOR := Vector2(0.2, 0.34)
const EARTH_RADIUS := 110.0
const MENU_DROP := 0.23 ## how far the ridges sink, as a fraction of the screen height
const MENU_SUN_ANCHOR := Vector2(0.93, 0.74)
const MENU_STARS_TOP := 380.0
const TWINKLE_SPEED := 0.9


## The home screen has text over the upper half, so there everything in the sky moves below it.
var is_behind_menu := false
var stage_id := "meadow"

var _spec: StageSpec
var _scrollers: Array[ScrollLayer] = []
var _stars: Array[MeshInstance2D] = []
var _aurora: Array[MeshInstance2D] = []
var _time := 0.0


func _init() -> void:
	configure("meadow")


## Chooses the stage. Call before add_child.
func configure(p_stage_id: String) -> void:
	_spec = StageLibrary.get_spec(p_stage_id)
	stage_id = _spec.id


func _ready() -> void:
	layer = -10
	_add_sky()
	if _spec.sun_size > 0.0:
		add_child(SkyBuilder.sun_rect(_spec, MENU_SUN_ANCHOR if is_behind_menu else _spec.sun_anchor))
	if _spec.earth:
		_add_earth()
	if _spec.aurora and not is_behind_menu:
		_add_aurora()
	for ridge in _spec.layers:
		_add_ridge(ridge)
	if _spec.snow and not is_behind_menu:
		_add_snow()


func _process(delta: float) -> void:
	_time += delta
	var viewport := get_viewport()
	var camera := viewport.get_camera_2d()
	var cam := camera.get_screen_center_position() if camera else Vector2.ZERO
	var size := viewport.get_visible_rect().size
	for scroller in _scrollers:
		scroller.track(cam, size)
	_animate_sky(cam, size)





func _add_sky() -> void:
	var sky := ColorRect.new()
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.color = _spec.sky_color
	add_child(sky)
	if _spec.star_count > 0:
		for mesh in SkyBuilder.star_meshes(_spec):
			var stars := mesh.apply()
			stars.position.y = MENU_STARS_TOP if is_behind_menu else 0.0
			add_child(stars)
			_stars.append(stars)


func _add_earth() -> void:
	var globe := ColorRect.new()
	globe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var anchor := MENU_SUN_ANCHOR if is_behind_menu else EARTH_ANCHOR
	globe.anchor_left = anchor.x
	globe.anchor_right = anchor.x
	globe.anchor_top = anchor.y
	globe.anchor_bottom = anchor.y
	globe.offset_left = -EARTH_RADIUS
	globe.offset_right = EARTH_RADIUS
	globe.offset_top = -EARTH_RADIUS
	globe.offset_bottom = EARTH_RADIUS
	globe.material = EarthShader.make_material(_spec.terrain_seed)
	add_child(globe)


func _add_aurora() -> void:
	var anchors := [0.3, 0.22, 0.38]
	var meshes := SkyBuilder.aurora_meshes()
	for k in meshes.size():
		var node := meshes[k].apply()
		node.position = Vector2(0.0, DESIGN_HEIGHT * float(anchors[k]))
		node.set_meta("anchor", anchors[k])
		node.set_meta("phase", k * 2.1)
		add_child(node)
		_aurora.append(node)



func _add_ridge(cfg: Dictionary) -> void:
	var ridge := ScrollLayer.new()
	ridge.factor = cfg["factor"]
	ridge.anchor = float(cfg["base"]) + (MENU_DROP if is_behind_menu else 0.0)
	ridge.period = PERIOD
	ridge.mesh = RidgeBuilder.build(cfg, PERIOD).to_mesh()
	add_child(ridge)
	_scrollers.append(ridge)




func _add_snow() -> void:
	add_child(SkyBuilder.snow_particles(60, 70.0, 0.55, 0.75))
	var front := CanvasLayer.new()
	front.layer = SNOW_LAYER
	front.add_child(SkyBuilder.snow_particles(22, 170.0, 0.9, 0.55))
	add_child(front)



func _animate_sky(cam: Vector2, size: Vector2) -> void:
	for i in _stars.size():
		_stars[i].modulate.a = 0.78 + 0.22 * sin(_time * TWINKLE_SPEED * (1.0 + i * 0.4) + i * 2.0)
	for node in _aurora:
		var phase: float = node.get_meta("phase")
		node.position = Vector2(sin(_time * 0.12 + phase) * 50.0 - cam.x * 0.008, size.y * float(node.get_meta("anchor")))
		node.modulate.a = 0.65 + 0.35 * sin(_time * 0.35 + phase * 1.7)
		node.skew = sin(_time * 0.17 + phase) * 0.06
