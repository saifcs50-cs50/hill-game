class_name CoinBadge
extends HBoxContainer
## The coin balance in the top right of every menu screen. Updates itself.

const PULSE_SCALE := 1.12

var _label: Label


func _init() -> void:
	add_theme_constant_override("separation", 12)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	add_child(UiKit.coin_icon(36.0))
	_label = UiKit.label("0", 46)
	add_child(_label)


func _ready() -> void:
	_label.text = UiKit.format_int(GameState.coins)
	GameState.coins_changed.connect(_on_coins_changed)


func _on_coins_changed(coins: int) -> void:
	var text_changed := _label.text != UiKit.format_int(coins)
	_label.text = UiKit.format_int(coins)
	if text_changed:
		_pulse()


func _pulse() -> void:
	scale = Vector2.ONE * PULSE_SCALE
	UiKit.tween(self).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale", Vector2.ONE, 0.3)
