extends Node2D

signal menu_action_requested(action: StringName)

const MainMenuButton = preload("main_menu_button.gd")

const DiagonalMenu = preload("diagonal_menu_container.gd")
const OptionsScreen = preload("options_screen.gd")
enum State { INTRO, WAITING, REVEALING, MENU, OPTIONS }

@onready var _home: Control = $CanvasLayer/Home
@onready var _haze: Control = $CanvasLayer/HazeStage
@onready var _title_slide: Control = $CanvasLayer/Home/TitleStage/TitleSlide
@onready var _title_parallax: Control = _title_slide.get_node("TitleParallax")
@onready var _backdrop: Control = _title_parallax.get_node("Backdrop")
@onready var _title: Control = _title_parallax.get_node("Title")
@onready var _subtitle: Label = _title_parallax.get_node("English Subtitle")
@onready var _menu_slide: Control = $CanvasLayer/Home/MenuSlide
@onready var _menu_parallax: Control = _menu_slide.get_node("MenuParallax")
@onready var _menu: DiagonalMenu = _menu_parallax.get_node("Menu")
@onready var _options: OptionsScreen = $CanvasLayer/OptionsScreen
@onready var _prompt: Label = $CanvasLayer/Home/ContinuePrompt
@onready var _curtain: ColorRect = $CanvasLayer/Home/WhiteCurtain

var _buttons: Array[MainMenuButton] = []
var _selected: MainMenuButton
var _state := State.INTRO
var _advance_requested := false
var _reveal_amount := 0.0
var _pointer_offset := Vector2.ZERO
var _prompt_tween: Tween


func _ready() -> void:
	_setup_buttons()
	_options.close_requested.connect(_return_from_options)
	$WindowShortcuts.window_mode_changed.connect(_options.sync_window_mode)
	get_viewport().size_changed.connect(_layout_slide)
	_layout_slide()
	_play_intro()


func _input(event: InputEvent) -> void:
	if _state == State.MENU or _state == State.OPTIONS or not _is_continue_press(event):
		return
	get_viewport().set_input_as_handled()
	if _state == State.INTRO:
		_advance_requested = true
	elif _state == State.WAITING:
		_reveal_menu()


func _process(delta: float) -> void:
	# var viewport_size := get_viewport_rect().size
	# if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
	# 	return
	# var pointer := get_viewport().get_mouse_position()
	# var target := (pointer / viewport_size * 2.0 - Vector2.ONE).clamp(-Vector2.ONE, Vector2.ONE)
	# if not Rect2(Vector2.ZERO, viewport_size).has_point(pointer):
	# 	target = Vector2.ZERO
	# _pointer_offset = _pointer_offset.lerp(target, 1.0 - exp(-8.0 * delta))
	# _title_parallax.position = _pointer_offset * Vector2(12, 8)
	# _backdrop.position = _pointer_offset * Vector2(-6, -4)
	# _menu_parallax.position = _pointer_offset * Vector2(8, 6)
	pass


