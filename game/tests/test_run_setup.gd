extends RunSuite
## The chosen vehicle, its upgrades and its fuel tank decide how the run drives.

const GAS_POINT := Vector2(1000.0, 500.0)
## Two seconds: long enough to pull apart, short enough that full gas has not flipped anyone yet.
const DRIVE_TICKS := 240
const IDLE_TICKS := 120


func run() -> void:
	await _test_selected_vehicle_is_driven()
	await _test_upgrades_change_the_drive()
	await _test_fuel_tank_lasts_longer()
	await _test_best_belongs_to_the_vehicle_driven()
	await _test_coins_after_the_run_do_not_count()
	_test_old_bests_are_cleaned_once()
	await _test_camera_moves_with_physics()
	_test_bot_modes_need_a_debug_build()


func _test_selected_vehicle_is_driven() -> void:
	for id: String in Catalog.VEHICLE_ORDER:
		load_save(garage_save(id, 0))
		var game: Node = load(RUN_SCENE).instantiate()
		tree.root.add_child(game)
		var car: Vehicle = game._car
		var expected: Script = VehicleSpecs.make(id).get_script()
		check.call(car._spec.get_script() == expected, "the run drives the selected vehicle (%s)" % id)
		var bottom := car.position.y + car.ride_height()
		var gap: float = game._terrain.height_at(car.position.x) - bottom
		check.call(gap > 0.0 and gap < 30.0, "%s starts just above the ground (gap %.0f px)" % [id, gap])
		await end_run(game)


## Holds the gas for DRIVE_TICKS and returns the distance in metres.
func _drive(vehicle: String, level: int) -> float:
	load_save(garage_save(vehicle, level))
	var game := await start_run()
	touch(0, GAS_POINT, true)
	await ticks(DRIVE_TICKS)
	check.call(game._running, "%s level %d is still driving when measured" % [vehicle, level])
	var distance: float = game._distance()
	await end_run(game)
	return distance


func _test_upgrades_change_the_drive() -> void:
	var stock := await _drive("hatchback", 0)
	var upgraded := await _drive("hatchback", Catalog.MAX_UPGRADE_LEVEL)
	var other := await _drive("supercar", 0)
	print("DRIVE 2 s of gas: hatchback stock %.1f m, hatchback level 10 %.1f m, supercar stock %.1f m" % [
		stock, upgraded, other])
	check.call(upgraded > stock * 1.1, "a fully upgraded hatchback gets further than a stock one")
	check.call(other > stock * 1.1, "a supercar gets further than a hatchback")


## Fuel used by a parked car with this tank level.
func _idle_fuel_use(level: int) -> float:
	load_save(garage_save("hatchback", level))
	var game := await start_run()
	var before: float = game._fuel
	await ticks(IDLE_TICKS)
	var used: float = before - game._fuel
	await end_run(game)
	return used


func _test_fuel_tank_lasts_longer() -> void:
	var stock := await _idle_fuel_use(0)
	var ratio := stock / await _idle_fuel_use(Catalog.MAX_UPGRADE_LEVEL)
	check.call(absf(ratio - Catalog.upgrade_effect("fuel", Catalog.MAX_UPGRADE_LEVEL)) < 0.05,
		"a level 10 tank drains at the upgraded rate (ratio %.2f)" % ratio)


func _test_best_belongs_to_the_vehicle_driven() -> void:
	load_save(garage_save("monster", 0))
	var game := await start_run()
	touch(0, GAS_POINT, true)
	await ticks(DRIVE_TICKS)
	state.select_vehicle("hatchback")
	game._end_run("CRASHED!")
	check.call(state.best_for("meadow", "monster") > 0.0, "the best is stored for the vehicle that was driven")
	check.call(state.best_for("meadow", "hatchback") == 0.0, "no other vehicle gets that best")
	await end_run(game)


## Coins are banked the moment the run ends, so later pickups must not inflate the results panel.
func _test_coins_after_the_run_do_not_count() -> void:
	load_save({})
	var game := await start_run()
	game._on_collected(Pickup.COIN)
	game._end_run("CRASHED!")
	game._on_collected(Pickup.COIN)
	check.call(game._coins == state.coins, "the results show the coins that were banked (%d, banked %d)" % [game._coins, state.coins])
	await end_run(game)


## Version 1 saved hatchback distances under whichever vehicle was selected.
func _test_old_bests_are_cleaned_once() -> void:
	var save := garage_save("monster", 3)
	save["best.meadow"] = {"hatchback": 120.0, "monster": 340.0}
	save["meta"]["version"] = 1
	load_save(save)
	check.call(state.best_for("meadow", "hatchback") == 120.0, "an old hatchback best is kept")
	check.call(state.best_for("meadow", "monster") == 0.0, "an old best of another vehicle is dropped")
	check.call(state.upgrade_level("monster", "engine") == 3, "old upgrades are kept")
	state.record_run("meadow", "monster", 200.0, 0)
	state.load_game()
	check.call(state.best_for("meadow", "monster") == 200.0, "a best from this version survives a reload")


## Anything else makes Godot warn on every run, because physics interpolation is on.
func _test_camera_moves_with_physics() -> void:
	load_save({})
	var game := await start_run()
	check.call(game._cam.process_callback == Camera2D.CAMERA2D_PROCESS_PHYSICS,
		"the camera is set to the physics step")
	await end_run(game)


func _test_bot_modes_need_a_debug_build() -> void:
	var main: GDScript = load("res://scripts/main.gd")
	var none := PackedStringArray()
	var nothing := func(_path: String) -> bool: return false
	var everything := func(_path: String) -> bool: return true
	var both := PackedStringArray(["--autodrive", "--bench"])
	check.call(main.test_modes(none, nothing, true) == {"autodrive": false, "bench": false}, "a normal run has no bot")
	check.call(main.test_modes(none, everything, true) == {"autodrive": true, "bench": true}, "debug files start the bots")
	check.call(main.test_modes(PackedStringArray(["--autodrive"]), nothing, true) == {"autodrive": true, "bench": false},
		"--autodrive starts one bot")
	check.call(main.test_modes(both, everything, false) == {"autodrive": false, "bench": false},
		"a release build ignores the files and arguments")
