extends SceneTree
## Headless test runner: `$GODOT --headless --fixed-fps 60 --path game -s res://tests/run_all.gd`
## (--fixed-fps runs the driving tests faster than real time).
## Exits with code 1 if any check fails. `-- --suite=pause` runs only tests/test_pause.gd, so suites
## can run side by side; `-- --suite=basics` runs only the checks in this file.

## Suites that need the autoloads or a live run. They are loaded at run time, once the autoloads exist.
const SUITES: Array[String] = [
	"res://tests/test_pause.gd",
	"res://tests/test_run_setup.gd",
	"res://tests/test_audio_wiring.gd",
	"res://tests/test_game_state.gd",
	"res://tests/test_safe_area.gd",
]

var _failures := 0
var _checks := 0


func _initialize() -> void:
	var only := _requested_suite()
	if only.is_empty() or only == "basics":
		_test_upgrade_costs()
		_test_upgrade_effects()
		_test_terrain_is_deterministic()
		_test_stunt_flip_count()
	for path in SUITES:
		if only.is_empty() or path.ends_with("/test_%s.gd" % only):
			await _run_suite(path)
	_check(_checks > 0, "unknown suite '%s'" % only)
	print("TESTS %d checks, %d failed" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)


func _requested_suite() -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--suite="):
			return argument.trim_prefix("--suite=")
	return ""


func _run_suite(path: String) -> void:
	var script: GDScript = load(path)
	if script == null or not script.can_instantiate():
		_check(false, "%s does not load" % path)
		return
	await process_frame
	var suite: RunSuite = script.new()
	suite.setup(self, _check)
	await suite.run()
	suite.tear_down()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + message)


func _test_upgrade_costs() -> void:
	for id: String in Catalog.VEHICLE_ORDER:
		var previous := 0
		for level in Catalog.MAX_UPGRADE_LEVEL:
			var cost := Catalog.upgrade_cost(id, level)
			_check(cost > previous, "%s upgrade cost must rise at level %d (%d <= %d)" % [id, level, cost, previous])
			_check(cost % 10 == 0, "%s upgrade cost %d should be a round number" % [id, cost])
			previous = cost
	_check(Catalog.upgrade_cost("hatchback", 0) <= 200, "first hatchback upgrade must be affordable after about one run")


func _test_upgrade_effects() -> void:
	_check(is_equal_approx(Catalog.upgrade_effect("engine", 0), 1.0), "stock engine is x1")
	_check(Catalog.upgrade_effect("engine", 10) > Catalog.upgrade_effect("engine", 5), "engine upgrades must help")
	_check(is_equal_approx(Catalog.upgrade_effect("suspension", 10), 1.0), "max suspension quality is 1")


func _test_terrain_is_deterministic() -> void:
	var heights := {}
	for stage_id: String in Catalog.STAGE_ORDER:
		var a := Terrain.new()
		var b := Terrain.new()
		a.configure(stage_id)
		b.configure(stage_id)
		var profile: Array[float] = []
		for x in [0.0, 650.0, 1234.5, 9000.0, 52000.0]:
			_check(is_equal_approx(a.height_at(x), b.height_at(x)), "%s height must match at x=%s" % [stage_id, x])
			profile.append(a.height_at(x))
		_check(is_equal_approx(a.height_at(0.0), a.height_at(500.0)), "%s start area must be flat" % stage_id)
		for other: String in heights:
			_check(heights[other] != profile, "%s and %s must not have the same ground" % [stage_id, other])
		heights[stage_id] = profile
		a.free()
		b.free()


func _test_stunt_flip_count() -> void:
	_check(Stunts.flips_for(TAU - 0.4) == 1, "a slightly short rotation still counts as a flip")
	_check(Stunts.flips_for(-TAU) == 1, "a backwards rotation counts too")
	_check(Stunts.flips_for(PI) == 0, "half a rotation is not a flip")
	_check(Stunts.flips_for(2.0 * TAU) == 2, "two rotations count as two flips")
