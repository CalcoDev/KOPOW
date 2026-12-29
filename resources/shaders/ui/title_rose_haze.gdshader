shader_type canvas_item;
render_mode unshaded;

float hash(vec2 p) {
	uvec2 cell = uvec2(ivec2(p));
	uint bits = cell.x * 1597334677u ^ cell.y * 3812015801u;
	bits = (bits ^ (bits >> 16u)) * 2146121005u;
	return float(bits & 16777215u) / 16777215.0;
}

float noise_at(vec2 p) {
	vec2 cell = floor(p);
	vec2 local = fract(p);
	vec2 weight = local * local * (3.0 - 2.0 * local);
	return mix(
		mix(hash(cell), hash(cell + vec2(1.0, 0.0)), weight.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), weight.x),
		weight.y
	);
}

void fragment() {
	vec2 center = (UV - vec2(0.5, 0.47)) * vec2(1.85, 1.0);
	vec2 pattern = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * center * 6.0;
	pattern += vec2(noise_at(pattern + vec2(6.6, 2.3)), noise_at(pattern + vec2(2.1, 8.7))) * 1.45;
	float grain = noise_at(pattern) * 0.48 + noise_at(pattern * 2.1) * 0.27
		+ noise_at(pattern * 4.3) * 0.16 + noise_at(pattern * 9.2) * 0.09;
	float haze_radius = length(center * vec2(0.72, 1.0));
	float veil = (1.0 - smoothstep(0.12, 0.5, haze_radius)) * smoothstep(0.23, 0.77, grain);
	float radius = length(center);
	float ring_radius = radius + 0.004 * sin(center.x * 26.0 + center.y * 19.0);
	float rings = (1.0 - smoothstep(0.001, 0.004, abs(ring_radius - 0.28)))
		+ (1.0 - smoothstep(0.001, 0.004, abs(ring_radius - 0.34)))
		+ (1.0 - smoothstep(0.001, 0.005, abs(ring_radius - 0.39)));
	float alpha = clamp(veil * 0.53 + rings * 0.105, 0.0, 1.0);
	vec3 rose = mix(vec3(0.94, 0.52, 0.48), vec3(0.78, 0.19, 0.24), smoothstep(0.4, 0.8, grain));
	COLOR = vec4(rose * COLOR.rgb, alpha * COLOR.a);
}
