@tool
extends RefCounted
## Maps style layers to masks, padding, and composite shader inputs.

const Surface = preload("render_surface.gd")
const DISTANCE_SHADER = preload("../shaders/distance.gdshader")
const SPREAD_SHADER = preload("../shaders/spread.gdshader")
const BLUR_SHADER = preload("../shaders/blur.gdshader")
const COMPOSITE_SHADER = preload("../shaders/composite.gdshader")

const MAX_RASTER_SIDE := 8192
const MAX_RASTER_PIXELS := 2_000_000.0
const MAX_DISTANCE_REACH := 190
const MAX_BLUR_STEPS := 48

var _surface: Surface
var _gradients: Dictionary[StringName, GradientTexture1D] = {}
var _allocation := Rect2()
var _scale := 1.0
var _warned_about_size := false


func _init(surface: Surface) -> void:
	_surface = surface


func _blur_support(radius: Vector2) -> Vector2:
	# Very wide kernels add a narrower Gaussian prefilter along the same axis.
	return radius.max(Vector2.ZERO) * 1.05 + Vector2.ONE


func _effect_bounds(rect: Rect2, radius: Vector2, offset: Vector2) -> Rect2:
	var expanded := Rect2(rect.position - radius, rect.size + 2.0 * radius)
	return expanded.merge(Rect2(expanded.position + offset, expanded.size))


func _allocate(decoration: DecoratedTextStyle, first: float, second: float,
		outer_spread: float, flare_center: Vector2, layout_changed: bool, raster_scale: int, glyph_padding: int) -> void:
	# Shaped advance boxes can omit italic bearings, swashes and antialiasing.
	var font_size := _surface.glyphs.get_theme_font_size("font_size")
	var ink := _surface.glyphs.text_bounds.grow(ceilf(font_size * 0.5) + 2.0 + maxi(glyph_padding, 0))
	var required := ink.grow(maxf(first, second))
	if decoration.outer_glow_enabled:
		var support := _blur_support(Vector2.ONE * decoration.outer_glow_radius)
		required = required.merge(_effect_bounds(ink.grow(outer_spread), support, Vector2.ZERO))
	if decoration.drop_shadow_enabled:
		var support := _blur_support(Vector2.ONE * decoration.drop_shadow_radius)
		required = required.merge(_effect_bounds(ink.grow(maxf(0.0, decoration.drop_shadow_spread)),
				support, decoration.drop_shadow_offset))
	if decoration.directional_glow_enabled:
		var axis := Vector2.RIGHT.rotated(deg_to_rad(decoration.directional_glow_rotation))
		var radii := _blur_support(decoration.directional_glow_radii)
		var support := axis.abs() * radii.x + axis.orthogonal().abs() * radii.y
		required = required.merge(_effect_bounds(ink, support, decoration.directional_glow_offset))
	if decoration.inner_shadow_enabled and not decoration.inner_shadow_offset.is_zero_approx():
		# Translated samples can land outside the glyph box and still contain
		# some of the blurred mask.
		var support := _blur_support(Vector2.ONE * decoration.inner_shadow_radius)
		required = required.merge(_effect_bounds(ink, support, Vector2.ZERO))
	if decoration.baseline_flare_enabled:
		var flare_size := decoration.baseline_flare_size.max(Vector2.ZERO)
		required = required.merge(Rect2(flare_center - flare_size * 0.5, flare_size))
	var start := required.position.floor()
	required = Rect2(start, required.end.ceil() - start)

	if not layout_changed and _allocation.has_area() and _allocation.encloses(required):
		return
	_allocation = required
	_scale = _choose_scale(required.size, raster_scale)
	_surface.update_mask(required, _scale)


func _choose_scale(logical_size: Vector2, raster_scale: int) -> float:
	var requested := float(clampi(raster_scale, 1, 4))
	var max_axis := float(MAX_RASTER_SIDE - 1) / maxf(logical_size.x, logical_size.y)
	var max_area := sqrt(MAX_RASTER_PIXELS / (logical_size.x * logical_size.y))
	var limit := minf(max_axis, max_area)
	while requested > 1.0 and requested > limit:
		requested *= 0.5
	if limit < 1.0 and not _warned_about_size:
		push_warning("DecoratedLabel is using a subpixel raster scale to fit its padded texture. Use wrapping or split the text into smaller labels for sharper rendering.")
		_warned_about_size = true
	return minf(requested, limit)


