class_name HomeWorld
extends Node2D
## The selected vehicle standing on the selected stage, behind the home screen.

## Where on each stage the car stands, in metres: a spot whose hills stay clear of the menu text.
const SPOTS := {"meadow": 47.0, "desert": 120.0, "arctic": 110.0, "moon": 47.0}
const PX_PER_M := 100.0
const START_X := 500.0
const ZOOM := 1.5
const CAMERA_OFFSET := Vector2(-40.0, -120.0)
const AXLE_REACH := 62.0


func _ready() -> void:
	var stage_id := GameState.selected_stage
	var backdrop := Backdrop.new()
	backdrop.configure(stage_id)
	backdrop.is_behind_menu = true
	add_child(backdrop)
	var terrain := Terrain.new()
	terrain.configure(stage_id)
	add_child(terrain)
	var x: float = START_X + float(SPOTS[stage_id]) * PX_PER_M
	terrain.update(x)
	terrain.flush_decor()
	var car := VehiclePreview.build(GameState.selected_vehicle)
	_park(car, terrain, x)
	add_child(car)
	var camera := Camera2D.new()
	camera.position = car.position + CAMERA_OFFSET
	camera.zoom = Vector2.ONE * ZOOM
	add_child(camera)
	camera.make_current()


## Stands the car on the slope at `x`.
func _park(car: Node2D, terrain: Terrain, x: float) -> void:
	var rear := Vector2(x - AXLE_REACH, terrain.height_at(x - AXLE_REACH))
	var front := Vector2(x + AXLE_REACH, terrain.height_at(x + AXLE_REACH))
	car.rotation = (front - rear).angle()
	car.position = (rear + front) * 0.5 + Vector2(0.0, -VehiclePreview.GROUND_Y).rotated(car.rotation)
