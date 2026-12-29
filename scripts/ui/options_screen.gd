extends Control

signal close_requested

const MenuSettings = preload("menu_settings.gd")
const OptionsFocus = preload("options_focus.gd")
const MenuText = preload("menu_text.gd")
const HEADING_SIZE := 59
enum Page { CATEGORIES, SCREEN, KEYS }

@onready var _band: Control = $Band
@onready var _categories: Control = $Band/Categories
@onready var _screen_choice: Button = $Band/Categories/List/ScreenOptions
@onready var _key_choice: Button = $Band/Categories/List/KeyOptions
@onready var _screen: Control = $Band/Screen
@onready var _keys: Control = $Band/Keys
@onready var _heading: MenuText = $Band/SelectedHeading
@onready var _mode: OptionButton = $Band/Screen/Form/Grid/Mode
@onready var _resolution: OptionButton = $Band/Screen/Form/Grid/Resolution
@onready var _vsync: OptionButton = $Band/Screen/Form/Grid/VSync
@onready var _fps: OptionButton = $Band/Screen/Form/Grid/MaxFps
@onready var _movement: OptionButton = $Band/Keys/Form/Grid/Movement
@onready var _screen_status: Label = $Band/Screen/Form/Status
@onready var _key_status: Label = $Band/Keys/Form/Status
@onready var _key_buttons: Dictionary[StringName, Button] = {
	&"shoot": $Band/Keys/Form/Grid/Shoot,
	&"bomb": $Band/Keys/Form/Grid/Bomb,
	&"slow_movement": $Band/Keys/Form/Grid/Slow,
	&"pause": $Band/Keys/Form/Grid/Pause,
}

var _settings := MenuSettings.new()
var _focus_paint := OptionsFocus.new()
var _page := Page.CATEGORIES
var _busy := true
var _pending_keys: Dictionary
var _capture_action := &""


func _ready() -> void:
	if _settings.load_saved():
		_settings.apply_display(get_window())
	_settings.apply_keyboard()

	_add_choices(_mode, ["Windowed", "Borderless", "Fullscreen"])
	_add_choices(_vsync, ["Off", "On"])
	_add_choices(_movement, ["WASD", "Arrow Keys"])
	_mode.item_selected.connect(_update_resolution_availability)
	_screen_choice.pressed.connect(_open_page.bind(Page.SCREEN))
	_key_choice.pressed.connect(_open_page.bind(Page.KEYS))
	$Band/Categories/List/Return.pressed.connect(_close)
	$Band/Screen/Form/Apply.pressed.connect(_apply_screen)
	$Band/Keys/Form/Apply.pressed.connect(_apply_keys)
	_band.resized.connect(_align_heading.call_deferred)
	for action in _key_buttons:
		_key_buttons[action].pressed.connect(_begin_capture.bind(action))
	for node in _band.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		var label := button.get_parent().get_node_or_null(String(button.name) + "Label") as Label
		_focus_paint.register(button, label)
		button.mouse_entered.connect(_focus_on_hover.bind(button))
	_heading.configure(_screen_choice.get_theme_font("font"), HEADING_SIZE,
			OptionsFocus.IDLE_STYLE, OptionsFocus.HIGHLIGHT_STYLE, 0.69)


func _focus_on_hover(button: BaseButton) -> void:
	if not _busy and _capture_action.is_empty() and not button.disabled:
		button.grab_focus()


func finish_open() -> void:
	_busy = false
	_screen_choice.grab_focus()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _busy:
		if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
			get_viewport().set_input_as_handled()
		return
	if _capture_action.is_empty() or not (event is InputEventKey and event.pressed):
		return
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if event.keycode == KEY_BACKSPACE:
		_end_capture()
		return
	var key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	var candidate := _pending_keys.duplicate()
	candidate[_capture_action] = key
	if not _settings.bindings_are_unique(_movement.selected, candidate):
		_key_status.text = "That key is already assigned. Try another, or press Backspace."
		return
	_pending_keys = candidate
	_end_capture()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and not _busy and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if _page == Page.CATEGORIES:
			_close()
		else:
			_return_to_categories()


func _open_page(page: Page) -> void:
	if _busy or _page != Page.CATEGORIES:
		return
	_busy = true
	_release_focus()
	_page = page
	var pane := _screen if page == Page.SCREEN else _keys
	var choice := _screen_choice if page == Page.SCREEN else _key_choice
	var first_field := _mode if page == Page.SCREEN else _movement
	if page == Page.SCREEN:
		_populate_display()
	else:
		_movement.select(_settings.movement)
		_pending_keys = _settings.bindings.duplicate()
		_update_key_labels()
		_key_status.text = ""

	_focus_paint.refresh_page(pane)
	_heading.set_text(choice.text)
	_heading.scale = _heading_choice_scale(choice)
	_heading.position = _choice_position(choice, _heading.scale.y)
	_heading.show()
	_heading.set_highlighted(true, false)
	choice.modulate.a = 0.0
	pane.position.x = _band.size.x
	pane.show()

	var transition := _transition()
	transition.tween_property(_categories, "position:x", -_band.size.x, 0.53)
	transition.parallel().tween_property(_heading, "position", $Band/HeadingTarget.position, 0.53)
	transition.parallel().tween_property(_heading, "scale", Vector2.ONE, 0.53)
	transition.parallel().tween_property(pane, "position:x", 0.0, 0.53)
	await transition.finished
	_heading.position = $Band/HeadingTarget.position
	_categories.hide()
	_busy = false
	first_field.grab_focus()


