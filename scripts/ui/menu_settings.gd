extends RefCounted

const SAVE_PATH := "user://settings.cfg"
const WINDOW_MODES := [Window.MODE_WINDOWED, Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
const FPS_LIMITS := [0, 30, 60, 120, 144, 240]
const RESOLUTIONS := [
	Vector2i(640, 360), Vector2i(960, 540), Vector2i(1280, 720),
	Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440),
]
const MOVEMENT_ACTIONS := [&"move_up", &"move_left", &"move_down", &"move_right"]
const MOVEMENT_KEYS := [[KEY_W, KEY_A, KEY_S, KEY_D], [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]]
const DEFAULT_KEYS := {&"shoot": KEY_Z, &"bomb": KEY_X, &"slow_movement": KEY_SHIFT, &"pause": KEY_ESCAPE}

var mode := 0
var resolution := Vector2i(1280, 720)
var vsync := false
var max_fps := 240
var movement := 1
var bindings: Dictionary = DEFAULT_KEYS.duplicate()


func load_saved() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false
	mode = clampi(int(config.get_value("display", "mode", mode)), 0, WINDOW_MODES.size() - 1)
	var saved_size: Variant = config.get_value("display", "resolution", resolution)
	if saved_size is Vector2i and saved_size.x > 0 and saved_size.y > 0:
		resolution = saved_size
	vsync = bool(config.get_value("display", "vsync", vsync))
	max_fps = maxi(int(config.get_value("display", "max_fps", max_fps)), 0)
	movement = clampi(int(config.get_value("keyboard", "movement", movement)), 0, 1)
	for action in bindings:
		bindings[action] = int(config.get_value("keyboard", String(action), bindings[action]))
	if not bindings_are_unique(movement, bindings):
		movement = 1
		bindings = DEFAULT_KEYS.duplicate()
	return true


func save() -> Error:
	var config := ConfigFile.new()
	config.set_value("display", "mode", mode)
	config.set_value("display", "resolution", resolution)
	config.set_value("display", "vsync", vsync)
	config.set_value("display", "max_fps", max_fps)
	config.set_value("keyboard", "movement", movement)
	for action in bindings:
		config.set_value("keyboard", String(action), bindings[action])
	return config.save(SAVE_PATH)


func apply_display(window: Window) -> void:
	Engine.max_fps = max_fps
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	window.mode = WINDOW_MODES[mode]
	if mode == 0:
		window.borderless = false
		var work_area := DisplayServer.screen_get_usable_rect(window.current_screen)
		window.size = resolution.min(max_window_size(window))
		if work_area.has_area():
			window.move_to_center()


func max_window_size(window: Window) -> Vector2i:
	var available := DisplayServer.screen_get_usable_rect(window.current_screen).size - Vector2i(24, 56)
	return available if available.x > 0 and available.y > 0 else Vector2i(32768, 32768)


func apply_keyboard() -> void:
	for index in MOVEMENT_ACTIONS.size():
		_set_keyboard_event(MOVEMENT_ACTIONS[index], MOVEMENT_KEYS[movement][index])
	for action in bindings:
		_set_keyboard_event(action, bindings[action])


func bindings_are_unique(preset: int, keys: Dictionary) -> bool:
	var used: Array = MOVEMENT_KEYS[preset].duplicate()
	for key in keys.values():
		if key == KEY_NONE or used.has(key):
			return false
		used.append(key)
	return true


func _set_keyboard_event(action: StringName, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
