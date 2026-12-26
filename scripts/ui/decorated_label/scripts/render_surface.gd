@tool
extends Control
## Owns the cached render targets, their dependencies, and the final output.

const GlyphLayout = preload("glyph_layout.gd")

class RenderPass:
	var viewport: SubViewport
	var material: ShaderMaterial
	var parameters: Dictionary = {}
	var changed := false

@onready var mask: SubViewport = $Mask
@onready var glyphs: GlyphLayout = $Mask/Glyphs
@onready var output: ColorRect = $Output

var extent := Vector2i.ZERO
var mask_changed := false
var live_draw_rect := Rect2()
var _passes: Dictionary[StringName, RenderPass] = {}
var _pass_order: Array[StringName] = []
var _previous_order: Array[StringName] = []


func _ready() -> void:
	# Display uniforms are per instance even for nodes created with new().
	output.material = output.material.duplicate()


func _enter_tree() -> void:
	_previous_order.clear()


func clear_output() -> void:
	output.hide()
	(output.material as ShaderMaterial).set_shader_parameter(&"decorated", null)
	_release_unused_passes([])
	_previous_order.clear()
	RenderingServer.viewport_set_parent_viewport(mask.get_viewport_rid(), get_viewport().get_viewport_rid())
	extent = Vector2i.ZERO
	mask.render_target_update_mode = SubViewport.UPDATE_DISABLED
	mask.size = Vector2i(2, 2)


func show_baked(texture: Texture2D, draw_rect: Rect2) -> void:
	clear_output()
	output.position = draw_rect.position
	output.size = draw_rect.size
	(output.material as ShaderMaterial).set_shader_parameter(&"decorated", texture)
	output.show()


func capture_pixels() -> Image:
	var composite := _passes.get(&"composite") as RenderPass
	return composite.viewport.get_texture().get_image() if composite != null else null


func update_mask(allocation: Rect2, raster_scale: float) -> void:
	mask_changed = true
	extent = Vector2i((allocation.size * raster_scale).ceil()).max(Vector2i(2, 2))
	mask.size = extent
	mask.oversampling_override = maxf(raster_scale, 1.0)
	mask.canvas_transform = Transform2D(0.0, Vector2.ONE * raster_scale, 0.0, -allocation.position * raster_scale)
	mask.render_target_update_mode = SubViewport.UPDATE_ONCE
	live_draw_rect = Rect2(allocation.position, Vector2(extent) / raster_scale)


func begin_update() -> void:
	mask_changed = false
	_pass_order.clear()


func finish_update(composite: RenderPass, present: bool) -> void:
	_order_viewports()
	_release_unused_passes(_pass_order)
	if not present:
		return
	output.position = live_draw_rect.position
	output.size = live_draw_rect.size
	(output.material as ShaderMaterial).set_shader_parameter(&"decorated", composite.viewport.get_texture())
	output.show()


func _new_viewport() -> SubViewport:
	var viewport := SubViewport.new()
	viewport.disable_3d = true
	viewport.transparent_bg = true
	viewport.use_hdr_2d = false
	viewport.gui_disable_input = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return viewport


func _new_material(shader: Shader) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func render_pass(key: StringName, shader: Shader, parameters: Dictionary, input_changed: bool) -> RenderPass:
	var pass_data := _passes.get(key) as RenderPass
	if pass_data == null:
		pass_data = RenderPass.new()
		pass_data.viewport = _new_viewport()
		pass_data.material = _new_material(shader)
		var quad := ColorRect.new()
		quad.material = pass_data.material
		quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pass_data.viewport.add_child(quad)
		quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(pass_data.viewport, false, Node.INTERNAL_MODE_BACK)
		_passes[key] = pass_data
		pass_data.changed = true
	else:
		pass_data.changed = input_changed or pass_data.parameters != parameters or pass_data.viewport.size != extent

	if pass_data.changed:
		pass_data.viewport.size = extent
		for uniform: StringName in parameters:
			pass_data.material.set_shader_parameter(uniform, parameters[uniform])
		pass_data.parameters = parameters
		pass_data.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_pass_order.append(key)
	return pass_data


func _release_unused_passes(used: Array[StringName]) -> void:
	for key: StringName in _passes.keys():
		if not used.has(key):
			var viewport := _passes[key].viewport
			remove_child(viewport)
			viewport.queue_free()
			_passes.erase(key)


func _order_viewports() -> void:
	if _previous_order == _pass_order:
		return
	# RenderingServer draws child viewports before their parents. Make the
	# mask and each intermediate precede their consumers in the same frame.
	var previous := mask.get_viewport_rid()
	for key in _pass_order:
		var rid := _passes[key].viewport.get_viewport_rid()
		RenderingServer.viewport_set_parent_viewport(previous, rid)
		previous = rid
	RenderingServer.viewport_set_parent_viewport(previous, get_viewport().get_viewport_rid())
	# 4.7 caches viewport order until the active list changes.
	RenderingServer.viewport_set_active(previous, false)
	RenderingServer.viewport_set_active(previous, true)
	_previous_order = _pass_order.duplicate()
