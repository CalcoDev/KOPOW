shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "distance_mask.gdshaderinc"

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 shape;
uniform vec2 second_shape;

void fragment() {
	float alpha = texture(mask, UV).a;
	float distance = glyph_distance(field, UV);
	float spread_alpha = alpha;
	if (shape.x > 0.0) {
		spread_alpha = dilation(alpha, distance, shape.x, shape.y);
	}
	if (second_shape.x > 0.0) {
		spread_alpha = max(spread_alpha, dilation(alpha, distance, second_shape.x, second_shape.y));
	}
	COLOR = vec4(0.0, 0.0, 0.0, spread_alpha);
}