func _is_continue_press(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventJoypadButton:
		return event.pressed
	return event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT


func _play_intro() -> void:
	var subtitle_y := _subtitle.position.y
	_backdrop.modulate.a = 0.0
	_backdrop.scale = Vector2.ONE * 0.77
	_haze.modulate.a = 0.0
	_haze.scale = _backdrop.scale
	_title.modulate.a = 0.0
	_title.scale = Vector2.ONE * 1.29
	_subtitle.modulate.a = 0.0
	_subtitle.position.y = subtitle_y + 30.0
	_menu_slide.hide()
	_menu_slide.modulate.a = 0.0
	_prompt.hide()
	_prompt.modulate.a = 0.0

	var intro := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	intro.tween_property(_curtain, "modulate:a", 0.0, 0.58)
	intro.parallel().tween_property(_backdrop, "modulate:a", 1.0, 0.85).set_delay(0.17)
	intro.parallel().tween_property(_backdrop, "scale", Vector2.ONE, 0.85).set_delay(0.17)
	intro.parallel().tween_property(_haze, "modulate:a", 1.0, 0.85).set_delay(0.17)
	intro.parallel().tween_property(_haze, "scale", Vector2.ONE, 0.85).set_delay(0.17)
	intro.tween_property(_title, "modulate:a", 1.0, 0.63)
	intro.parallel().tween_property(_title, "scale", Vector2.ONE, 0.72)
	intro.tween_property(_subtitle, "modulate:a", 1.0, 0.52)
	intro.parallel().tween_property(_subtitle, "position:y", subtitle_y, 0.52)
	intro.tween_callback(_finish_intro)


func _finish_intro() -> void:
	_curtain.hide()
	_state = State.WAITING
	if _advance_requested:
		_reveal_menu()
		return
	_prompt.show()
	_prompt_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_prompt_tween.tween_property(_prompt, "modulate:a", 0.9, 0.9)
	_prompt_tween.tween_property(_prompt, "modulate:a", 0.52, 1.05)


func _reveal_menu() -> void:
	_state = State.REVEALING
	if _prompt_tween != null:
		_prompt_tween.kill()
	_menu_slide.show()
	var reveal := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_method(_set_reveal_amount, 0.0, 1.0, 0.78)
	reveal.parallel().tween_property(_menu_slide, "modulate:a", 1.0, 0.57).set_delay(0.16)
	reveal.parallel().tween_property(_prompt, "modulate:a", 0.0, 0.18)
	for index in _buttons.size():
		var button := _buttons[index]
		var opacity := button.modulate.a
		var delay := 0.14 + index * 0.10
		button.modulate.a = 0.0
		_menu.set_entrance_offset(button, 118.0)
		reveal.parallel().tween_property(button, "modulate:a", opacity, 0.34).set_delay(delay)
		reveal.parallel().tween_method(
				func(offset: float) -> void: _menu.set_entrance_offset(button, offset),
				118.0, 0.0, 0.38).set_delay(delay)
	reveal.tween_callback(_finish_reveal)


func _set_reveal_amount(amount: float) -> void:
	_reveal_amount = amount
	_layout_slide()


func _layout_slide() -> void:
	_title_slide.position.x = -get_viewport_rect().size.x * 0.1276 * _reveal_amount
	_menu_slide.position.x = 280.0 * (1.0 - _reveal_amount)


func _finish_reveal() -> void:
	_set_reveal_amount(1.0)
	_state = State.MENU
	_prompt.hide()
	if _selected != null:
		_selected.grab_focus()


func _setup_buttons() -> void:
	for child in _menu.get_children():
		if child is MainMenuButton:
			_buttons.append(child)
	if _buttons.is_empty():
		return

	for index in _buttons.size():
		var button := _buttons[index]
		var previous := _buttons[posmod(index - 1, _buttons.size())]
		var next := _buttons[(index + 1) % _buttons.size()]
		button.focus_neighbor_top = button.get_path_to(previous)
		button.focus_neighbor_bottom = button.get_path_to(next)
		button.focus_previous = button.get_path_to(previous)
		button.focus_next = button.get_path_to(next)
		button.focus_entered.connect(_select.bind(button))
		button.mouse_entered.connect(_focus_on_hover.bind(button))
		button.pressed.connect(_activate.bind(button))
		button.set_selected(false, false)

	_selected = _buttons.front()
	_selected.set_selected(true, false)


func _focus_on_hover(button: MainMenuButton) -> void:
	if _state == State.MENU:
		button.grab_focus()


func _select(button: MainMenuButton) -> void:
	if _selected == button:
		return
	if _selected != null:
		_selected.set_selected(false)
	_selected = button
	_selected.set_selected(true)


func _activate(button: MainMenuButton) -> void:
	if _state != State.MENU:
		return
	var action := button.action
	menu_action_requested.emit(action)
	match action:
		&"options":
			_select(button)
			_state = State.OPTIONS
			button.release_focus()
			_open_options()
		&"quit":
			get_tree().quit()


func _open_options() -> void:
	_options.show()
	await _slide_screens(_home, _options)
	_home.hide()
	_options.finish_open()


func _slide_screens(outgoing: Control, incoming: Control) -> void:
	var move := func(progress: float) -> void:
		var width := get_viewport_rect().size.x
		outgoing.position.x = -width * progress
		incoming.position.x = width * (1.0 - progress)
	move.call(0.0)
	var slide := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	slide.tween_method(move, 0.0, 1.0, 0.57)
	await slide.finished
	move.call(1.0)


func _return_from_options() -> void:
	_home.show()
	await _slide_screens(_options, _home)
	_options.hide()
	_state = State.MENU
	if _selected != null:
		_selected.grab_focus()
