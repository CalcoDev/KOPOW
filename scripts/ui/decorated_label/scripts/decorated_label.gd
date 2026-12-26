@tool
class_name DecoratedLabel
extends Control
## A shaped text mask with cached, resolution-independent layer effects.

const Surface = preload("render_surface.gd")
const SURFACE_SCENE = preload("../render_surface.tscn")
const TextEffects = preload("text_effects.gd")
const TextBake = preload("text_bake.gd")

@export_group("Text")
@export_multiline var text: String = "":
	set(value):
		if text != value:
			text = value
			_layout_changed()
@export var font: Font:
	set(value):
		if font != value:
			font = value
			_layout_changed()
@export_range(1, 256, 1, "or_greater", "suffix:px") var font_size: int = 32:
	set(value):
		if font_size != value:
			font_size = value
			_layout_changed()
@export var horizontal_alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT:
	set(value):
		if horizontal_alignment != value:
			horizontal_alignment = value
			_layout_changed()
@export var vertical_alignment: VerticalAlignment = VERTICAL_ALIGNMENT_TOP:
	set(value):
		if vertical_alignment != value:
			vertical_alignment = value
			_layout_changed()
@export var autowrap_mode: TextServer.AutowrapMode = TextServer.AUTOWRAP_OFF:
	set(value):
		if autowrap_mode != value:
			autowrap_mode = value
			_layout_changed()
@export_range(-16, 64, 1, "or_less", "or_greater", "suffix:px") var character_spacing: int = 0:
	set(value):
		if character_spacing != value:
			character_spacing = value
			_layout_changed()
@export_range(-16, 64, 1, "or_less", "or_greater", "suffix:px") var line_spacing: int = 3:
	set(value):
		if line_spacing != value:
			line_spacing = value
			_layout_changed()
@export_enum("1×:1", "2×:2", "4×:4") var raster_scale: int = 2:
	set(value):
		if raster_scale != value:
			raster_scale = value
			_layout_changed()
## Additional clearance for fonts with unusually large swashes or bearings.
@export_range(0, 128, 1, "or_greater", "suffix:px") var glyph_padding: int = 0:
	set(value):
		if glyph_padding != value:
			glyph_padding = value
			_queue_refresh()

@export_group("Decoration")
@export var style: DecoratedTextStyle:
	set(value):
		if style == value:
			return
		if style != null:
			style.changed.disconnect(_queue_refresh)
		style = value
		if style != null:
			style.changed.connect(_queue_refresh)
		_queue_refresh()

@export_group("Bake")
## Freeze the displayed text, effects and logical bounds to the saved snapshot.
@export var use_baked := false:
	set(value):
		use_baked = value
		_layout_changed()
@export var baked_snapshot: TextBake:
	set(value):
		baked_snapshot = value
		_layout_changed()
@export_tool_button("Bake current text", "Save") var _bake_button := _bake_from_inspector

var _default_style := DecoratedTextStyle.new()
var _surface: Surface
var _effects: TextEffects
var _watched_font: Font
var _layout_dirty := true
var _refresh_queued := false
var _natural_size := Vector2.ZERO
var _displayed_bake: TextBake
var _baking := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_surface = get_node_or_null("RenderSurface") as Surface
	if _surface == null:
		_surface = SURFACE_SCENE.instantiate() as Surface
		add_child(_surface, false, Node.INTERNAL_MODE_BACK)
	_effects = TextEffects.new(_surface)
	resized.connect(_layout_changed)
	visibility_changed.connect(_queue_refresh)
	_layout_changed()


func _enter_tree() -> void:
	_layout_changed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_LAYOUT_DIRECTION_CHANGED:
		_layout_changed()


func _get_minimum_size() -> Vector2:
	return _natural_size


## Call after making runtime changes to a Font which do not emit Resource.changed.
func refresh_text() -> void:
	_layout_changed()


