float glyph_distance(sampler2D field, vec2 uv) {
	vec2 bytes = texture(field, uv).rg * 255.0;
	return (bytes.x * 256.0 + bytes.y) * (384.0 / 65535.0) - 192.0;
}

float dilation(float alpha, float distance, float thickness, float softness) {
	float ramp = max(softness, 1.0);
	float solid = clamp((distance + thickness + 0.5) / ramp, 0.0, 1.0);
	return max(alpha, solid);
}

float erosion(float alpha, float distance, float thickness, float softness) {
	float ramp = max(softness, 1.0);
	float solid = clamp((distance - thickness + ramp - 0.5) / ramp, 0.0, 1.0);
	return min(alpha, solid);
}
