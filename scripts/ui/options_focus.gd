extends RefCounted

const MenuText = preload("menu_text.gd")
const TEXT_SCENE = preload("res://scenes/ui/components/menu_text.tscn")
const IDLE_STYLE = preload("res://resources/decorated_text_styles/options_idle.tres")
const HIGHLIGHT_STYLE = preload("res://resources/decorated_text_styles/options_highlight.tres")

var _values: Dictionary[BaseButton, MenuText] = {}
var _captions: Dictionary[BaseButton, MenuText] = {}


func register(button: BaseButton, label: Label) -> void:
	MenuText.hide_native_text(button)
	var value := _add_text(button, true)
	_values[button] = value
	if label != null:
		var caption := _add_text(label, false)
		caption.set_text(label.text)
		_captions[button] = caption
		label.self_modulate.a = 0.0
	sync_text(button)
	button.focus_entered.connect(_set_highlighted.bind(button, true))
	button.focus_exited.connect(_set_highlighted.bind(button, false))
	if button is OptionButton:
		button.item_selected.connect(func(_index: int) -> void: sync_text(button))


func sync_text(button: BaseButton) -> void:
	var text: String
	if button is OptionButton:
		if button.selected >= 0:
			text = button.get_item_text(button.selected)
	else:
		text = button.text
	_values[button].set_text(text)


func refresh_page(page: Control) -> void:
	for button in _values:
		if page.is_ancestor_of(button):
			sync_text(button)


func _add_text(source: Control, use_margins: bool) -> MenuText:
	var layer := TEXT_SCENE.instantiate() as MenuText
	source.add_child(layer)
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if use_margins:
		var normal := source.get_theme_stylebox("normal")
		layer.offset_left = normal.get_margin(SIDE_LEFT)
		layer.offset_top = normal.get_margin(SIDE_TOP)
		layer.offset_right = -normal.get_margin(SIDE_RIGHT)
		layer.offset_bottom = -normal.get_margin(SIDE_BOTTOM)
	layer.configure(source.get_theme_font("font"), source.get_theme_font_size("font_size"),
			IDLE_STYLE, HIGHLIGHT_STYLE, 0.69)
	return layer


func _set_highlighted(button: BaseButton, enabled: bool) -> void:
	_values[button].set_highlighted(enabled)
	if _captions.has(button):
		_captions[button].set_highlighted(enabled)
