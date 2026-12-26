extends Node2D

signal menu_action_requested(action: StringName)

const MainMenuButton = preload("main_menu_button.gd")

@onready var _menu: Container = $CanvasLayer/Menu
var _buttons: Array[MainMenuButton] = []
var _selected: MainMenuButton


func _ready() -> void:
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
		button.mouse_entered.connect(button.grab_focus)
		button.pressed.connect(_activate.bind(button.action))
		button.set_selected(false, false)

	_selected = _buttons.front()
	_selected.set_selected(true, false)
	_selected.grab_focus.call_deferred()


func _select(button: MainMenuButton) -> void:
	if _selected == button:
		return
	if _selected != null:
		_selected.set_selected(false)
	_selected = button
	_selected.set_selected(true)


func _activate(action: StringName) -> void:
	menu_action_requested.emit(action)
	if action == &"quit":
		get_tree().quit()
