shader_type canvas_item;
render_mode unshaded;

// Positions in the Control's local pixels. Reverse them to fade toward the top.
uniform float fade_start = 0.0;
uniform float fade_end = 100.0;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
}

void fragment() {
	float span = fade_end - fade_start;
	float progress = span == 0.0 ? step(fade_start, local_y) : (local_y - fade_start) / span;
	COLOR.a *= 1.0 - smoothstep(0.0, 1.0, progress);
}