func _return_to_categories() -> void:
	if _busy or _page == Page.CATEGORIES:
		return
	_busy = true
	_release_focus()
	_end_capture()
	var pane := _screen if _page == Page.SCREEN else _keys
	var choice := _screen_choice if _page == Page.SCREEN else _key_choice
	var choice_scale := _heading_choice_scale(choice)
	var destination := _choice_position(choice, choice_scale.y) - _categories.position
	_categories.show()

	var transition := _transition()
	transition.tween_property(pane, "position:x", _band.size.x, 0.51)
	transition.parallel().tween_property(_heading, "position", destination, 0.51)
	transition.parallel().tween_property(_heading, "scale", choice_scale, 0.51)
	transition.parallel().tween_property(_categories, "position:x", 0.0, 0.51)
	await transition.finished
	pane.hide()
	_heading.hide()
	_heading.set_highlighted(false, false)
	choice.modulate.a = 1.0
	_page = Page.CATEGORIES
	_busy = false
	choice.grab_focus()


func _close() -> void:
	if _busy or _page != Page.CATEGORIES:
		return
	_busy = true
	_release_focus()
	close_requested.emit()


func _heading_choice_scale(choice: Button) -> Vector2:
	return Vector2.ONE * (float(choice.get_theme_font_size("font_size")) / HEADING_SIZE)


func _align_heading() -> void:
	if not _busy and _heading.visible:
		_heading.position = $Band/HeadingTarget.position


func _choice_position(choice: Button, heading_scale: float) -> Vector2:
	var margin := choice.get_theme_stylebox("normal").get_margin(SIDE_LEFT)
	var heading_height := _heading.size.y * heading_scale
	return choice.global_position - _band.global_position + Vector2(margin, (choice.size.y - heading_height) * 0.5)


func _transition() -> Tween:
	return create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _release_focus() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null:
		focus.release_focus()


func _add_choices(field: OptionButton, labels: Array[String]) -> void:
	for label in labels:
		field.add_item(label)


func _populate_display() -> void:
	_select_window_mode()
	_vsync.select(int(_settings.vsync))
	_screen_status.text = ""
	_resolution.clear()
	var max_size := _settings.max_window_size(get_window())
	for resolution in MenuSettings.RESOLUTIONS:
		if resolution.x > max_size.x or resolution.y > max_size.y:
			continue
		_resolution.add_item("%d × %d" % [resolution.x, resolution.y])
		_resolution.set_item_metadata(_resolution.item_count - 1, resolution)
	var window_size := _settings.resolution.min(max_size)
	_select_value(_resolution, window_size, "%d × %d" % [window_size.x, window_size.y])
	_fps.clear()
	for limit in MenuSettings.FPS_LIMITS:
		_fps.add_item("Unlimited" if limit == 0 else str(limit))
		_fps.set_item_metadata(_fps.item_count - 1, limit)
	_select_value(_fps, _settings.max_fps, str(_settings.max_fps))
	_update_resolution_availability(_mode.selected)


func sync_window_mode() -> void:
	if _page == Page.SCREEN:
		_select_window_mode()
		_update_resolution_availability(_mode.selected)
		_focus_paint.sync_text(_mode)


func _select_window_mode() -> void:
	_mode.select(maxi(0, MenuSettings.WINDOW_MODES.find(get_window().mode)))


func _select_value(field: OptionButton, value: Variant, label: String) -> void:
	for index in field.item_count:
		if field.get_item_metadata(index) == value:
			field.select(index)
			return
	field.add_item(label)
	field.set_item_metadata(field.item_count - 1, value)
	field.select(field.item_count - 1)


func _update_resolution_availability(mode: int) -> void:
	_resolution.disabled = mode != 0
	_screen_status.text = "Fullscreen uses the desktop resolution." if mode != 0 else ""


func _apply_screen() -> void:
	if _busy or _page != Page.SCREEN:
		return
	_settings.mode = _mode.selected
	_settings.resolution = _resolution.get_selected_metadata()
	_settings.vsync = _vsync.selected == 1
	_settings.max_fps = _fps.get_selected_metadata()
	var error := _settings.save()
	if error != OK:
		_screen_status.text = "Could not save settings. " + error_string(error)
		return
	_settings.apply_display(get_window())
	_return_to_categories()


func _begin_capture(action: StringName) -> void:
	if _busy or _page != Page.KEYS:
		return
	_end_capture()
	_capture_action = action
	_key_buttons[action].text = "Press a key…"
	_focus_paint.sync_text(_key_buttons[action])
	_key_status.text = "Press a key · Backspace cancels"


func _end_capture() -> void:
	if _capture_action.is_empty():
		return
	_capture_action = &""
	_update_key_labels()
	_key_status.text = ""


func _update_key_labels() -> void:
	for action in _key_buttons:
		var key: Key = _pending_keys[action]
		_key_buttons[action].text = OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))
		_focus_paint.sync_text(_key_buttons[action])


func _apply_keys() -> void:
	if _busy or _page != Page.KEYS:
		return
	_end_capture()
	if not _settings.bindings_are_unique(_movement.selected, _pending_keys):
		_key_status.text = "One of these keys is already used by the selected movement layout."
		return
	_settings.movement = _movement.selected
	_settings.bindings = _pending_keys.duplicate()
	var error := _settings.save()
	if error != OK:
		_key_status.text = "Could not save settings. " + error_string(error)
		return
	_settings.apply_keyboard()
	_return_to_categories()
