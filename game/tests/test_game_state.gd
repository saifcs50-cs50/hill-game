extends RunSuite
## Buying, upgrading, best distances and the save file, on the throwaway save.

var _corrupt_path: String:
	get:
		return save_path.get_basename() + ".corrupt.cfg"


func run() -> void:
	_test_new_game()
	_test_buying_needs_coins()
	_test_upgrades_need_coins_and_stop_at_the_cap()
	_test_selecting_needs_ownership()
	_test_best_distance_only_improves()
	_test_save_survives_a_reload()
	_test_reset_keeps_the_settings()
	_test_damaged_file_is_set_aside()
	_test_bad_values_are_repaired()
	_test_oldest_save_is_migrated()


func _rich(coins: int) -> Dictionary:
	return {"meta": {"version": 2, "coins": coins}}


func _test_new_game() -> void:
	load_save({})
	check.call(state.coins == 0, "a new game has no coins")
	check.call(state.owns_vehicle("hatchback") and state.owns_stage("meadow"), "the starters are owned")
	check.call(not state.owns_vehicle("pickup") and not state.owns_stage("desert"), "nothing else is")
	check.call(not state.music_on and state.sfx_on, "music starts off, effects start on")


func _test_buying_needs_coins() -> void:
	var price: int = Catalog.VEHICLES["pickup"]["price"]
	load_save(_rich(price - 1))
	check.call(not state.buy_vehicle("pickup"), "one coin short buys no vehicle")
	check.call(state.coins == price - 1 and not state.owns_vehicle("pickup"), "a refused purchase changes nothing")
	load_save(_rich(price + 7))
	check.call(state.buy_vehicle("pickup"), "enough coins buys the vehicle")
	check.call(state.coins == 7 and state.owns_vehicle("pickup"), "the price is taken once")
	check.call(not state.buy_vehicle("pickup") and state.coins == 7, "an owned vehicle is not sold twice")
	check.call(not state.buy_vehicle("tank"), "an unknown vehicle cannot be bought")
	var stage_price: int = Catalog.STAGES["desert"]["price"]
	load_save(_rich(stage_price - 1))
	check.call(not state.buy_stage("desert"), "one coin short buys no stage")
	load_save(_rich(stage_price))
	check.call(state.buy_stage("desert") and state.coins == 0 and state.owns_stage("desert"), "a stage can be bought")


func _test_upgrades_need_coins_and_stop_at_the_cap() -> void:
	var cost := Catalog.upgrade_cost("hatchback", 0)
	load_save(_rich(cost - 1))
	check.call(not state.upgrade("hatchback", "engine"), "one coin short buys no upgrade")
	load_save(_rich(cost))
	check.call(state.upgrade("hatchback", "engine"), "enough coins buys a level")
	check.call(state.coins == 0 and state.upgrade_level("hatchback", "engine") == 1, "the level is paid for")
	load_save(_rich(1000000))
	check.call(not state.upgrade("pickup", "engine"), "a vehicle that is not owned cannot be upgraded")
	check.call(not state.upgrade("hatchback", "wings"), "an unknown part cannot be upgraded")
	load_save(garage_save("hatchback", Catalog.MAX_UPGRADE_LEVEL))
	state.add_coins(1000000)
	check.call(state.next_upgrade_cost("hatchback", "fuel") == -1, "a maxed part has no next price")
	check.call(not state.upgrade("hatchback", "fuel") and state.coins == 1000000, "nothing is sold past level 10")


func _test_selecting_needs_ownership() -> void:
	load_save({})
	check.call(not state.select_vehicle("pickup") and state.selected_vehicle == "hatchback", "no driving an unowned vehicle")
	check.call(not state.select_stage("moon") and state.selected_stage == "meadow", "no playing an unowned stage")


func _test_best_distance_only_improves() -> void:
	load_save({})
	check.call(state.record_run("meadow", "hatchback", 50.0, 20), "a first run is a best")
	check.call(not state.record_run("meadow", "hatchback", 30.0, 10), "a shorter run is not")
	check.call(state.best_for("meadow", "hatchback") == 50.0, "the longer distance stays")
	check.call(state.record_run("meadow", "hatchback", 75.0, 0), "a longer run is")
	check.call(state.runs_played == 3 and state.total_coins_earned == 30, "the lifetime numbers add up")
	check.call(is_equal_approx(state.total_distance_m, 155.0), "the lifetime distance adds up")
	check.call(state.coins == 0, "recording a run does not pay it out")


func _test_save_survives_a_reload() -> void:
	load_save(_rich(Catalog.VEHICLES["pickup"]["price"] + Catalog.upgrade_cost("pickup", 0)))
	state.buy_vehicle("pickup")
	state.select_vehicle("pickup")
	state.upgrade("pickup", "tyres")
	state.record_run("meadow", "pickup", 88.5, 5)
	state.add_coins(42)
	state.set_music(true)
	state.set_sfx(false)
	state.load_game()
	check.call(state.coins == 42 and state.selected_vehicle == "pickup", "coins and choice come back")
	check.call(state.owns_vehicle("pickup") and state.upgrade_level("pickup", "tyres") == 1, "purchases come back")
	check.call(state.best_for("meadow", "pickup") == 88.5 and state.runs_played == 1, "records come back")
	check.call(state.music_on and not state.sfx_on, "settings come back")
	state.set_music(false)
	state.set_sfx(true)


func _test_reset_keeps_the_settings() -> void:
	load_save(_rich(500))
	state.set_sfx(false)
	state.reset_progress()
	check.call(state.coins == 0 and not state.sfx_on, "erasing progress keeps the switches")
	state.set_sfx(true)


func _test_damaged_file_is_set_aside() -> void:
	DirAccess.remove_absolute(_corrupt_path)
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string("[meta\ncoins = = 12 (((")
	file.close()
	state.load_game()
	check.call(state.coins == 0 and state.owns_vehicle("hatchback"), "a damaged save starts a fresh game")
	check.call(FileAccess.file_exists(_corrupt_path), "the damaged file is kept beside it")
	DirAccess.remove_absolute(_corrupt_path)


func _test_bad_values_are_repaired() -> void:
	load_save({
		"meta": {"version": 2, "coins": -40, "vehicle": "supercar", "stage": 7},
		"owned": {"vehicles": "all of them", "stages": ["desert", "mars", "desert"]},
		"upgrades.hatchback": {"engine": 99, "tyres": "fast"},
		"stats": {"runs": -3},
		"settings": {"music": "yes", "sfx": "no"},
	})
	check.call(state.coins == 0, "negative coins become zero")
	check.call(state.selected_vehicle == "hatchback" and state.selected_stage == "meadow", "a choice that is not owned falls back")
	check.call(state.owns_stage("desert") and not state.owns_stage("mars"), "only real stages are kept")
	check.call(not state.owns_vehicle("supercar"), "a list of the wrong type gives nothing")
	check.call(state.upgrade_level("hatchback", "engine") == Catalog.MAX_UPGRADE_LEVEL, "a level is capped")
	check.call(state.upgrade_level("hatchback", "tyres") == 0, "a word is not a level")
	check.call(state.runs_played == 0, "negative runs become zero")
	check.call(not state.music_on and state.sfx_on, "switches that are not true or false keep their defaults")


func _test_oldest_save_is_migrated() -> void:
	load_save({"run": {"best": 61.0}})
	check.call(state.best_for("meadow", "hatchback") == 61.0, "the first version's best is carried over")
