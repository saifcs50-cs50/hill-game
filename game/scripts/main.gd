extends Node2D
## Demo run: drive as far as possible before the dummy's head hits or fuel runs out.
##
## Test modes (debug builds only): `--autodrive` or a `user://autodrive` file lets a bot drive;
## `--bench` or a `user://bench` file adds three bot vehicles and never ends the run.

const PX_PER_M := 100.0
const START_X := 500.0
## How far above its resting height a vehicle is dropped in.
const SPAWN_DROP := 12.0
const RESULTS_DELAY := 0.9
const SLOW_MOTION := 0.35
const BENCH_BOTS := 3
const PERF_WINDOW := 5.0
const STUCK_SPEED := 40.0
const STUCK_SECONDS := 3.0
const LAG_BEHIND := 1800.0
const SHAKE_DECAY := 40.0
const CRASH_SHAKE := 16.0

## The camera looks ahead of the car, further the faster it goes, and zooms out with speed.
const CAM_AHEAD := Vector2(240.0, -60.0)
const CAM_SPEED_LEAD := 0.28
const CAM_FALL_LEAD := 0.1
const CAM_FALL_MIN := -80.0
const CAM_FALL_MAX := 120.0
const CAM_FOLLOW_RATE := 5.0
const ZOOM_STILL := 1.25
const ZOOM_FAST := 0.9
const ZOOM_FAST_SPEED := 1500.0
const ZOOM_RATE := 2.0

## Each terrain chunk has one arc of coins; one chunk in FUEL_EVERY_CHUNKS also has a fuel can.
const COINS_AT := 1100.0
const COINS_PER_ARC := 5
const COIN_SPACING := 72.0
const COIN_HEIGHT := 72.0
const COIN_ARC_RISE := 48.0
## No coins this close to the start line.
const COIN_FREE_START := 700.0
const FUEL_EVERY_CHUNKS := 6
const FUEL_CHUNK := 4
const FUEL_AT := 1500.0
const FUEL_HEIGHT := 66.0

## With an empty tank the run ends once the car has stayed this slow for this long.
const EMPTY_STOP_SPEED := 30.0
const EMPTY_STOP_SECONDS := 1.2
## This far under the ground means the car has fallen through or off the terrain.
const FALL_DEPTH := 500.0

var _terrain: Terrain
var _car: Vehicle
## The vehicle and stage of this run, fixed at the start so its result is stored under the right names.
var _vehicle_id := ""
var _stage_id := ""
var _bots: Array[Vehicle] = []
var _stuck := {}
var _cam: Camera2D
var _hud: Hud
var _stunts: Stunts
var _audio: RunAudio
var _pause_panel: PausePanel
var _results: ResultsPanel
var _shake := 0.0
var _fuel := 1.0
var _coins := 0
var _best := 0.0
var _running := true
var _stopped_for := 0.0
var _touches := {}
var _autodrive := false
var _bench := false
var _ticks := 0
var _perf_frames := 0
var _perf_time := 0.0
var _perf_worst := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	var modes := test_modes(OS.get_cmdline_user_args(),
		func(path: String) -> bool: return FileAccess.file_exists(path), OS.is_debug_build())
	_bench = modes["bench"]
	_autodrive = modes["autodrive"]
	_vehicle_id = GameState.selected_vehicle
	_stage_id = GameState.selected_stage
	_best = GameState.best_for(_stage_id, _vehicle_id)
	_apply_stage_gravity(_stage_id)
	Paper.current = StageLibrary.get_spec(_stage_id).paper
	add_child(PenPass.new(Paper.current))
	var backdrop := Backdrop.new()
	backdrop.configure(_stage_id)
	add_child(backdrop)
	_terrain = Terrain.new()
	_terrain.configure(_stage_id)
	_terrain.chunk_created.connect(_on_chunk_created)
	add_child(_terrain)
	_terrain.update(START_X)
	_car = _spawn_player(START_X)
	if _bench:
		for i in BENCH_BOTS:
			_bots.append(_spawn_vehicle(START_X - 230.0 * (i + 1), true))
	_cam = Camera2D.new()
	_cam.position = _car.position + CAM_AHEAD
	_cam.zoom = Vector2(ZOOM_STILL, ZOOM_STILL)
	_cam.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(_cam)
	_cam.make_current()
	_cam.reset_physics_interpolation()
	_hud = Hud.new()
	add_child(_hud)
	_stunts = Stunts.new()
	_stunts.trick_landed.connect(_on_trick_landed)
	add_child(_stunts)
	_stunts.watch(_car)
	_audio = RunAudio.new()
	add_child(_audio)
	if not _bench:
		_audio.start(_car, _vehicle_id, _stage_id)


## Which bots this launch asked for. A release build never has any.
static func test_modes(args: PackedStringArray, has_file: Callable, debug_build: bool) -> Dictionary:
	var bench: bool = debug_build and (args.has("--bench") or has_file.call("user://bench"))
	var autodrive: bool = bench or (debug_build and (args.has("--autodrive") or has_file.call("user://autodrive")))
	return {"autodrive": autodrive, "bench": bench}


