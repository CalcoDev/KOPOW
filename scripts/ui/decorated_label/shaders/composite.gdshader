shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "distance_mask.gdshaderinc"

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D field : filter_linear, repeat_disable;
uniform vec2 raster_size;
uniform vec4 text_bounds;

uniform vec4 face_color : source_color;
uniform sampler2D face_gradient : source_color, filter_linear, repeat_disable;
uniform vec4 face_gradient_mapping;
uniform vec4 inner_outline_color : source_color;
uniform sampler2D inner_outline_gradient : source_color, filter_linear, repeat_disable;
uniform vec4 inner_outline_gradient_mapping;
uniform vec4 outer_outline_1_color : source_color;
uniform sampler2D outer_outline_1_gradient : source_color, filter_linear, repeat_disable;
uniform vec4 outer_outline_1_gradient_mapping;
uniform vec4 outer_outline_2_color : source_color;
uniform sampler2D outer_outline_2_gradient : source_color, filter_linear, repeat_disable;
uniform vec4 outer_outline_2_gradient_mapping;

uniform vec2 inner_outline_shape;
uniform vec2 outer_outline_1_shape;
uniform vec2 outer_outline_2_shape;

uniform sampler2D drop_shadow_mask : filter_linear, repeat_disable;
uniform vec4 drop_shadow_color : source_color;
uniform vec2 drop_shadow_offset;
uniform vec4 flare_color : source_color;
uniform vec2 flare_center;
uniform vec2 flare_half_size;
uniform float flare_falloff;

uniform sampler2D directional_glow_mask : filter_linear, repeat_disable;
uniform vec4 directional_glow_color : source_color;
uniform vec2 directional_glow_offset;
uniform sampler2D outer_glow_mask : filter_linear, repeat_disable;
uniform vec4 outer_glow_color : source_color;
uniform float outer_glow_falloff;

uniform sampler2D inner_glow_mask : filter_linear, repeat_disable;
uniform vec4 inner_glow_color : source_color;
uniform float inner_glow_falloff;
uniform sampler2D inner_shadow_mask : filter_linear, repeat_disable;
uniform vec4 inner_shadow_color : source_color;
uniform float inner_shadow_falloff;
uniform vec2 inner_shadow_offset;
uniform vec4 bevel_highlight : source_color;
uniform vec4 bevel_shadow : source_color;
uniform vec2 bevel_light_offset;
uniform vec2 bevel_shape;

vec4 premultiply(vec4 color, float coverage) {
	float alpha = clamp(color.a * coverage, 0.0, 1.0);
	return vec4(color.rgb * alpha, alpha);
}

vec4 over(vec4 below, vec4 above) {
	return above + below * (1.0 - above.a);
}

float coverage_at(sampler2D source, vec2 uv) {
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return 0.0;
	}
	return texture(source, uv).a;
}

vec4 paint(vec4 color, sampler2D gradient, vec4 mapping, vec2 position) {
	if (mapping.w > 0.0) {
		float span = max(dot(abs(mapping.xy), text_bounds.zw), 1.0);
		float t = clamp(0.5 + dot(position, mapping.xy) / span / mapping.w + mapping.z, 0.0, 1.0);
		vec4 ramp = texture(gradient, vec2(t, 0.5));
		return vec4(ramp.rgb, ramp.a * color.a);
	}
	return color;
}

float bevel_height(vec2 uv) {
	return smoothstep(0.0, bevel_shape.x, glyph_distance(field, uv));
}

void fragment() {
	vec2 pixel = UV * raster_size;
	vec2 position = pixel - (text_bounds.xy + 0.5 * text_bounds.zw);
	float alpha = texture(mask, UV).a;
	vec4 result = vec4(0.0);

	if (drop_shadow_color.a > 0.0) {
		result = premultiply(drop_shadow_color, coverage_at(drop_shadow_mask, UV - drop_shadow_offset));
	}
	if (flare_color.a > 0.0) {
		float radius = length((pixel - flare_center) / flare_half_size);
		float flare = pow(max(1.0 - radius * radius, 0.0), flare_falloff);
		result = over(result, premultiply(flare_color, flare));
	}
	if (directional_glow_color.a > 0.0) {
		float glow = coverage_at(directional_glow_mask, UV - directional_glow_offset);
		result = over(result, premultiply(directional_glow_color, glow));
	}
	if (outer_glow_color.a > 0.0) {
		float glow = coverage_at(outer_glow_mask, UV);
		result = over(result, premultiply(outer_glow_color, pow(glow, outer_glow_falloff)));
	}

	float distance = 0.0;
	if (inner_outline_shape.x > 0.0 || outer_outline_1_shape.x > 0.0 ||
			outer_outline_2_shape.x > 0.0) {
		distance = glyph_distance(field, UV);
	}
	float first = alpha;
	if (outer_outline_1_shape.x > 0.0) {
		first = dilation(alpha, distance, outer_outline_1_shape.x, outer_outline_1_shape.y);
	}
	vec4 glyph = vec4(0.0);
	if (outer_outline_2_shape.x > 0.0) {
		float second = dilation(alpha, distance, outer_outline_2_shape.x, outer_outline_2_shape.y);
		vec4 color = paint(outer_outline_2_color, outer_outline_2_gradient, outer_outline_2_gradient_mapping, position);
		glyph += premultiply(color, max(second - first, 0.0));
	}
	if (outer_outline_1_shape.x > 0.0) {
		vec4 color = paint(outer_outline_1_color, outer_outline_1_gradient, outer_outline_1_gradient_mapping, position);
		glyph += premultiply(color, first - alpha);
	}

	if (alpha > 0.0) {
		vec4 interior = premultiply(paint(face_color, face_gradient, face_gradient_mapping, position), 1.0);
		if (inner_outline_shape.x > 0.0) {
			float stroke = (alpha - erosion(alpha, distance, inner_outline_shape.x, inner_outline_shape.y)) / alpha;
			vec4 color = paint(inner_outline_color, inner_outline_gradient, inner_outline_gradient_mapping, position);
			interior = over(interior, premultiply(color, stroke));
		}
		if (inner_glow_color.a > 0.0) {
			float glow = 1.0 - coverage_at(inner_glow_mask, UV);
			interior = over(interior, premultiply(inner_glow_color, pow(glow, inner_glow_falloff)));
		}
		if (inner_shadow_color.a > 0.0) {
			float shadow = 1.0 - coverage_at(inner_shadow_mask, UV - inner_shadow_offset);
			interior = over(interior, premultiply(inner_shadow_color, pow(shadow, inner_shadow_falloff)));
		}
		if (bevel_shape.x > 0.0) {
			float slope = bevel_height(UV - bevel_light_offset) - bevel_height(UV + bevel_light_offset);
			slope *= -bevel_shape.y;
			vec4 color = slope >= 0.0 ? bevel_highlight : bevel_shadow;
			interior = over(interior, premultiply(color, abs(slope)));
		}
		// Stroke rings and the glyph are disjoint subpixel areas.
		// Resolve their coverages together before blending them over the halos.
		glyph += interior * alpha;
	}
	COLOR = over(result, glyph);
}
