class_name PausePanel
extends CanvasLayer
## Shown while a run is paused: RESUME carries on, QUIT RUN ends the run and keeps its coins.
## The run scene owns the pause itself; this panel only reports what was pressed.

signal resume_pressed
signal quit_pressed

const LAYER := 20
const PANEL_WIDTH := 620.0
const BUTTON_HEIGHT := 96.0
const FADE_TIME := 0.12
const DIM_COLOR := Color(0.05, 0.02, 0.12, 0.6)

var _coins := 0


func _init(coins: int = 0) -> void:
	name = "PausePanel"
	_coins = coins


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	var panel := UiKit.panel(Color(0.09, 0.06, 0.22, 0.94), UiKit.PANEL_RADIUS, 30)
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	center.add_child(panel)
	panel.add_child(_build_content())
	UiKit.fade_in(dim, FADE_TIME)


## Escape resumes. Android Back reaches the run scene as a notification, even while paused.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_pressed.emit()


func _build_content() -> VBoxContainer:
	var column := UiKit.vbox(16)
	var title := UiKit.label("PAUSED", 72, UiKit.CREAM, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	column.add_child(_build_button("Resume", "RESUME", UiButton.Kind.PRIMARY, resume_pressed))
	column.add_child(_build_button("QuitRun", "QUIT RUN", UiButton.Kind.GHOST, quit_pressed))
	var caption := UiKit.label(_coins_caption(), 24, UiKit.CREAM_DIM)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	return column


func _coins_caption() -> String:
	if _coins <= 0:
		return "No coins collected yet"
	return "Quitting keeps your %s coins" % UiKit.format_int(_coins)


func _build_button(node_name: String, caption: String, kind: UiButton.Kind, on_press: Signal) -> UiButton:
	var button := UiButton.create(caption, kind, BUTTON_HEIGHT, 38)
	button.name = node_name
	button.pressed.connect(func() -> void: on_press.emit())
	return button