func _spread_mask(key: StringName, shape: Vector2, second_shape: Vector2, field: Surface.RenderPass) -> Surface.RenderPass:
	return _surface.render_pass(key, SPREAD_SHADER, {
		&"mask": _surface.mask.get_texture(), &"field": field.viewport.get_texture(),
		&"shape": shape * _scale, &"second_shape": second_shape * _scale,
	}, field.changed or _surface.mask_changed)


func _gaussian_axis(key: StringName, input: Surface.RenderPass, radius: float, axis: Vector2) -> Surface.RenderPass:
	var radius_pixels := radius * _scale
	if radius_pixels < 0.5:
		return input
	if radius_pixels > MAX_BLUR_STEPS * 2.0:
		input = _gaussian_axis(StringName(str(key) + "_prefilter"), input, radius / 24.0, axis)
	var steps := mini(ceili(radius_pixels), MAX_BLUR_STEPS)
	return _surface.render_pass(key, BLUR_SHADER, {
		&"mask": input.viewport.get_texture() if input != null else _surface.mask.get_texture(),
		&"sample_step": axis * radius_pixels / steps / Vector2(_surface.extent),
		&"sigma_in_steps": steps / 3.0, &"steps": steps,
	}, input.changed if input != null else _surface.mask_changed)


func _blur(key: String, input: Surface.RenderPass, radii: Vector2, angle: float = 0.0) -> Surface.RenderPass:
	var axis := Vector2.RIGHT.rotated(deg_to_rad(angle))
	input = _gaussian_axis(StringName(key + "_x"), input, radii.x, axis)
	return _gaussian_axis(StringName(key + "_y"), input, radii.y, axis.rotated(PI / 2.0))


func _mask_texture(pass_data: Surface.RenderPass) -> Texture2D:
	return pass_data.viewport.get_texture() if pass_data != null else _surface.mask.get_texture()


func _color(color: Color, enabled: bool, opacity: float) -> Color:
	return Color(color, clampf(color.a * opacity, 0.0, 1.0) if enabled else 0.0)


func _set_paint(parameters: Dictionary, key: String, color: Color, opacity: float,
		gradient: Gradient, angle: float, offset: float, scale: float) -> void:
	var direction := Vector2.RIGHT.rotated(deg_to_rad(angle))
	var mapping := Vector4.ZERO
	var texture: GradientTexture1D
	if gradient != null and opacity > 0.0:
		var cache_key := StringName(key)
		texture = _gradients.get(cache_key)
		if texture == null:
			texture = GradientTexture1D.new()
			texture.width = 512
			_gradients[cache_key] = texture
		texture.gradient = gradient
		mapping = Vector4(direction.x, direction.y, offset, maxf(scale, 0.01))
		color.a = 1.0
	parameters[StringName(key + "_color")] = _color(color, true, opacity)
	parameters[StringName(key + "_gradient")] = texture
	parameters[StringName(key + "_gradient_mapping")] = mapping


