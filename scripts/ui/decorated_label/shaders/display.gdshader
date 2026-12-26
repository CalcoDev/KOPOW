shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform sampler2D decorated : filter_linear, repeat_disable;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 pixel = texture(decorated, UV);
	// The cached pass is premultiplied. Apply CanvasItem opacity to RGB too.
	COLOR = pixel * vec4(tint.rgb * tint.a, tint.a);
}
