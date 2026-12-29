extends Control
## Two cached DecoratedLabel composites. Focus animation only changes opacity.

@onready var _idle: DecoratedLabel = $Idle
@onready var _highlight: DecoratedLabel = $Highlight

var _fade: Tween
var _pulse: Tween
var _highlighted := false


static func hide_native_text(control: Control) -> void:
	for color_name in [&"font_color", &"font_focus_color", &"font_hover_color",
			&"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color",
			&"font_outline_color"]:
		control.add_theme_color_override(color_name, Color.TRANSPARENT)


func configure(font: Font, point_size: int, idle: DecoratedTextStyle,
		highlight: DecoratedTextStyle, idle_opacity: float) -> void:
	_idle.font = font
	_idle.font_size = point_size
	_idle.style = idle
	_idle.modulate.a = idle_opacity
	_highlight.font = font
	_highlight.font_size = point_size
	_highlight.style = highlight


func set_text(value: String) -> void:
	_idle.text = value
	_highlight.text = value


func set_highlighted(enabled: bool, animate: bool = true) -> void:
	if _highlighted == enabled:
		return
	_highlighted = enabled
	if _fade != null:
		_fade.kill()
	if _pulse != null:
		_pulse.kill()

	var alpha := 1.0 if enabled else 0.0
	if not animate:
		_highlight.modulate.a = alpha
		if enabled:
			_start_pulse()
		return
	_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_fade.tween_property(_highlight, "modulate:a", alpha, 0.20)
	if enabled:
		_fade.tween_callback(_start_pulse)


func _start_pulse() -> void:
	_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pulse.tween_property(_highlight, "modulate:a", 0.54, 0.59)
	_pulse.tween_property(_highlight, "modulate:a", 1.0, 0.59)
