class_name MenuRoot
extends Control
## Root of ui/menu.tscn, the application's main scene. Swaps the screens (main, garage,
## stages, settings) and owns what is behind them: the home scene, or a blank page. DRIVE leaves for the run scene.

const RUN_SCENE := "res://main.tscn"
const HOME := "main"
const DRIVE := "drive"
const PAGE_LAYER := 5 ## above the home scene, below the pen pass

var _page := CanvasLayer.new()
var _pen: PenPass
var _world: HomeWorld
var _holder := Control.new()
var _screen: MenuScreen
var _screen_id := ""


func _ready() -> void:
	Engine.time_scale = 1.0
	Sfx.warm_up()
	Music.stop_shared()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.layer = PAGE_LAYER
	var sheet := ColorRect.new()
	sheet.color = Ink.BARE
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_page.add_child(sheet)
	add_child(_page)
	_pen = PenPass.new(Paper.graph())
	add_child(_pen)
	var text_layer := CanvasLayer.new()
	text_layer.layer = PenPass.TEXT_LAYER
	add_child(text_layer)
	_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_layer.add_child(_holder)
	show_screen(GameState.take_pending_screen())


func _exit_tree() -> void:
	get_tree().quit_on_go_back = true


## Deferred so this press is over before the home screen turns quit_on_go_back on again. Otherwise
## Back from the garage would close the app.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()


## The paper is set first, because a screen takes its text colour from it.
func show_screen(screen_id: String) -> void:
	_set_background(screen_id == HOME)
	var screen := _make_screen(screen_id)
	if screen == null:
		push_error("Unknown menu screen '%s'" % screen_id)
		return
	if _screen != null:
		_holder.remove_child(_screen)
		_screen.queue_free()
	_screen = screen
	_screen_id = screen_id
	_screen.navigate.connect(_on_navigate)
	_holder.add_child(_screen)
	get_tree().quit_on_go_back = screen_id == HOME


## Home is drawn on the selected stage's paper; the other screens are pages of graph paper.
func _set_background(is_home: bool) -> void:
	Paper.current = StageLibrary.get_spec(GameState.selected_stage).paper if is_home else Paper.graph()
	_pen.set_paper(Paper.current)
	_page.visible = not is_home
	if _world != null:
		_world.queue_free()
		_world = null
	if is_home:
		_world = HomeWorld.new()
		add_child(_world)


func current_screen() -> MenuScreen:
	return _screen


func _make_screen(screen_id: String) -> MenuScreen:
	match screen_id:
		"main":
			return HomeScreen.new()
		"garage":
			return GarageScreen.new()
		"stages":
			return StagesScreen.new()
		"settings":
			return SettingsScreen.new()
	return null


func _on_navigate(screen_id: String) -> void:
	if screen_id == DRIVE:
		get_tree().change_scene_to_file(RUN_SCENE)
	else:
		show_screen(screen_id)


func _go_back() -> void:
	if _screen_id != HOME:
		show_screen(HOME)
