extends RunSuite
## Android Back and the pause button during a run.

const GAS_POINT := Vector2(1000.0, 500.0)


func run() -> void:
	await _test_back_pauses_and_resumes()
	await _test_escape_pauses_and_resumes()
	await _test_pause_button_works_while_driving()
	await _test_quit_run_banks_coins()
	await _test_back_during_crash_and_on_results()
	await _test_back_in_the_garage_goes_home()


func _panel(game: Node) -> Node:
	return game.get_node_or_null("PausePanel")


func _test_back_pauses_and_resumes() -> void:
	tree.quit_on_go_back = true
	var game := await start_run()
	check.call(not tree.quit_on_go_back, "Back must not quit the app during a run")
	touch(0, GAS_POINT, true)
	await ticks(60)
	press_back()
	await tree.process_frame
	check.call(tree.paused, "Back during a run pauses it")
	check.call(_panel(game) != null, "Back during a run shows the pause panel")
	check.call(game._hud._pedals[true].get_theme_stylebox("panel").bg_color == Hud.PANEL, "the gas pedal does not stay lit while paused")
	var x: float = game._car.chassis.global_position.x
	var fuel: float = game._fuel
	await ticks(30)
	check.call(is_equal_approx(x, game._car.chassis.global_position.x), "the car stands still while paused")
	check.call(is_equal_approx(fuel, game._fuel), "fuel does not drain while paused")
	press_back()
	await ticks(2)
	check.call(not tree.paused, "Back on the pause panel resumes")
	check.call(_panel(game) == null, "resuming removes the pause panel")
	check.call(not game._car.gas, "a finger lifted during the pause does not leave the gas stuck on")
	await end_run(game)


func _test_escape_pauses_and_resumes() -> void:
	var game := await start_run()
	for expected: bool in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_cancel"
		event.pressed = true
		tree.root.push_input(event)
		await tree.process_frame
		check.call(tree.paused == expected, "Escape toggles the pause (expected paused=%s)" % expected)
	await end_run(game)


## Android only turns the first finger into mouse clicks, so the pause button must accept a second one.
func _test_pause_button_works_while_driving() -> void:
	var game := await start_run()
	if not game._hud.has_method("pause_rect"):
		check.call(false, "the HUD has a pause button")
		await end_run(game)
		return
	touch(0, GAS_POINT, true)
	touch(1, game._hud.pause_rect().get_center(), true)
	await tree.process_frame
	check.call(tree.paused, "tapping the pause button with a second finger pauses the run")
	var resume := find_button(game, "Resume")
	check.call(resume != null, "the pause panel has a resume button")
	if resume != null:
		resume.pressed.emit()
	await tree.process_frame
	check.call(not tree.paused, "RESUME carries on with the run")
	await end_run(game)
	game = await start_run()
	touch(0, game._hud.pause_rect().get_center(), true)
	touch(0, game._hud.pause_rect().get_center(), false)
	check.call(game._touches.is_empty(), "the pause button does not press a pedal")
	await end_run(game)


func _test_quit_run_banks_coins() -> void:
	load_save({})
	var game := await start_run()
	game._coins = 35
	press_back()
	await tree.process_frame
	var quit := find_button(game, "QuitRun")
	check.call(quit != null, "the pause panel has a quit button")
	if quit != null:
		quit.pressed.emit()
		await tree.process_frame
		check.call(not tree.paused, "quitting the run unpauses the game")
		check.call(state.coins == 35, "quitting the run banks its coins (got %d)" % state.coins)
		check.call(state.runs_played == 1, "a run you quit still counts as one run (got %d)" % state.runs_played)
		var shown_distance: String = game._hud._distance.text
		for body: RigidBody2D in [game._car.chassis] + game._car.wheels:
			body.linear_velocity.x = 600.0
		await ticks(60)
		check.call(game._hud._distance.text == shown_distance, "the distance on screen stops at the end of the run")
		press_back()
		await tree.process_frame
		check.call(not tree.paused, "Back does nothing in the moment before the results show")
	await end_run(game)


func _test_back_during_crash_and_on_results() -> void:
	var game := await start_run()
	game._end_run("CRASHED!")
	var shown := await wait_until(func() -> bool: return find_button(game, "Garage") != null)
	check.call(shown, "the results panel appears after a crash")
	press_back()
	var in_menu := await wait_until(func() -> bool: return tree.current_scene is MenuRoot)
	check.call(in_menu, "Back on the results panel goes to the menu")
	if in_menu:
		tree.unload_current_scene()
	await end_run(game)


func _test_back_in_the_garage_goes_home() -> void:
	state.pending_screen = "garage"
	var menu: MenuRoot = load("res://ui/menu.tscn").instantiate()
	tree.root.add_child(menu)
	press_back()
	await tree.process_frame
	check.call(menu.current_screen() is HomeScreen, "Back in the garage goes to the home screen")
	check.call(tree.quit_on_go_back, "Back on the home screen closes the app")
	menu.free()
