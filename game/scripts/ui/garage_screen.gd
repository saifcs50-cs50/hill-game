class_name GarageScreen
extends MenuScreen
## Garage: browse the vehicles left and right, see their stats, buy or select one on the left page,
## and spend coins on the four upgrades, listed as a table, on the right one.

const STAT_ORDER: Array[String] = ["speed", "grip", "stability"]
const STAT_NAMES := {"speed": "Speed", "grip": "Grip", "stability": "Stability"}
const STAT_MAX := 5
const ARROW_SIZE := Vector2(88.0, 150.0)
const COLUMN_GAP := 56
const UPGRADE_BUTTON_WIDTH := 210.0
const EFFECT_TEXT := {
	"engine": "Power +%d%%",
	"tyres": "Grip +%d%%",
	"fuel": "Fuel tank +%d%%",
	"suspension": "Ride quality %d%%",
}

var _index := 0
var _showcase: VehicleShowcase
var _name_label: Label
var _status: Label
var _page_number: Label
var _blurb: Label
var _stat_bars := {}
var _hint: Label
var _action: UiButton
var _rows := {}


func _ready() -> void:
	_index = maxi(Catalog.VEHICLE_ORDER.find(GameState.selected_vehicle), 0)
	var page := build_page("Garage")
	var body := UiKit.hbox(COLUMN_GAP)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(body)
	var left := _build_vehicle_page()
	left.size_flags_stretch_ratio = 1.15
	body.add_child(left)
	body.add_child(_build_upgrade_table())
	GameState.progress_changed.connect(_refresh)
	GameState.coins_changed.connect(_on_coins_changed)
	_refresh()
	_showcase.show_vehicle(_current_id(), GameState.owns_vehicle(_current_id()))


## Jumps to a vehicle by id (used by the menu's test hooks and handy for deep links).
func show_vehicle_id(vehicle_id: String) -> void:
	var index := Catalog.VEHICLE_ORDER.find(vehicle_id)
	if index >= 0:
		_index = index
		_show_current(0)


func _current_id() -> String:
	return Catalog.VEHICLE_ORDER[_index]


# Building

func _build_vehicle_page() -> VBoxContainer:
	var column := UiKit.vbox(6)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_build_carousel())
	column.add_child(_build_name_row())
	_blurb = UiKit.label("", 26)
	_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_blurb)
	column.add_child(_build_stats())
	column.add_child(_build_action_row())
	return column


func _build_carousel() -> HBoxContainer:
	var row := UiKit.hbox(8)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_build_arrow("PrevVehicle", "left", -1))
	_showcase = VehicleShowcase.new()
	_showcase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_showcase.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_showcase.custom_minimum_size = Vector2(200.0, 150.0)
	row.add_child(_showcase)
	row.add_child(_build_arrow("NextVehicle", "right", 1))
	return row


func _build_arrow(node_name: String, glyph_name: String, step: int) -> UiButton:
	var button := UiButton.create("")
	button.name = node_name
	button.glyph = glyph_name
	button.custom_minimum_size = ARROW_SIZE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_browse.bind(step))
	return button


func _build_name_row() -> HBoxContainer:
	var row := UiKit.hbox(18)
	_name_label = UiKit.label("", 44, Paper.current.text(), UiKit.MARKER)
	row.add_child(_name_label)
	_status = UiKit.label("", 30, Paper.current.red)
	_status.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_status)
	row.add_child(UiKit.spacer())
	_page_number = UiKit.label("", 28)
	_page_number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_page_number)
	return row


func _build_stats() -> HBoxContainer:
	var row := UiKit.hbox(28)
	for stat in STAT_ORDER:
		var cell := UiKit.vbox(4)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(UiKit.label(STAT_NAMES[stat], 26))
		var bar := PipBar.new()
		cell.add_child(bar)
		row.add_child(cell)
		_stat_bars[stat] = bar
	return row


func _build_action_row() -> HBoxContainer:
	var row := UiKit.hbox(14)
	_hint = UiKit.label("", 28)
	_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(_hint)
	_action = UiButton.create("")
	_action.name = "Action"
	_action.custom_minimum_size.x = 270.0
	_action.pressed.connect(_on_action)
	row.add_child(_action)
	return row


func _build_upgrade_table() -> VBoxContainer:
	var column := UiKit.vbox(0)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for key: String in Catalog.UPGRADE_KEYS:
		column.add_child(PenRule.new())
		column.add_child(_build_upgrade_row(key))
	column.add_child(PenRule.new())
	return column


