class_name RunSuite
extends RefCounted
## Base for test suites that drive the real run scene. Progress goes to a throwaway save file, so
## running the tests never touches the player's own save.

const RUN_SCENE := "res://main.tscn"
const MAX_WAIT_FRAMES := 1200

var tree: SceneTree
var check: Callable
var state: Node
## One file per process, so suites can run at the same time.
var save_path := "user://test_save_%d.cfg" % OS.get_process_id()


func setup(scene_tree: SceneTree, check_function: Callable) -> void:
	tree = scene_tree
	check = check_function
	state = tree.root.get_node("GameState")
	state.save_path = save_path
	load_save({})


func tear_down() -> void:
	DirAccess.remove_absolute(save_path)
	state.load_game()


func run() -> void:
	pass


## Replaces the test save with `sections` ({section: {key: value}}) and loads it. Empty = no save.
func load_save(sections: Dictionary) -> void:
	DirAccess.remove_absolute(save_path)
	if not sections.is_empty():
		var file := ConfigFile.new()
		for section: String in sections:
			for key: String in sections[section]:
				file.set_value(section, key, sections[section][key])
		file.save(save_path)
	state.load_game()


## A current-version save that owns every vehicle and stage, with `vehicle` at `level` in everything.
func garage_save(vehicle: String, level: int, stage: String = "meadow") -> Dictionary:
	var levels := {}
	for key: String in Catalog.UPGRADE_KEYS:
		levels[key] = level
	return {
		"meta": {"version": 2, "coins": 0, "vehicle": vehicle, "stage": stage},
		"owned": {"vehicles": Catalog.VEHICLE_ORDER, "stages": Catalog.STAGE_ORDER},
		"upgrades." + vehicle: levels,
	}


## Starts a run with a human at the wheel, whatever debug files this machine has.
func start_run() -> Node:
	var game: Node = load(RUN_SCENE).instantiate()
	tree.root.add_child(game)
	game._autodrive = false
	game._car.is_bot = false
	await ticks(2)
	return game


func end_run(game: Node) -> void:
	tree.paused = false
	Engine.time_scale = 1.0
	if is_instance_valid(game):
		game.free()
	await tree.process_frame


func ticks(count: int) -> void:
	for i in count:
		await tree.physics_frame


## Waits until `condition` is true. Returns false if that never happens.
func wait_until(condition: Callable) -> bool:
	for i in MAX_WAIT_FRAMES:
		if condition.call():
			return true
		await tree.process_frame
	return false


func touch(index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	tree.root.push_input(event, true)


## Godot sends the notification first and only then quits if quit_on_go_back is set, so a handler
## that switches it on straight away would close the app. This fails the check instead.
func press_back() -> void:
	tree.root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check.call(not tree.quit_on_go_back, "this Back press must not close the app")


func find_button(parent: Node, node_name: String) -> Button:
	return parent.find_child(node_name, true, false) as Button
