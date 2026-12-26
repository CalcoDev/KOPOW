@tool
class_name DecoratedTextStyle
extends Resource
## Share this resource to apply the same layer settings to several DecoratedLabels.
## Distances are in logical UI pixels. Angles increase clockwise from right.

@export_group("Face")
@export var face_enabled: bool = true:
	set(value):
		if face_enabled == value:
			return
		face_enabled = value
		emit_changed()
@export var face_color: Color = Color.WHITE:
	set(value):
		if face_color == value:
			return
		face_color = value
		emit_changed()
@export var face_gradient: Gradient:
	set(value):
		if face_gradient == value:
			return
		face_gradient = value
		_watch_gradients()
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var face_gradient_angle: float = 90.0:
	set(value):
		if face_gradient_angle == value:
			return
		face_gradient_angle = value
		emit_changed()
@export_range(-2, 2, 0.01, "or_less", "or_greater") var face_gradient_offset: float = 0.0:
	set(value):
		if face_gradient_offset == value:
			return
		face_gradient_offset = value
		emit_changed()
@export_range(0.01, 8, 0.01, "or_greater") var face_gradient_scale: float = 1.0:
	set(value):
		if face_gradient_scale == value:
			return
		face_gradient_scale = value
		emit_changed()

@export_group("Inner Outline")
@export var inner_outline_enabled: bool = false:
	set(value):
		if inner_outline_enabled == value:
			return
		inner_outline_enabled = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var inner_outline_thickness: float = 2.0:
	set(value):
		if inner_outline_thickness == value:
			return
		inner_outline_thickness = value
		emit_changed()
@export var inner_outline_color: Color = Color(1.0, 0.85, 0.6):
	set(value):
		if inner_outline_color == value:
			return
		inner_outline_color = value
		emit_changed()
@export_range(0, 1, 0.01) var inner_outline_opacity: float = 1.0:
	set(value):
		if inner_outline_opacity == value:
			return
		inner_outline_opacity = value
		emit_changed()
@export_range(0, 16, 0.05, "suffix:px") var inner_outline_softness: float = 0.0:
	set(value):
		if inner_outline_softness == value:
			return
		inner_outline_softness = value
		emit_changed()
@export var inner_outline_gradient: Gradient:
	set(value):
		if inner_outline_gradient == value:
			return
		inner_outline_gradient = value
		_watch_gradients()
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var inner_outline_gradient_angle: float = 90.0:
	set(value):
		if inner_outline_gradient_angle == value:
			return
		inner_outline_gradient_angle = value
		emit_changed()
@export_range(-2, 2, 0.01, "or_less", "or_greater") var inner_outline_gradient_offset: float = 0.0:
	set(value):
		if inner_outline_gradient_offset == value:
			return
		inner_outline_gradient_offset = value
		emit_changed()
@export_range(0.01, 8, 0.01, "or_greater") var inner_outline_gradient_scale: float = 1.0:
	set(value):
		if inner_outline_gradient_scale == value:
			return
		inner_outline_gradient_scale = value
		emit_changed()

@export_group("Outer Outline 1")
@export var outer_outline_1_enabled: bool = false:
	set(value):
		if outer_outline_1_enabled == value:
			return
		outer_outline_1_enabled = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var outer_outline_1_thickness: float = 2.0:
	set(value):
		if outer_outline_1_thickness == value:
			return
		outer_outline_1_thickness = value
		emit_changed()
@export var outer_outline_1_color: Color = Color(0.12, 0.08, 0.18):
	set(value):
		if outer_outline_1_color == value:
			return
		outer_outline_1_color = value
		emit_changed()
@export_range(0, 1, 0.01) var outer_outline_1_opacity: float = 1.0:
	set(value):
		if outer_outline_1_opacity == value:
			return
		outer_outline_1_opacity = value
		emit_changed()
@export_range(0, 16, 0.05, "suffix:px") var outer_outline_1_softness: float = 0.0:
	set(value):
		if outer_outline_1_softness == value:
			return
		outer_outline_1_softness = value
		emit_changed()
