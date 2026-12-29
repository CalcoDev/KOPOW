extends Button

@export var action: StringName
@export_range(0.0, 1.0, 0.01) var inactive_opacity := 0.56

const MenuText = preload("menu_text.gd")
const IDLE_STYLE = preload("res://resources/decorated_text_styles/main_menu_idle.tres")
const HIGHLIGHT_STYLE = preload("res://resources/decorated_text_styles/main_menu_highlight.tres")

@onready var _marker: Control = $SelectionMarker
@onready var _rule: TextureRect = $BranchRule
@onready var _text_layers: MenuText = $TextLayers
var _fade: Tween


func _ready() -> void:
	MenuText.hide_native_text(self)
	_text_layers.configure(get_theme_font("font"), get_theme_font_size("font_size"),
			IDLE_STYLE, HIGHLIGHT_STYLE, inactive_opacity)
	_text_layers.set_text(text)


func set_selected(selected: bool, animate: bool = true) -> void:
	z_index = 1 if selected else 0
	_text_layers.set_highlighted(selected, animate)
	var opacity := 1.0 if selected else inactive_opacity
	if _fade != null:
		_fade.kill()
	if animate:
		_fade = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_fade.tween_property(_rule, "modulate:a", opacity, 0.20)
		_fade.parallel().tween_property(_marker, "modulate:a", float(selected), 0.20)
	else:
		_rule.modulate.a = opacity
		_marker.modulate.a = float(selected)
	_marker.show()
