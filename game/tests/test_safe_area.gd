extends RunSuite
## A camera hole or rounded corner must not cover the HUD or the menus.

## Left, top, right, bottom, in viewport units.
const CUTOUT := Vector4(60, 10, 40, 20)


func run() -> void:
	_test_insets_from_the_display()
	await _test_hud_stays_inside()
	await _test_menu_stays_inside()


func _test_insets_from_the_display() -> void:
	var window := Vector2(2400, 1080)
	var viewport := Vector2(1600, 720)
	check.call(UiKit.insets_for(window, Rect2(0, 0, 2400, 1080), viewport) == Vector4.ZERO, "a plain screen needs no inset")
	check.call(UiKit.insets_for(window, Rect2(90, 0, 2250, 1050), viewport).is_equal_approx(Vector4(60, 0, 40, 20)),
		"insets are the covered strips, in viewport units")
	check.call(UiKit.insets_for(window, Rect2(-30, -30, 2500, 1200), viewport) == Vector4.ZERO, "never negative")


func _test_hud_stays_inside() -> void:
	load_save({})
	var game := await start_run()
	var hud: Hud = game._hud
	var screen := tree.root.get_visible_rect().size
	var safe := Rect2(CUTOUT.x, CUTOUT.y, screen.x - CUTOUT.x - CUTOUT.z, screen.y - CUTOUT.y - CUTOUT.w)
	hud.set_insets(CUTOUT)
	await tree.process_frame
	for control: Control in [hud._distance, hud._coins, hud._fuel, hud._pedals[true], hud._pedals[false], hud._pause]:
		check.call(safe.encloses(control.get_global_rect()), "%s is clear of the cutout" % control.get_class())
	await end_run(game)


func _test_menu_stays_inside() -> void:
	var screen := HomeScreen.new()
	screen.set_insets(CUTOUT)
	check.call(screen.get_theme_constant("margin_left") == UiKit.MARGIN + 60, "the menu margin grows on the left")
	check.call(screen.get_theme_constant("margin_bottom") == UiKit.MARGIN + 20, "and at the bottom")
	screen.free()