@export var outer_outline_1_gradient: Gradient:
	set(value):
		if outer_outline_1_gradient == value:
			return
		outer_outline_1_gradient = value
		_watch_gradients()
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var outer_outline_1_gradient_angle: float = 90.0:
	set(value):
		if outer_outline_1_gradient_angle == value:
			return
		outer_outline_1_gradient_angle = value
		emit_changed()
@export_range(-2, 2, 0.01, "or_less", "or_greater") var outer_outline_1_gradient_offset: float = 0.0:
	set(value):
		if outer_outline_1_gradient_offset == value:
			return
		outer_outline_1_gradient_offset = value
		emit_changed()
@export_range(0.01, 8, 0.01, "or_greater") var outer_outline_1_gradient_scale: float = 1.0:
	set(value):
		if outer_outline_1_gradient_scale == value:
			return
		outer_outline_1_gradient_scale = value
		emit_changed()

@export_group("Outer Outline 2")
@export var outer_outline_2_enabled: bool = false:
	set(value):
		if outer_outline_2_enabled == value:
			return
		outer_outline_2_enabled = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var outer_outline_2_thickness: float = 2.0:
	set(value):
		if outer_outline_2_thickness == value:
			return
		outer_outline_2_thickness = value
		emit_changed()
@export var outer_outline_2_color: Color = Color(0.02, 0.02, 0.04):
	set(value):
		if outer_outline_2_color == value:
			return
		outer_outline_2_color = value
		emit_changed()
@export_range(0, 1, 0.01) var outer_outline_2_opacity: float = 1.0:
	set(value):
		if outer_outline_2_opacity == value:
			return
		outer_outline_2_opacity = value
		emit_changed()
@export_range(0, 16, 0.05, "suffix:px") var outer_outline_2_softness: float = 0.0:
	set(value):
		if outer_outline_2_softness == value:
			return
		outer_outline_2_softness = value
		emit_changed()
@export var outer_outline_2_gradient: Gradient:
	set(value):
		if outer_outline_2_gradient == value:
			return
		outer_outline_2_gradient = value
		_watch_gradients()
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var outer_outline_2_gradient_angle: float = 90.0:
	set(value):
		if outer_outline_2_gradient_angle == value:
			return
		outer_outline_2_gradient_angle = value
		emit_changed()
@export_range(-2, 2, 0.01, "or_less", "or_greater") var outer_outline_2_gradient_offset: float = 0.0:
	set(value):
		if outer_outline_2_gradient_offset == value:
			return
		outer_outline_2_gradient_offset = value
		emit_changed()
@export_range(0.01, 8, 0.01, "or_greater") var outer_outline_2_gradient_scale: float = 1.0:
	set(value):
		if outer_outline_2_gradient_scale == value:
			return
		outer_outline_2_gradient_scale = value
		emit_changed()

@export_group("Outer Glow")
@export var outer_glow_enabled: bool = false:
	set(value):
		if outer_glow_enabled == value:
			return
		outer_glow_enabled = value
		emit_changed()
@export var outer_glow_color: Color = Color(0.76, 0.48, 1.0):
	set(value):
		if outer_glow_color == value:
			return
		outer_glow_color = value
		emit_changed()
@export_range(0, 1, 0.01) var outer_glow_opacity: float = 0.65:
	set(value):
		if outer_glow_opacity == value:
			return
		outer_glow_opacity = value
		emit_changed()
@export_range(0, 512, 0.1, "or_greater", "suffix:px") var outer_glow_radius: float = 16.0:
	set(value):
		if outer_glow_radius == value:
			return
		outer_glow_radius = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var outer_glow_spread: float = 0.0:
	set(value):
		if outer_glow_spread == value:
			return
		outer_glow_spread = value
		emit_changed()
@export_range(0.1, 5, 0.05) var outer_glow_falloff: float = 1.0:
	set(value):
		if outer_glow_falloff == value:
			return
		outer_glow_falloff = value
		emit_changed()
