@tool
extends Label
## Measures the text block and baseline while Label draws the shaped glyphs.

var natural_size := Vector2.ZERO
var text_bounds := Rect2()
var last_baseline := 0.0


func set_raster_font(base_font: Font, point_size: int, character_spacing: int) -> void:
	var layout_font := base_font
	if character_spacing != 0:
		var variant := FontVariation.new()
		variant.base_font = base_font
		variant.spacing_glyph = base_font.get_spacing(TextServer.SPACING_GLYPH) + character_spacing
		for spacing in [TextServer.SPACING_SPACE, TextServer.SPACING_TOP, TextServer.SPACING_BOTTOM]:
			variant.set_spacing(spacing, base_font.get_spacing(spacing))
		layout_font = variant
	add_theme_font_override("font", layout_font)
	add_theme_font_size_override("font_size", maxi(point_size, 1))


func reflow(available: Vector2) -> void:
	if text.strip_edges().is_empty():
		natural_size = Vector2.ZERO
		text_bounds = Rect2()
		return
	var point_size := get_theme_font_size("font_size")
	var layout_font := get_theme_font("font")
	var rtl := is_layout_rtl()
	var line_spacing := get_theme_constant("line_spacing")
	var wrapping := autowrap_mode != TextServer.AUTOWRAP_OFF
	var width := maxf(available.x, 1.0)
	var measured_lines: Array[Vector2] = []
	var baselines: Array[float] = []
	var text_size := Vector2.ZERO
	var break_flags := autowrap_trim_flags | TextServer.BREAK_MANDATORY
	match autowrap_mode:
		TextServer.AUTOWRAP_ARBITRARY:
			break_flags |= TextServer.BREAK_GRAPHEME_BOUND
		TextServer.AUTOWRAP_WORD:
			break_flags |= TextServer.BREAK_WORD_BOUND
		TextServer.AUTOWRAP_WORD_SMART:
			break_flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE

	# Measure shaped line advances and baselines without reading back the mask.
	# Label remains responsible for rendering, including fallback fonts and bidi.
	var text_server := TextServerManager.get_primary_interface()
	for row in text.split("\n"):
		var paragraph := TextParagraph.new()
		paragraph.break_flags = break_flags
		paragraph.width = floorf(width) if wrapping else -1.0
		paragraph.add_string(row + "\u200b", layout_font, point_size)
		for index in paragraph.get_line_count():
			var line_size := paragraph.get_line_size(index)
			var line_height := maxf(line_size.y, layout_font.get_height(point_size))
			var line_width := line_size.x
			if horizontal_alignment == HORIZONTAL_ALIGNMENT_FILL and wrapping:
				var rid := paragraph.get_line_rid(index)
				if index < paragraph.get_line_count() - 1:
					line_width = text_server.shaped_text_fit_to_width(rid, floorf(width), justification_flags)
				elif text_server.shaped_text_get_inferred_direction(rid) == TextServer.DIRECTION_RTL:
					# Label right-aligns the final RTL line in a filled paragraph.
					line_width = -line_width
			measured_lines.append(Vector2(line_width, line_height))
			baselines.append(paragraph.get_line_ascent(index) + (line_height - line_size.y) * 0.5)
			text_size.x = maxf(text_size.x, absf(line_width))
			text_size.y += line_height + line_spacing
	text_size.y = maxf(text_size.y - line_spacing, 1.0)

	natural_size = Vector2(1.0 if wrapping else ceilf(text_size.x), ceilf(text_size.y))
	var layout_size := available.max(natural_size).max(Vector2.ONE)
	var y := 0.0
	if vertical_alignment == VERTICAL_ALIGNMENT_CENTER:
		y = floorf((layout_size.y - text_size.y) * 0.5)
	elif vertical_alignment == VERTICAL_ALIGNMENT_BOTTOM:
		y = floorf(layout_size.y - text_size.y)
	var row_gap := float(line_spacing)
	if vertical_alignment == VERTICAL_ALIGNMENT_FILL and measured_lines.size() > 1:
		row_gap += floorf((layout_size.y - text_size.y) / (measured_lines.size() - 1))

	text_bounds = Rect2()
	last_baseline = y
	for index in measured_lines.size():
		var line := measured_lines[index]
		var line_width := absf(line.x)
		var x := 0.0
		if horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			x = floorf((layout_size.x - line_width) * 0.5)
		elif (horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and not rtl) or (
				horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and rtl) or line.x < 0.0:
			x = floorf(layout_size.x - line_width)
		if line_width > 0.0:
			var line_bounds := Rect2(Vector2(x, y), Vector2(line_width, line.y))
			text_bounds = text_bounds.merge(line_bounds) if text_bounds.has_area() else line_bounds
		last_baseline = y + baselines[index]
		y += line.y + row_gap


	custom_maximum_size = Vector2(layout_size.x, -1.0) if wrapping else Vector2(-1.0, -1.0)
	size = layout_size
