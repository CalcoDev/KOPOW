shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D source_mask : filter_nearest, repeat_disable;
uniform sampler2D horizontal_distances : filter_nearest, repeat_disable;
uniform vec2 texel;
uniform int reach;
uniform bool vertical;

float coverage(vec2 uv) {
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return 0.0;
	}
	return texture(source_mask, uv).a;
}

vec2 row_distances(vec2 uv) {
	if (uv.y < 0.0 || uv.y >= 1.0) {
		return vec2(255.0, 0.0);
	}
	return round(texture(horizontal_distances, uv).rg * 255.0);
}

void fragment() {
	float alpha = coverage(UV);
	bool inside = alpha >= 0.5;
	if (!vertical) {
		// In each row, find the nearest inside and outside pixel centers.
		float opposite = 255.0;
		for (int i = 1; i <= reach; i++) {
			vec2 delta = vec2(float(i) * texel.x, 0.0);
			if ((coverage(UV - delta) >= 0.5) != inside ||
					(coverage(UV + delta) >= 0.5) != inside) {
				opposite = float(i);
				break;
			}
		}
		vec2 distances = inside ? vec2(0.0, opposite) : vec2(opposite, 0.0);
		COLOR = vec4(distances / 255.0, 0.0, 1.0);
	} else {
		// Minimize x² + y² over rows. The search stops once y alone
		// exceeds the best distance found so far.
		vec2 pair = row_distances(UV);
		float nearest = inside ? pair.y : pair.x;
		float squared = min(nearest * nearest, float(reach * reach));
		for (int i = 1; i <= reach; i++) {
			float dy = float(i);
			if (dy * dy >= squared) {
				break;
			}
			vec2 delta = vec2(0.0, dy * texel.y);
			vec2 before = row_distances(UV - delta);
			vec2 after = row_distances(UV + delta);
			float dx = inside ? min(before.y, after.y) : min(before.x, after.x);
			squared = min(squared, dx * dx + dy * dy);
		}
		float distance = (sqrt(squared) - 0.5) * (inside ? 1.0 : -1.0);
		if (alpha > 0.0 && alpha < 1.0) {
			distance = alpha - 0.5;
		}
		// Two bytes preserve fractional raster pixels in an LDR target.
		float encoded = (distance + 192.0) * (65535.0 / 384.0);
		float high_byte = floor(encoded / 256.0);
		COLOR = vec4(high_byte, encoded - high_byte * 256.0, 0.0, 255.0) / 255.0;
	}
}
