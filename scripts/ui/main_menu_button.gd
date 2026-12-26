extends Button

@export var action: StringName
@export_range(0.0, 1.0, 0.01) var inactive_opacity := 0.56

@onready var _marker: Control = $SelectionMarker
var _fade: Tween


func set_selected(selected: bool, animate: bool = true) -> void:
	z_index = 1 if selected else 0
	_marker.visible = selected
	var opacity := 1.0 if selected else inactive_opacity
	if _fade != null:
		_fade.kill()
	if animate:
		_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_fade.tween_property(self, "modulate:a", opacity, 0.16)
	else:
		modulate.a = opacity
