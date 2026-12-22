class_name ResultsPanel
extends CanvasLayer
## End of a run, as a marked test paper: how it ended and the distance in red pen, the coins in ink.
## Try again reloads the run, Garage returns to the menu with the garage open.
##
## Usage from main.gd:
##   var is_best := GameState.record_run(stage, vehicle, distance_m, coins)
##   GameState.add_coins(coins)
##   var panel := ResultsPanel.new()
##   add_child(panel)
##   panel.show_results("CRASHED!", distance_m, coins, is_best)

signal retry_pressed
signal garage_pressed

const LAYER := 20
const MENU_SCENE := "res://ui/menu.tscn"
const GARAGE_SCREEN := "garage"
const SHEET_SIZE := Vector2(880.0, 520.0)
const TILT := -1.2
const HOLES_MARGIN := 72.0
const PADDING := 34.0
const DROP_TIME := 0.3
const DROP_FROM := 1.15
const COUNT_UP_TIME := 0.8
const MARK_SIZE := Vector2(320.0, 190.0)
## What the marker writes under each ending.
const REMARKS := {
	"CRASHED!": "Mind your head next time.",
	"OUT OF FUEL": "Good, but you ran dry.",
	"RUN ENDED": "Unfinished.",
}

var _center := CenterContainer.new()
var _sheet: PaperSheet
var _title: Label
var _remark: Label
var _badge: Label
var _distance: Label
var _best: Label
var _coins: Label
var _balance: Label
var _leaving := false


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_center.mouse_filter = Control.MOUSE_FILTER_STOP
	_center.visible = false
	add_child(_center)
	_sheet = PaperSheet.new(SHEET_SIZE, TILT)
	_center.add_child(_sheet)
	var content := _build_content()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = HOLES_MARGIN
	content.offset_top = PADDING * 0.5
	content.offset_right = -PADDING
	content.offset_bottom = -PADDING * 0.5
	_sheet.add_child(content)


## Shows the panel. `title` is "CRASHED!", "OUT OF FUEL" or "RUN ENDED"; coins_earned is this run's coins.
## Call it after GameState.add_coins() so the balance line is up to date.
func show_results(title: String, distance_m: float, coins_earned: int, is_new_best: bool) -> void:
	_title.text = title
	_remark.text = REMARKS.get(title, "")
	_coins.text = "+" + UiKit.format_int(coins_earned)
	_balance.text = UiKit.format_int(GameState.coins)
	_best.text = "%s m" % UiKit.format_int(int(GameState.best_for(GameState.selected_stage, GameState.selected_vehicle)))
	_badge.visible = is_new_best
	_set_distance(0.0)
	_center.visible = true
	_animate_in(distance_m)


func _build_content() -> VBoxContainer:
	var column := UiKit.vbox(6)
	column.add_child(_build_heading())
	column.add_child(PenRule.new())
	_title = UiKit.label("", 78, Paper.current.red, UiKit.MARKER)
	column.add_child(_title)
	var middle := UiKit.hbox(30)
	middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
	middle.add_child(_build_notes())
	middle.add_child(_build_mark())
	column.add_child(middle)
	column.add_child(_build_buttons())
	return column


## Name and subject, as on the top of a test paper: the vehicle and the stage of this run.
func _build_heading() -> HBoxContainer:
	var row := UiKit.hbox(48)
	row.add_child(UiKit.label("Name: %s" % Catalog.VEHICLES[GameState.selected_vehicle]["name"], 30))
	row.add_child(UiKit.label("Subject: %s" % Catalog.STAGES[GameState.selected_stage]["name"], 30))
	return row


func _build_notes() -> VBoxContainer:
	var column := UiKit.vbox(2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_remark = UiKit.label("", 32, Paper.current.red)
	column.add_child(_remark)
	_coins = _add_line(column, "Coins this run")
	_balance = _add_line(column, "Coins in the bank")
	_best = _add_line(column, "Best distance")
	return column


func _add_line(column: VBoxContainer, caption: String) -> Label:
	var row := UiKit.hbox(12)
	row.add_child(UiKit.label(caption, 34))
	row.add_child(UiKit.spacer())
	var value := UiKit.label("", 34)
	row.add_child(value)
	column.add_child(row)
	return value


## The distance, circled in red like a mark.
func _build_mark() -> Control:
	var mark := Control.new()
	mark.custom_minimum_size = MARK_SIZE
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.draw.connect(func() -> void:
		Pen.ring(mark, Vector2(mark.size.x * 0.5, 66.0), Vector2(138.0, 60.0), Paper.current.red, 6.0))
	_distance = _centered_label(mark, 4.0, 124.0, 60)
	_badge = _centered_label(mark, 136.0, 50.0, 40)
	_badge.text = "new best!"
	return mark


func _centered_label(parent: Control, top: float, height: float, font_size: int) -> Label:
	var label := UiKit.label("", font_size, Paper.current.red, UiKit.MARKER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = top + height
	parent.add_child(label)
	return label


func _build_buttons() -> HBoxContainer:
	var row := UiKit.hbox(40)
	var retry := UiButton.create("TRY AGAIN", UiButton.Kind.PATCH, 42, 100.0)
	retry.name = "Retry"
	retry.custom_minimum_size.x = 330.0
	retry.pressed.connect(_on_retry)
	row.add_child(retry)
	var garage := UiButton.create("Garage", UiButton.Kind.LINK, 44, 100.0)
	garage.name = "Garage"
	garage.pressed.connect(go_to_garage)
	row.add_child(garage)
	return row


func _animate_in(distance_m: float) -> void:
	var drop := UiKit.tween(self).set_parallel(true)
	drop.tween_property(_sheet, "scale", Vector2.ONE, DROP_TIME).from(Vector2.ONE * DROP_FROM).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	drop.tween_method(_set_distance, 0.0, distance_m, COUNT_UP_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _set_distance(value: float) -> void:
	_distance.text = "%s m" % UiKit.format_int(int(value))


func _on_retry() -> void:
	if _leaving:
		return
	_leaving = true
	Engine.time_scale = 1.0
	retry_pressed.emit()
	get_tree().reload_current_scene()


## Leaves for the menu with the garage open. Also what Android Back does here.
func go_to_garage() -> void:
	if _leaving:
		return
	_leaving = true
	Engine.time_scale = 1.0
	GameState.pending_screen = GARAGE_SCREEN
	garage_pressed.emit()
	get_tree().change_scene_to_file(MENU_SCENE)