## Gravity lives in the physics space, which survives scene reloads, so it is set at every run start.
func _apply_stage_gravity(stage_id: String) -> void:
	var gravity: float = Catalog.STAGES[stage_id]["gravity"]
	var space := get_viewport().find_world_2d().space
	PhysicsServer2D.area_set_param(space, PhysicsServer2D.AREA_PARAM_GRAVITY, gravity)


## Android Back arrives as a notification, which also reaches this node while the tree is paused.
## Deferred because nodes cannot be added or removed while a notification is being passed down.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


## Back pauses a run, resumes a paused one and leaves the results for the garage.
func _go_back() -> void:
	if _pause_panel != null:
		_resume()
	elif _results != null:
		_results.go_to_garage()
	elif _running:
		_pause()


func _pause() -> void:
	_touches.clear()
	_hud.set_pedals(false, false)
	_pause_panel = PausePanel.new(_coins)
	_pause_panel.resume_pressed.connect(_resume)
	_pause_panel.quit_pressed.connect(_quit_run)
	add_child(_pause_panel)
	_hud.visible = false
	get_tree().paused = true


func _resume() -> void:
	if _pause_panel == null:
		return
	remove_child(_pause_panel)
	_pause_panel.queue_free()
	_pause_panel = null
	_hud.visible = true
	get_tree().paused = false


func _quit_run() -> void:
	_resume()
	_end_run("RUN ENDED")


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _hud.pause_rect().has_point(event.position):
			if _running:
				_pause()
		elif event.pressed:
			_touches[event.index] = _is_gas_side(event.position)
		else:
			_touches.erase(event.index)
	elif event is InputEventScreenDrag:
		_touches[event.index] = _is_gas_side(event.position)


func _physics_process(delta: float) -> void:
	var body := _car.chassis
	var gas := _touches.values().has(true) or Input.is_physical_key_pressed(KEY_RIGHT)
	var brake := _touches.values().has(false) or Input.is_physical_key_pressed(KEY_LEFT)
	if not _autodrive:
		_car.gas = gas and _running and _fuel > 0.0
		_car.brake = brake and _running
	_hud.set_pedals(_car.gas, _car.brake)
	if _running and not _bench:
		_tick_run(delta, body)
	if _bench:
		_tick_bench(delta)
	_terrain.update(body.global_position.x)
	_follow(delta, body)
	_ticks += 1
	if _autodrive and not _bench and _ticks % 120 == 0:
		print("t=%ds x=%.0f y=%.0f v=%.0f rot=%.2f grounded=%d" % [_ticks / 120, body.global_position.x, body.global_position.y, body.linear_velocity.length(), body.rotation, _car.grounded])


func _process(delta: float) -> void:
	if _running:
		_hud.set_stats(_distance(), maxf(_best, _distance()), _coins, _fuel)
	if OS.is_debug_build():
		_log_perf(delta)


func _log_perf(delta: float) -> void:
	_perf_frames += 1
	_perf_time += delta
	_perf_worst = maxf(_perf_worst, delta)
	if _perf_time < PERF_WINDOW:
		return
	print("PERF fps=%.1f worst_ms=%.1f physics_ms=%.2f process_ms=%.2f vehicles=%d x=%.0f" % [
		_perf_frames / _perf_time, _perf_worst * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		1 + _bots.size(), _car.chassis.global_position.x])
	_perf_frames = 0
	_perf_time = 0.0
	_perf_worst = 0.0


func _spawn_player(x: float) -> Vehicle:
	return _spawn_vehicle(x, _autodrive, _vehicle_id, GameState.upgrades_for(_vehicle_id))


## Without a vehicle id this is a stock starter vehicle, which is what the benchmark bots drive.
func _spawn_vehicle(x: float, bot: bool, vehicle_id: String = Vehicle.DEFAULT_ID, upgrades: Dictionary = {}) -> Vehicle:
	var vehicle := Vehicle.new()
	vehicle.setup(vehicle_id, upgrades)
	vehicle.is_bot = bot
	vehicle.position = Vector2(x, _terrain.height_at(x) - vehicle.ride_height() - SPAWN_DROP)
	vehicle.crashed.connect(_on_crashed.bind(vehicle))
	add_child(vehicle)
	return vehicle


func _tick_run(delta: float, body: RigidBody2D) -> void:
	var had_fuel := _fuel > 0.0
	_fuel = maxf(_fuel - delta / _car.fuel_seconds(), 0.0)
	if had_fuel and _fuel <= 0.0:
		_audio.out_of_fuel()
	if _fuel <= 0.0:
		_stopped_for = _stopped_for + delta if body.linear_velocity.length() < EMPTY_STOP_SPEED else 0.0
		if _stopped_for > EMPTY_STOP_SECONDS:
			_end_run("OUT OF FUEL")
	if body.global_position.y > _terrain.height_at(body.global_position.x) + FALL_DEPTH:
		Sfx.play_crash()
		_end_run("CRASHED!")