func _build_upgrade_row(key: String) -> HBoxContainer:
	var row := UiKit.hbox(24)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var info := UiKit.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := UiKit.hbox(8)
	top.add_child(UiKit.label(Catalog.UPGRADE_NAMES[key], 36))
	top.add_child(UiKit.spacer())
	var level_label := UiKit.label("", 26)
	level_label.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(level_label)
	info.add_child(top)
	var bars := PipBar.new()
	info.add_child(bars)
	var effect := UiKit.label("", 24)
	info.add_child(effect)
	row.add_child(info)
	var button := UiButton.create("")
	button.name = "Upgrade_" + key
	button.custom_minimum_size.x = UPGRADE_BUTTON_WIDTH
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(_on_upgrade.bind(key))
	row.add_child(button)
	_rows[key] = {"bars": bars, "level": level_label, "effect": effect, "button": button}
	return row


# Updating

func _refresh() -> void:
	var id := _current_id()
	var data: Dictionary = Catalog.VEHICLES[id]
	var owned := GameState.owns_vehicle(id)
	_name_label.text = data["name"]
	_blurb.text = data["blurb"]
	var stats: Dictionary = data["stats"]
	for stat: String in STAT_ORDER:
		(_stat_bars[stat] as PipBar).configure(STAT_MAX, stats[stat], Ink.CYAN)
	_showcase.set_owned(owned)
	_status.text = "" if owned else "locked"
	_page_number.text = "%d of %d" % [_index + 1, Catalog.VEHICLE_ORDER.size()]
	_update_action(id, owned)
	_update_upgrades(id, owned)


func _update_action(id: String, owned: bool) -> void:
	var price: int = Catalog.VEHICLES[id]["price"]
	if not owned:
		_action.apply_kind(UiButton.Kind.TAG)
		_action.set_rows("BUY", price)
		_action.set_enabled(GameState.can_afford(price))
		_hint.text = "" if GameState.can_afford(price) else "%s coins short" % UiKit.format_int(price - GameState.coins)
	elif id == GameState.selected_vehicle:
		_action.apply_kind(UiButton.Kind.TICKED)
		_action.set_rows("Selected", -1, 32)
		_action.set_enabled(false)
		_hint.text = "This is your ride"
	else:
		_action.apply_kind(UiButton.Kind.PATCH)
		_action.set_rows("SELECT", -1, 34)
		_action.set_enabled(true)
		_hint.text = "Yours, not selected"


func _update_upgrades(id: String, owned: bool) -> void:
	for key: String in Catalog.UPGRADE_KEYS:
		var level := GameState.upgrade_level(id, key)
		var cost := GameState.next_upgrade_cost(id, key)
		var row: Dictionary = _rows[key]
		(row["bars"] as PipBar).configure(Catalog.MAX_UPGRADE_LEVEL, level, Ink.GREEN)
		(row["level"] as Label).text = "level %d of %d" % [level, Catalog.MAX_UPGRADE_LEVEL]
		(row["effect"] as Label).text = _effect_text(key, level) if owned else "Buy this vehicle to upgrade it"
		var button := row["button"] as UiButton
		if cost < 0:
			button.apply_kind(UiButton.Kind.TICKED)
			button.set_rows("Maxed out", -1, 30)
			button.set_enabled(false)
		else:
			button.apply_kind(UiButton.Kind.TAG)
			button.set_rows("UPGRADE", cost, 24, 30)
			button.set_enabled(owned and GameState.can_afford(cost))


func _effect_text(key: String, level: int) -> String:
	var effect := Catalog.upgrade_effect(key, level)
	var percent := effect * 100.0 if key == "suspension" else (effect - 1.0) * 100.0
	if level == 0:
		return "Stock"
	return EFFECT_TEXT[key] % roundi(percent)


func _on_coins_changed(_coins: int) -> void:
	# progress_changed is not emitted for bare add_coins calls, so refresh the affordability here.
	_refresh()


# Actions

func _browse(step: int) -> void:
	_index = posmod(_index + step, Catalog.VEHICLE_ORDER.size())
	_show_current(step)


func _show_current(slide: int) -> void:
	_showcase.show_vehicle(_current_id(), GameState.owns_vehicle(_current_id()), slide)
	_refresh()


func _on_action() -> void:
	var id := _current_id()
	if not GameState.owns_vehicle(id):
		if GameState.buy_vehicle(id):
			Sfx.play_ui_purchase()
			GameState.select_vehicle(id)
	else:
		GameState.select_vehicle(id)


func _on_upgrade(key: String) -> void:
	if GameState.upgrade(_current_id(), key):
		Sfx.play_ui_purchase()
		((_rows[key] as Dictionary)["bars"] as PipBar).flash()
