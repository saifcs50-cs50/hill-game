extends RunSuite
## Sounds play on the right events and the two switches in Settings mute them live.

const GAS_POINT := Vector2(1000.0, 500.0)


func run() -> void:
	Sfx.warm_up()
	await tree.process_frame
	_test_switches_mute_the_buses()
	_test_saved_switches_apply_on_load()
	await _test_settings_screen_switches()
	await _test_engine_follows_the_car()
	await _test_event_sounds()
	await _test_landing_thud()
	await _test_ui_press_clicks()
	await _test_music_is_opt_in()


func _is_playing(id: StringName) -> bool:
	return Sfx._pool._players.any(func(player: AudioStreamPlayer) -> bool:
		return player.playing and player.stream == SfxBank.streams()[id])


func _silence() -> void:
	for player: AudioStreamPlayer in Sfx._pool._players:
		player.stop()


func _is_muted(bus: StringName) -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(bus))


func _test_switches_mute_the_buses() -> void:
	AudioBuses.ensure()
	for on: bool in [true, false, true]:
		state.set_sfx(on)
		check.call(_is_muted(AudioBuses.SFX) != on, "sound effects %s sets the SFX bus mute" % ("on" if on else "off"))
		state.set_music(on)
		check.call(_is_muted(AudioBuses.MUSIC) != on, "music %s sets the Music bus mute" % ("on" if on else "off"))


func _test_saved_switches_apply_on_load() -> void:
	var save := garage_save("hatchback", 0)
	save["settings"] = {"music": true, "sfx": false}
	load_save(save)
	check.call(_is_muted(AudioBuses.SFX), "sound effects saved as off start muted")
	check.call(not _is_muted(AudioBuses.MUSIC), "music saved as on starts unmuted")
	load_save({})
	check.call(not _is_muted(AudioBuses.SFX), "a new game starts with sound effects on")
	check.call(_is_muted(AudioBuses.MUSIC), "a new game starts with music off")
	save["meta"]["version"] = 1
	load_save(save)
	check.call(not state.music_on, "music in an old save starts off: that switch never did anything")
	check.call(not state.sfx_on, "sound effects in an old save keep their setting")


func _test_settings_screen_switches() -> void:
	load_save({})
	var screen := SettingsScreen.new()
	tree.root.add_child(screen)
	await tree.process_frame
	var toggle := find_button(screen, "Toggle_Soundeffects")
	toggle.button_pressed = false
	check.call(_is_muted(AudioBuses.SFX), "the Sound effects switch mutes at once")
	toggle.button_pressed = true
	check.call(not _is_muted(AudioBuses.SFX), "the Sound effects switch unmutes at once")
	screen.free()


func _test_engine_follows_the_car() -> void:
	load_save({})
	var game := await start_run()
	var engines := game._car.get_children().filter(func(node: Node) -> bool: return node is EngineSound) as Array
	check.call(engines.size() == 1, "the player's car has one engine sound (got %d)" % engines.size())
	if engines.size() == 1:
		var engine: EngineSound = engines[0]
		var idle := engine.current_rpm()
		touch(0, GAS_POINT, true)
		await ticks(120)
		check.call(engine.current_rpm() > idle + 0.2, "the engine revs up with the gas held (%.2f to %.2f)" % [idle, engine.current_rpm()])
		check.call(engine._players.all(func(player: AudioStreamPlayer) -> bool: return player.playing and player.bus == AudioBuses.SFX),
			"the engine loops play on the bus the Sound effects switch mutes")
	await end_run(game)


func _test_event_sounds() -> void:
	var game := await start_run()
	_silence()
	game._on_collected(Pickup.COIN)
	check.call(_is_playing(&"coin"), "a coin makes a sound")
	game._on_collected(Pickup.FUEL)
	check.call(_is_playing(&"fuel"), "a fuel can makes a sound")
	game._on_trick_landed("BACKFLIP", 30, 1)
	check.call(_is_playing(&"trick"), "a trick makes a sound")
	game._fuel = 0.0001
	await ticks(3)
	check.call(_is_playing(&"out_of_fuel"), "an empty tank makes a sound")
	game._car.crashed.emit()
	check.call(_is_playing(&"crash"), "a crash makes a sound")
	await end_run(game)


func _test_landing_thud() -> void:
	var game := await start_run()
	await ticks(120)
	_silence()
	for body: RigidBody2D in [game._car.chassis] + game._car.wheels:
		body.linear_velocity = Vector2(0.0, -500.0)
	var landed := await wait_until(func() -> bool: return _is_playing(&"thud_soft"))
	check.call(landed, "landing after a jump makes a thud")
	await end_run(game)


func _test_ui_press_clicks() -> void:
	var button := UiButton.create("TEST")
	tree.root.add_child(button)
	_silence()
	button.pressed.emit()
	check.call(_is_playing(&"ui_click"), "pressing a button clicks")
	button.free()
	await tree.process_frame


func _music_playing() -> bool:
	return is_instance_valid(Music._shared) and Music._shared._players.any(
		func(player: AudioStreamPlayer) -> bool: return player.playing)


func _test_music_is_opt_in() -> void:
	load_save({})
	var game := await start_run()
	await ticks(60)
	check.call(not _music_playing(), "no music plays unless it is switched on")
	await end_run(game)
	state.set_music(true)
	game = await start_run()
	check.call(await wait_until(_music_playing), "the stage groove plays once music is switched on")
	await end_run(game)
	var menu: Node = load("res://ui/menu.tscn").instantiate()
	tree.root.add_child(menu)
	check.call(await wait_until(func() -> bool: return not _music_playing()), "the stage groove stops in the menu")
	menu.free()
