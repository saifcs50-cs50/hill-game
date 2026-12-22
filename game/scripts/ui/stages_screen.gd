class_name StagesScreen
extends MenuScreen
## Stage select: a picture of each stage on its own paper, the best distance with the selected vehicle,
## and a price tag, a Select link or a tick.

const CARD_GAP := 34
const THUMB_MIN_HEIGHT := 170.0
const BLURB_HEIGHT := 90.0

var _cards := {}


func _ready() -> void:
	var vehicle_name: String = Catalog.VEHICLES[GameState.selected_vehicle]["name"]
	var page := build_page("Stages", "Best distances are with your %s" % vehicle_name)
	var row := UiKit.hbox(CARD_GAP)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(row)
	for i in Catalog.STAGE_ORDER.size():
		row.add_child(_build_card(Catalog.STAGE_ORDER[i], i % 2 == 0))
	GameState.progress_changed.connect(_refresh)
	GameState.coins_changed.connect(_on_coins_changed)
	_refresh()


func _build_card(stage_id: String, leans_left: bool) -> VBoxContainer:
	var data: Dictionary = Catalog.STAGES[stage_id]
	var column := UiKit.vbox(4)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	var thumb := StageThumb.new()
	thumb.stage_id = stage_id
	thumb.tilt = -StageThumb.TILT if leans_left else StageThumb.TILT
	thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	thumb.custom_minimum_size = Vector2(0.0, THUMB_MIN_HEIGHT)
	column.add_child(thumb)
	column.add_child(UiKit.label(data["name"], 42, Paper.current.text(), UiKit.MARKER))
	var blurb := UiKit.label(data["blurb"], 24)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size = Vector2(0.0, BLURB_HEIGHT)
	column.add_child(blurb)
	var best := UiKit.label("", 28)
	column.add_child(best)
	var action := UiButton.create("")
	action.name = "Action_" + stage_id
	action.pressed.connect(_on_action.bind(stage_id))
	column.add_child(action)
	_cards[stage_id] = {"thumb": thumb, "best": best, "action": action}
	return column


func _refresh() -> void:
	for stage_id: String in Catalog.STAGE_ORDER:
		var parts: Dictionary = _cards[stage_id]
		var owned := GameState.owns_stage(stage_id)
		var selected := owned and stage_id == GameState.selected_stage
		var thumb: StageThumb = parts["thumb"]
		thumb.is_locked = not owned
		thumb.is_selected = selected
		_update_best(parts["best"], stage_id, owned)
		_update_action(parts["action"], stage_id, owned, selected)


func _update_best(label: Label, stage_id: String, owned: bool) -> void:
	var best := GameState.best_for(stage_id, GameState.selected_vehicle)
	var price: int = Catalog.STAGES[stage_id]["price"]
	label.label_settings.font_color = Paper.current.text()
	if not owned:
		label.text = "Locked" if GameState.can_afford(price) else "%s coins short" % UiKit.format_int(price - GameState.coins)
		label.label_settings.font_color = Paper.current.red
	elif best > 0.0:
		label.text = "Best: %s m" % UiKit.format_int(int(best))
	else:
		label.text = "No run yet"


func _update_action(button: UiButton, stage_id: String, owned: bool, selected: bool) -> void:
	var price: int = Catalog.STAGES[stage_id]["price"]
	if not owned:
		button.apply_kind(UiButton.Kind.TAG)
		button.set_rows("BUY", price)
		button.set_enabled(GameState.can_afford(price))
	elif selected:
		button.apply_kind(UiButton.Kind.TICKED)
		button.set_rows("Selected", -1, 32)
		button.set_enabled(false)
	else:
		button.apply_kind(UiButton.Kind.PATCH)
		button.set_rows("SELECT", -1, 32)
		button.set_enabled(true)


func _on_coins_changed(_coins: int) -> void:
	_refresh()


func _on_action(stage_id: String) -> void:
	if not GameState.owns_stage(stage_id):
		if GameState.buy_stage(stage_id):
			Sfx.play_ui_purchase()
			GameState.select_stage(stage_id)
	else:
		GameState.select_stage(stage_id)