## Keeps every benchmark vehicle moving: one that is stuck or far behind is put back.
func _tick_bench(delta: float) -> void:
	var lead_x := _car.chassis.global_position.x
	for i in _bots.size():
		var bot := _bots[i]
		var body := bot.chassis
		var slow := body.linear_velocity.length() < STUCK_SPEED
		_stuck[bot] = _stuck.get(bot, 0.0) + delta if slow else 0.0
		if _stuck[bot] > STUCK_SECONDS or body.global_position.x < lead_x - LAG_BEHIND:
			_stuck.erase(bot)
			bot.queue_free()
			_bots[i] = _spawn_vehicle(lead_x - 260.0 * (i + 1), true)
	var slow_lead := _car.chassis.linear_velocity.length() < STUCK_SPEED
	_stuck[_car] = _stuck.get(_car, 0.0) + delta if slow_lead else 0.0
	if _stuck[_car] > STUCK_SECONDS:
		_respawn_lead()


func _respawn_lead() -> void:
	_stuck.erase(_car)
	var x := _car.chassis.global_position.x + 200.0
	_car.queue_free()
	_car = _spawn_player(x)
	_stunts.watch(_car)


func _follow(delta: float, body: RigidBody2D) -> void:
	var v := body.linear_velocity
	var lead := Vector2(v.x * CAM_SPEED_LEAD, clampf(v.y * CAM_FALL_LEAD, CAM_FALL_MIN, CAM_FALL_MAX))
	var target := body.global_position + CAM_AHEAD + lead
	_cam.global_position = _cam.global_position.lerp(target, 1.0 - exp(-CAM_FOLLOW_RATE * delta))
	_shake = move_toward(_shake, 0.0, SHAKE_DECAY * delta)
	_cam.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * _shake
	var zoom := lerpf(ZOOM_STILL, ZOOM_FAST, clampf(v.length() / ZOOM_FAST_SPEED, 0.0, 1.0))
	_cam.zoom = _cam.zoom.lerp(Vector2(zoom, zoom), 1.0 - exp(-ZOOM_RATE * delta))


func _distance() -> float:
	return maxf((_car.chassis.global_position.x - START_X) / PX_PER_M, 0.0)


func _is_gas_side(point: Vector2) -> bool:
	return point.x >= get_viewport_rect().size.x * 0.5


func _on_chunk_created(chunk: Node2D, index: int) -> void:
	var x0 := index * Terrain.CHUNK_WIDTH
	if x0 + COINS_AT >= START_X + COIN_FREE_START:
		for k in COINS_PER_ARC:
			var x := x0 + COINS_AT + k * COIN_SPACING
			var lift := COIN_HEIGHT + sin(PI * k / (COINS_PER_ARC - 1)) * COIN_ARC_RISE
			_spawn_pickup(chunk, Pickup.COIN, Vector2(x, _terrain.height_at(x) - lift))
	if index > 0 and index % FUEL_EVERY_CHUNKS == FUEL_CHUNK:
		var fuel_x := x0 + FUEL_AT
		_spawn_pickup(chunk, Pickup.FUEL, Vector2(fuel_x, _terrain.height_at(fuel_x) - FUEL_HEIGHT))


func _spawn_pickup(chunk: Node2D, kind: int, at: Vector2) -> void:
	var pickup := Pickup.new()
	pickup.kind = kind
	pickup.position = at
	pickup.collected.connect(_on_collected)
	chunk.add_child(pickup)


## A wreck can still roll over pickups, but the run's coins are banked by then.
func _on_collected(kind: int) -> void:
	if not _running:
		return
	if kind == Pickup.COIN:
		_coins += Catalog.COIN_VALUE
		_audio.coin()
	else:
		_fuel = 1.0
		_stopped_for = 0.0
		_audio.fuel()


func _on_trick_landed(label: String, coins: int, combo: int) -> void:
	if not _running:
		return
	_coins += coins
	Sfx.play_trick(combo)
	_hud.show_trick(label, coins, combo)
	_shake = maxf(_shake, 3.0 + combo)
	if _autodrive:
		print("TRICK %s +%d x%d" % [label, coins, combo])


func _on_crashed(vehicle: Vehicle) -> void:
	if _bench:
		if vehicle == _car:
			_respawn_lead.call_deferred()
		return
	if not _running or vehicle != _car:
		return
	if _autodrive:
		print("HEAD HIT at x=%.0f" % _car.chassis.global_position.x)
	Sfx.play_crash()
	Engine.time_scale = SLOW_MOTION
	_shake = CRASH_SHAKE
	_stunts.break_combo()
	_end_run("CRASHED!")


func _end_run(title: String) -> void:
	if not _running:
		return
	_running = false
	_audio.stop_engine()
	var distance := _distance()
	var is_best := GameState.record_run(_stage_id, _vehicle_id, distance, _coins)
	GameState.add_coins(_coins)
	await get_tree().create_timer(RESULTS_DELAY, true, false, true).timeout
	Engine.time_scale = 1.0
	_hud.visible = false
	_results = ResultsPanel.new()
	add_child(_results)
	_results.show_results(title, distance, _coins, is_best)
