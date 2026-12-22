class_name SettingsScreen
extends MenuScreen
## Settings: a checklist of switches, and a two-step erase of all progress.

const LIST_WIDTH := 760.0
const ERASED_MESSAGE := "Progress erased. You are back to the start."

var _reset_box: VBoxContainer
var _status: Label


func _ready() -> void:
	var page := build_page("Settings")
	var column := UiKit.vbox(6)
	column.custom_minimum_size = Vector2(LIST_WIDTH, 0.0)
	column.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(column)
	column.add_child(_build_toggle("Music", GameState.music_on, GameState.set_music))
	column.add_child(_build_toggle("Sound effects", GameState.sfx_on, GameState.set_sfx))
	column.add_child(_build_toggle("Wobbly pen lines", GameState.wobble_on, GameState.set_wobble))
	column.add_child(PenRule.new())
	_reset_box = UiKit.vbox(10)
	column.add_child(_reset_box)
	_status = UiKit.label("", 30, Paper.current.red)
	_status.visible = false
	column.add_child(_status)
	_show_reset(false)


func _build_toggle(title: String, is_on: bool, setter: Callable) -> UiToggle:
	var toggle := UiToggle.make_toggle(title, is_on)
	toggle.name = "Toggle_" + title.replace(" ", "")
	toggle.toggled.connect(setter)
	return toggle


## Swaps the reset area between its idle link and the confirm step.
func _show_reset(confirming: bool) -> void:
	for child in _reset_box.get_children():
		_reset_box.remove_child(child)
		child.queue_free()
	if confirming:
		_build_confirm()
	else:
		_build_idle()


func _build_idle() -> void:
	var reset := UiButton.create("Erase my progress", UiButton.Kind.LINK, 44)
	reset.name = "Reset"
	reset.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	reset.pressed.connect(_on_reset_pressed)
	_reset_box.add_child(reset)
	_reset_box.add_child(UiKit.label("Coins, vehicles, stages, upgrades and best distances.", 28))


func _build_confirm() -> void:
	_reset_box.add_child(UiKit.label("Erase everything? This cannot be undone.", 40, Paper.current.red))
	var row := UiKit.hbox(40)
	var cancel := UiButton.create("No, keep it", UiButton.Kind.LINK, 44)
	cancel.name = "CancelReset"
	cancel.pressed.connect(_show_reset.bind(false))
	row.add_child(cancel)
	var confirm := UiButton.create("YES, ERASE", UiButton.Kind.ERASE, 34)
	confirm.name = "ConfirmReset"
	confirm.pressed.connect(_on_confirm_pressed)
	row.add_child(confirm)
	_reset_box.add_child(row)


func _on_reset_pressed() -> void:
	_status.visible = false
	_show_reset(true)


func _on_confirm_pressed() -> void:
	GameState.reset_progress()
	_show_reset(false)
	_status.text = ERASED_MESSAGE
	_status.visible = true
