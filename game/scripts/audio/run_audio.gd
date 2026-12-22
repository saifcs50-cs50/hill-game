class_name RunAudio
extends Node
## Everything you hear during a run: the engine, the event sounds and the stage groove.
## The run scene calls it when something happens; landings it notices by itself.

## Engine voice per vehicle: below 1.0 is deeper, above is higher.
const ENGINE_PITCH := {"hatchback": 1.0, "pickup": 0.9, "monster": 0.8, "supercar": 1.2}
const COIN_CHAIN_SECONDS := 0.7
const LANDING_MIN_AIR := 0.25
## Falling speeds (px/s) that map to the softest and the hardest landing thud.
const LANDING_SPEED_MIN := 120.0
const LANDING_SPEED_MAX := 900.0

var _vehicle: Vehicle
var _engine: EngineSound
var _coin_chain := 0
var _since_coin := INF
var _air_time := 0.0
var _fall_speed := 0.0


## Starts the engine of `vehicle` and, if music is switched on, the groove of `stage_id`.
func start(vehicle: Vehicle, vehicle_id: String, stage_id: String) -> void:
	_vehicle = vehicle
	Sfx.warm_up()
	_engine = EngineSound.new()
	_engine.pitch_bias = ENGINE_PITCH.get(vehicle_id, 1.0)
	vehicle.add_child(_engine)
	_engine.bind(vehicle)
	if GameState.music_on:
		Music.shared().play(stage_id)


func stop_engine() -> void:
	if _engine != null:
		_engine.active = false


func coin() -> void:
	_coin_chain = _coin_chain + 1 if _since_coin < COIN_CHAIN_SECONDS else 0
	_since_coin = 0.0
	Sfx.play_coin(_coin_chain)


## A can picked up while coasting on an empty tank also brings the engine back.
func fuel() -> void:
	if _engine != null:
		_engine.active = true
	Sfx.play_fuel()


func out_of_fuel() -> void:
	stop_engine()
	Sfx.play_out_of_fuel()


func _physics_process(delta: float) -> void:
	_since_coin += delta
	if _vehicle == null or not is_instance_valid(_vehicle):
		return
	if _vehicle.grounded == 0:
		_air_time += delta
		_fall_speed = _vehicle.chassis.linear_velocity.y
		return
	if _air_time >= LANDING_MIN_AIR:
		Sfx.play_landing(inverse_lerp(LANDING_SPEED_MIN, LANDING_SPEED_MAX, _fall_speed))
	_air_time = 0.0
