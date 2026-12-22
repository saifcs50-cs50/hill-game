class_name PausePanel
extends CanvasLayer
## Shown while a run is paused: Resume carries on, Quit run ends the run and keeps its coins.
## The run scene owns the pause itself; this panel only reports what was pressed.

signal resume_pressed
signal quit_pressed

const LAYER := 20
const SHEET_SIZE := Vector2(560.0, 440.0)
const TILT := -1.5
const PADDING := 34

var _coins := 0


func _init(coins: int = 0) -> void:
	name = "PausePanel"
	_coins = coins


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(center)
	var sheet := PaperSheet.new(SHEET_SIZE, TILT)
	center.add_child(sheet)
	var column := _build_content()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, PADDING)
	sheet.add_child(column)


## Escape resumes. Android Back reaches the run scene as a notification, even while paused.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_pressed.emit()


func _build_content() -> VBoxContainer:
	var column := UiKit.vbox(8)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := UiKit.label("Paused", 72, Paper.current.text(), UiKit.MARKER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var resume := _build_button("Resume", "RESUME", UiButton.Kind.CIRCLED, 50, resume_pressed)
	resume.custom_minimum_size = Vector2(330.0, 124.0)
	column.add_child(resume)
	column.add_child(_build_button("QuitRun", "Quit run", UiButton.Kind.LINK, 42, quit_pressed))
	var caption := UiKit.label(_coins_caption(), 28)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(caption)
	return column


func _coins_caption() -> String:
	if _coins <= 0:
		return "No coins collected yet"
	return "Quitting keeps your %s coins" % UiKit.format_int(_coins)


func _build_button(node_name: String, caption: String, kind: UiButton.Kind, font_size: int, on_press: Signal) -> UiButton:
	var button := UiButton.create(caption, kind, font_size)
	button.name = node_name
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: on_press.emit())
	return button
