shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 sample_step;
uniform float sigma_in_steps;
uniform int steps;

float coverage(vec2 uv) {
	if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) {
		return 0.0;
	}
	return texture(mask, uv).a;
}

void fragment() {
	float weight = 1.0;
	float decay = exp(-0.5 / (sigma_in_steps * sigma_in_steps));
	float ratio = decay;
	float sum = coverage(UV);
	float total_weight = 1.0;
	for (int i = 1; i <= steps; i++) {
		weight *= ratio;
		ratio *= decay * decay;
		vec2 offset = float(i) * sample_step;
		sum += weight * (coverage(UV + offset) + coverage(UV - offset));
		total_weight += 2.0 * weight;
	}
	COLOR = vec4(0.0, 0.0, 0.0, sum / total_weight);
}
