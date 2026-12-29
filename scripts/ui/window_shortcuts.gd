extends Node

signal window_mode_changed

const SCREENSHOT_FOLDER := "user://screenshots"

var _windowed_mode := Window.MODE_WINDOWED
var _windowed_rect := Rect2i()
var _capture_pending := false


func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var fullscreen: bool = event.keycode == KEY_F11 or (
			event.keycode in [KEY_ENTER, KEY_KP_ENTER] and event.alt_pressed and event.shift_pressed)
	if not fullscreen and event.keycode != KEY_F2:
		return
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if fullscreen:
		_toggle_fullscreen()
	else:
		_capture_screenshot()


func _toggle_fullscreen() -> void:
	var window := get_window()
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		window.mode = _windowed_mode
		window.borderless = false
		if _windowed_mode == Window.MODE_WINDOWED and _windowed_rect.has_area():
			window.size = _windowed_rect.size
			window.position = _windowed_rect.position
	else:
		_windowed_mode = window.mode
		_windowed_rect = Rect2i(window.position, window.size)
		window.mode = Window.MODE_FULLSCREEN
	window_mode_changed.emit()


func _capture_screenshot() -> void:
	if _capture_pending or DisplayServer.get_name() == "headless":
		return
	_capture_pending = true
	await RenderingServer.frame_post_draw
	_capture_pending = false
	var image := get_window().get_texture().get_image()
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SCREENSHOT_FOLDER))
	if error != OK or image == null or image.is_empty():
		push_warning("Could not capture screenshot.")
		return
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var stem := SCREENSHOT_FOLDER.path_join("Konhou-Oobeya-" + stamp)
	var path := stem + ".png"
	var suffix := 1
	while FileAccess.file_exists(path):
		path = "%s-%d.png" % [stem, suffix]
		suffix += 1
	error = image.save_png(path)
	if error == OK:
		print("Screenshot saved to ", ProjectSettings.globalize_path(path))
	else:
		push_warning("Could not save screenshot. " + error_string(error))