@export var outer_glow_use_outlines: bool = false:
	set(value):
		if outer_glow_use_outlines == value:
			return
		outer_glow_use_outlines = value
		emit_changed()

@export_group("Directional Glow")
@export var directional_glow_enabled: bool = false:
	set(value):
		if directional_glow_enabled == value:
			return
		directional_glow_enabled = value
		emit_changed()
@export var directional_glow_color: Color = Color(0.63, 0.75, 1.0):
	set(value):
		if directional_glow_color == value:
			return
		directional_glow_color = value
		emit_changed()
@export_range(0, 1, 0.01) var directional_glow_opacity: float = 0.85:
	set(value):
		if directional_glow_opacity == value:
			return
		directional_glow_opacity = value
		emit_changed()
@export var directional_glow_radii: Vector2 = Vector2(70.0, 3.0):
	set(value):
		if directional_glow_radii == value:
			return
		directional_glow_radii = value
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var directional_glow_rotation: float = 0.0:
	set(value):
		if directional_glow_rotation == value:
			return
		directional_glow_rotation = value
		emit_changed()
@export var directional_glow_offset: Vector2 = Vector2.ZERO:
	set(value):
		if directional_glow_offset == value:
			return
		directional_glow_offset = value
		emit_changed()

@export_group("Baseline Flare")
@export var baseline_flare_enabled: bool = false:
	set(value):
		if baseline_flare_enabled == value:
			return
		baseline_flare_enabled = value
		emit_changed()
@export var baseline_flare_color: Color = Color(1.0, 0.43, 0.62):
	set(value):
		if baseline_flare_color == value:
			return
		baseline_flare_color = value
		emit_changed()
@export var baseline_flare_size: Vector2 = Vector2(260.0, 12.0):
	set(value):
		if baseline_flare_size == value:
			return
		baseline_flare_size = value
		emit_changed()
@export var baseline_flare_offset: Vector2 = Vector2.ZERO:
	set(value):
		if baseline_flare_offset == value:
			return
		baseline_flare_offset = value
		emit_changed()
@export var baseline_flare_at_baseline: bool = true:
	set(value):
		if baseline_flare_at_baseline == value:
			return
		baseline_flare_at_baseline = value
		emit_changed()
@export_range(0, 1, 0.01) var baseline_flare_intensity: float = 0.8:
	set(value):
		if baseline_flare_intensity == value:
			return
		baseline_flare_intensity = value
		emit_changed()
@export_range(0.1, 12, 0.05) var baseline_flare_falloff: float = 2.0:
	set(value):
		if baseline_flare_falloff == value:
			return
		baseline_flare_falloff = value
		emit_changed()

@export_group("Drop Shadow")
@export var drop_shadow_enabled: bool = false:
	set(value):
		if drop_shadow_enabled == value:
			return
		drop_shadow_enabled = value
		emit_changed()
@export var drop_shadow_color: Color = Color(0.03, 0.01, 0.04):
	set(value):
		if drop_shadow_color == value:
			return
		drop_shadow_color = value
		emit_changed()
@export_range(0, 1, 0.01) var drop_shadow_opacity: float = 0.75:
	set(value):
		if drop_shadow_opacity == value:
			return
		drop_shadow_opacity = value
		emit_changed()
@export var drop_shadow_offset: Vector2 = Vector2(3.0, 5.0):
	set(value):
		if drop_shadow_offset == value:
			return
		drop_shadow_offset = value
		emit_changed()
@export_range(0, 512, 0.1, "or_greater", "suffix:px") var drop_shadow_radius: float = 9.0:
	set(value):
		if drop_shadow_radius == value:
			return
		drop_shadow_radius = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var drop_shadow_spread: float = 0.0:
	set(value):
		if drop_shadow_spread == value:
			return
		drop_shadow_spread = value
		emit_changed()

@export_group("Inner Glow")
@export var inner_glow_enabled: bool = false:
	set(value):
		if inner_glow_enabled == value:
			return
		inner_glow_enabled = value
		emit_changed()