## Render once, save a PNG and reusable snapshot, then switch to baked output.
## In game the default folder is under user:// so exports can write there.
func bake(folder: String = "") -> Error:
	if not is_inside_tree() or _surface == null or DisplayServer.get_name() == "headless":
		return ERR_UNAVAILABLE
	if _baking:
		return ERR_BUSY
	_baking = true
	await get_tree().process_frame
	if not is_inside_tree():
		_baking = false
		return ERR_UNAVAILABLE
	_layout_dirty = true
	_refresh(true)
	var error := ERR_INVALID_DATA
	if _surface.glyphs.text_bounds.has_area():
		await RenderingServer.frame_post_draw
		if is_inside_tree():
			var pixels := _surface.capture_pixels()
			if pixels != null and not pixels.is_empty():
				var snapshot := TextBake.new()
				snapshot.draw_rect = _surface.live_draw_rect
				snapshot.minimum_size = _natural_size
				var default_folder := TextBake.PROJECT_FOLDER if Engine.is_editor_hint() else TextBake.GAME_FOLDER
				error = snapshot.save_pixels(pixels, String(name), default_folder if folder.is_empty() else folder)
				if error == OK:
					baked_snapshot = snapshot
					use_baked = true
	_baking = false
	_queue_refresh()
	return error


## Load the .res snapshot saved by bake(), including snapshots from previous runs.
func load_bake(path: String) -> Error:
	if not ResourceLoader.exists(path):
		return ERR_FILE_NOT_FOUND
	var snapshot := ResourceLoader.load(path) as TextBake
	if snapshot == null or snapshot.texture == null:
		return ERR_INVALID_DATA
	baked_snapshot = snapshot
	use_baked = true
	return OK


func _bake_from_inspector() -> void:
	if not Engine.is_editor_hint():
		return
	var error := await bake()
	if error != OK:
		push_warning("Could not bake %s: %s" % [name, error_string(error)])
		return
	notify_property_list_changed()
	var editor := Engine.get_singleton("EditorInterface")
	editor.mark_scene_as_unsaved()
	editor.get_resource_filesystem().scan()


func _layout_changed() -> void:
	_layout_dirty = true
	_queue_refresh()


func _queue_refresh() -> void:
	if _refresh_queued or _baking or not is_inside_tree() or _effects == null:
		return
	if use_baked and _displayed_bake != null and _displayed_bake == baked_snapshot:
		return
	_refresh_queued = true
	_refresh.call_deferred()


func _reflow() -> void:
	var base_font := font if font != null else get_theme_font("font", "Label")
	if _watched_font != base_font:
		if _watched_font != null:
			_watched_font.changed.disconnect(_layout_changed)
		_watched_font = base_font
		_watched_font.changed.connect(_layout_changed)

	var glyphs := _surface.glyphs
	glyphs.layout_direction = Control.LAYOUT_DIRECTION_RTL if is_layout_rtl() else Control.LAYOUT_DIRECTION_LTR
	glyphs.horizontal_alignment = horizontal_alignment
	glyphs.vertical_alignment = vertical_alignment
	glyphs.autowrap_mode = autowrap_mode
	glyphs.set_raster_font(base_font, font_size, character_spacing)
	glyphs.add_theme_constant_override("line_spacing", line_spacing)
	glyphs.text = text
	glyphs.reflow(size)
	_natural_size = glyphs.natural_size
	update_minimum_size()


func _refresh(force_live: bool = false) -> void:
	_refresh_queued = false
	if not is_inside_tree() or (not force_live and _baking):
		return
	if not force_live and not is_visible_in_tree():
		return
	if not force_live and use_baked and baked_snapshot != null and baked_snapshot.texture != null:
		if _displayed_bake != baked_snapshot:
			_surface.show_baked(baked_snapshot.texture, baked_snapshot.draw_rect)
			_displayed_bake = baked_snapshot
			_natural_size = baked_snapshot.minimum_size
			update_minimum_size()
		return
	var keep_baked_visible := force_live and _displayed_bake != null
	if _displayed_bake != null:
		_displayed_bake = null
		_layout_dirty = true

	var layout_changed := _layout_dirty
	if layout_changed:
		_layout_dirty = false
		_reflow()
	if not _surface.glyphs.text_bounds.has_area():
		if not keep_baked_visible:
			_surface.clear_output()
		return

	var decoration := style if style != null else _default_style
	_effects.render(decoration, layout_changed, raster_scale, glyph_padding, not keep_baked_visible)