func render(s: DecoratedTextStyle, layout_changed: bool, raster_scale: int, glyph_padding: int,
		present: bool) -> void:
	_surface.begin_update()
	var first := maxf(s.outer_outline_1_thickness, 0.0) if s.outer_outline_1_enabled else 0.0
	var second_width := maxf(s.outer_outline_2_thickness, 0.0) if s.outer_outline_2_enabled else 0.0
	var second := first + second_width if second_width > 0.0 else 0.0
	var inner := maxf(s.inner_outline_thickness, 0.0) if s.inner_outline_enabled else 0.0
	var shadow_spread := maxf(s.drop_shadow_spread, 0.0) if s.drop_shadow_enabled else 0.0
	var outer_spread := maxf(s.outer_glow_spread, 0.0) if s.outer_glow_enabled else 0.0
	var flare_center := _surface.glyphs.text_bounds.get_center() + s.baseline_flare_offset
	if s.baseline_flare_at_baseline:
		flare_center.y = _surface.glyphs.last_baseline + s.baseline_flare_offset.y

	var outlined_glow := s.outer_glow_enabled and s.outer_glow_use_outlines
	var outline_reach := maxf(first, second) if outlined_glow else 0.0
	_allocate(s, first, second, outer_spread + outline_reach, flare_center, layout_changed, raster_scale, glyph_padding)

	var bevel_width := maxf(s.bevel_width, 0.0) if s.bevel_enabled and s.bevel_depth > 0.0 else 0.0
	var reach := maxf(maxf(first, second), maxf(inner, shadow_spread))
	reach = maxf(reach, maxf(outline_reach + outer_spread, bevel_width + (s.bevel_depth if bevel_width > 0.0 else 0.0)))
	var field: Surface.RenderPass
	if reach > 0.0:
		var search := clampi(ceili(reach * _scale) + 2, 2, MAX_DISTANCE_REACH)
		var row := _surface.render_pass(&"distance_x", DISTANCE_SHADER, {
			&"source_mask": _surface.mask.get_texture(), &"texel": Vector2.ONE / Vector2(_surface.extent),
			&"reach": search, &"vertical": false,
		}, _surface.mask_changed)
		field = _surface.render_pass(&"distance_y", DISTANCE_SHADER, {
			&"source_mask": _surface.mask.get_texture(), &"horizontal_distances": row.viewport.get_texture(),
			&"texel": Vector2.ONE / Vector2(_surface.extent), &"reach": search, &"vertical": true,
		}, row.changed or _surface.mask_changed)

	# Keep stroke radii within the representable range of the cached field.
	var max_distance := (MAX_DISTANCE_REACH - 2.0) / _scale
	var shadow: Surface.RenderPass
	if s.drop_shadow_enabled:
		if shadow_spread > 0.0:
			var shape := Vector2(minf(shadow_spread, max_distance), 0.0)
			shadow = _spread_mask(&"shadow_spread", shape, Vector2.ZERO, field)
		shadow = _blur("shadow", shadow, Vector2.ONE * s.drop_shadow_radius)
	var directional: Surface.RenderPass
	if s.directional_glow_enabled:
		directional = _blur("directional", null, s.directional_glow_radii, s.directional_glow_rotation)
	var glow: Surface.RenderPass
	if s.outer_glow_enabled:
		if outer_spread + outline_reach > 0.0:
			var shape := Vector2(minf(outer_spread, max_distance), 0.0)
			var second_shape := Vector2.ZERO
			if first > 0.0 and outlined_glow:
				shape = Vector2(minf(outer_spread + first, max_distance), s.outer_outline_1_softness)
			if second > 0.0 and outlined_glow:
				second_shape = Vector2(minf(outer_spread + second, max_distance), s.outer_outline_2_softness)
			glow = _spread_mask(&"glow_spread", shape, second_shape, field)
		glow = _blur("outer_glow", glow, Vector2.ONE * s.outer_glow_radius)
	var inner_glow: Surface.RenderPass
	if s.inner_glow_enabled:
		inner_glow = _blur("inner_glow", null, Vector2.ONE * s.inner_glow_radius)
	var inner_shadow: Surface.RenderPass
	if s.inner_shadow_enabled:
		if s.inner_glow_enabled and s.inner_glow_radius == s.inner_shadow_radius:
			inner_shadow = inner_glow
		else:
			inner_shadow = _blur("inner_shadow", null, Vector2.ONE * s.inner_shadow_radius)

	var to_uv := Vector2.ONE * _scale / Vector2(_surface.extent)
	var parameters := {
		&"mask": _surface.mask.get_texture(), &"field": _mask_texture(field), &"raster_size": Vector2(_surface.extent),
		&"text_bounds": Vector4(
				(_surface.glyphs.text_bounds.position.x - _allocation.position.x) * _scale,
				(_surface.glyphs.text_bounds.position.y - _allocation.position.y) * _scale,
				_surface.glyphs.text_bounds.size.x * _scale, _surface.glyphs.text_bounds.size.y * _scale),
		&"inner_outline_shape": Vector2(minf(inner, max_distance), s.inner_outline_softness) * _scale,
		&"outer_outline_1_shape": Vector2(minf(first, max_distance), s.outer_outline_1_softness) * _scale,
		&"outer_outline_2_shape": Vector2(minf(second, max_distance), s.outer_outline_2_softness) * _scale,
		&"drop_shadow_mask": _mask_texture(shadow),
		&"drop_shadow_color": _color(s.drop_shadow_color, s.drop_shadow_enabled, s.drop_shadow_opacity),
		&"drop_shadow_offset": s.drop_shadow_offset * to_uv,
		&"flare_color": _color(s.baseline_flare_color, s.baseline_flare_enabled, s.baseline_flare_intensity),
		&"flare_center": (flare_center - _allocation.position) * _scale,
		&"flare_half_size": (s.baseline_flare_size * 0.5 * _scale).max(Vector2(0.001, 0.001)),
		&"flare_falloff": maxf(s.baseline_flare_falloff, 0.01),
		&"directional_glow_mask": _mask_texture(directional),
		&"directional_glow_color": _color(s.directional_glow_color, s.directional_glow_enabled, s.directional_glow_opacity),
		&"directional_glow_offset": s.directional_glow_offset * to_uv,
		&"outer_glow_mask": _mask_texture(glow),
		&"outer_glow_color": _color(s.outer_glow_color, s.outer_glow_enabled, s.outer_glow_opacity),
		&"outer_glow_falloff": maxf(s.outer_glow_falloff, 0.01),
		&"inner_glow_mask": _mask_texture(inner_glow),
		&"inner_glow_color": _color(s.inner_glow_color, s.inner_glow_enabled, s.inner_glow_opacity),
		&"inner_glow_falloff": maxf(s.inner_glow_falloff, 0.01),
		&"inner_shadow_mask": _mask_texture(inner_shadow),
		&"inner_shadow_color": _color(s.inner_shadow_color, s.inner_shadow_enabled, s.inner_shadow_opacity),
		&"inner_shadow_offset": s.inner_shadow_offset * to_uv,
		&"inner_shadow_falloff": maxf(s.inner_shadow_falloff, 0.01),
		&"bevel_highlight": _color(s.bevel_highlight_color, s.bevel_enabled, s.bevel_strength),
		&"bevel_shadow": _color(s.bevel_shadow_color, s.bevel_enabled, s.bevel_strength),
		&"bevel_light_offset": Vector2.RIGHT.rotated(deg_to_rad(s.bevel_light_direction)) * s.bevel_depth * to_uv,
		&"bevel_shape": Vector2(minf(bevel_width, max_distance) * _scale, -1.0 if s.bevel_engraved else 1.0),
	}
	_set_paint(parameters, "face", s.face_color, 1.0 if s.face_enabled else 0.0, s.face_gradient,
			s.face_gradient_angle, s.face_gradient_offset, s.face_gradient_scale)
	_set_paint(parameters, "inner_outline", s.inner_outline_color, s.inner_outline_opacity, s.inner_outline_gradient,
			s.inner_outline_gradient_angle, s.inner_outline_gradient_offset, s.inner_outline_gradient_scale)
	_set_paint(parameters, "outer_outline_1", s.outer_outline_1_color, s.outer_outline_1_opacity, s.outer_outline_1_gradient,
			s.outer_outline_1_gradient_angle, s.outer_outline_1_gradient_offset, s.outer_outline_1_gradient_scale)
	_set_paint(parameters, "outer_outline_2", s.outer_outline_2_color, s.outer_outline_2_opacity, s.outer_outline_2_gradient,
			s.outer_outline_2_gradient_angle, s.outer_outline_2_gradient_offset, s.outer_outline_2_gradient_scale)

	# Refresh the finish pass for in-place Gradient edits as well as uniform changes.
	var composite := _surface.render_pass(&"composite", COMPOSITE_SHADER, parameters, true)
	_surface.finish_update(composite, present)