@export var inner_glow_color: Color = Color(1.0, 0.8, 0.45):
	set(value):
		if inner_glow_color == value:
			return
		inner_glow_color = value
		emit_changed()
@export_range(0, 1, 0.01) var inner_glow_opacity: float = 0.65:
	set(value):
		if inner_glow_opacity == value:
			return
		inner_glow_opacity = value
		emit_changed()
@export_range(0, 128, 0.1, "or_greater", "suffix:px") var inner_glow_radius: float = 6.0:
	set(value):
		if inner_glow_radius == value:
			return
		inner_glow_radius = value
		emit_changed()
@export_range(0.1, 5, 0.05) var inner_glow_falloff: float = 1.0:
	set(value):
		if inner_glow_falloff == value:
			return
		inner_glow_falloff = value
		emit_changed()

@export_group("Inner Shadow")
@export var inner_shadow_enabled: bool = false:
	set(value):
		if inner_shadow_enabled == value:
			return
		inner_shadow_enabled = value
		emit_changed()
@export var inner_shadow_color: Color = Color(0.22, 0.08, 0.12):
	set(value):
		if inner_shadow_color == value:
			return
		inner_shadow_color = value
		emit_changed()
@export_range(0, 1, 0.01) var inner_shadow_opacity: float = 0.65:
	set(value):
		if inner_shadow_opacity == value:
			return
		inner_shadow_opacity = value
		emit_changed()
@export_range(0, 128, 0.1, "or_greater", "suffix:px") var inner_shadow_radius: float = 6.0:
	set(value):
		if inner_shadow_radius == value:
			return
		inner_shadow_radius = value
		emit_changed()
@export var inner_shadow_offset: Vector2 = Vector2(2.0, 2.0):
	set(value):
		if inner_shadow_offset == value:
			return
		inner_shadow_offset = value
		emit_changed()
@export_range(0.1, 5, 0.05) var inner_shadow_falloff: float = 1.0:
	set(value):
		if inner_shadow_falloff == value:
			return
		inner_shadow_falloff = value
		emit_changed()

@export_group("Bevel")
@export var bevel_enabled: bool = false:
	set(value):
		if bevel_enabled == value:
			return
		bevel_enabled = value
		emit_changed()
@export var bevel_highlight_color: Color = Color(1.0, 0.9, 0.7):
	set(value):
		if bevel_highlight_color == value:
			return
		bevel_highlight_color = value
		emit_changed()
@export var bevel_shadow_color: Color = Color(0.21, 0.08, 0.09):
	set(value):
		if bevel_shadow_color == value:
			return
		bevel_shadow_color = value
		emit_changed()
@export_range(-360, 360, 0.1, "degrees") var bevel_light_direction: float = -125.0:
	set(value):
		if bevel_light_direction == value:
			return
		bevel_light_direction = value
		emit_changed()
@export_range(0, 16, 0.05, "suffix:px") var bevel_depth: float = 1.0:
	set(value):
		if bevel_depth == value:
			return
		bevel_depth = value
		emit_changed()
@export_range(0, 32, 0.05, "suffix:px") var bevel_width: float = 2.5:
	set(value):
		if bevel_width == value:
			return
		bevel_width = value
		emit_changed()
@export_range(0, 1, 0.01) var bevel_strength: float = 0.65:
	set(value):
		if bevel_strength == value:
			return
		bevel_strength = value
		emit_changed()
@export var bevel_engraved: bool = false:
	set(value):
		if bevel_engraved == value:
			return
		bevel_engraved = value
		emit_changed()

var _watched_gradients: Array[Gradient] = []


func _watch_gradients() -> void:
	for gradient in _watched_gradients:
		gradient.changed.disconnect(emit_changed)
	_watched_gradients.clear()
	var gradients: Array[Gradient] = [
		face_gradient,
		inner_outline_gradient,
		outer_outline_1_gradient,
		outer_outline_2_gradient,
	]
	for gradient in gradients:
		if gradient != null and not _watched_gradients.has(gradient):
			gradient.changed.connect(emit_changed)
			_watched_gradients.append(gradient)
