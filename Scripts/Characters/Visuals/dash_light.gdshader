shader_type canvas_item;
render_mode unshaded, blend_add;

uniform vec2 center = vec2(0.5);

void fragment() {
	vec2 offset = (SCREEN_UV - center) / SCREEN_PIXEL_SIZE * SCREEN_PIXEL_SIZE.y;
	float r2 = dot(offset, offset);
	float glow = 0.035 + 0.13 * exp(-9.0 * r2) + 0.31 * exp(-175.0 * r2);
	COLOR = vec4(vec3(0.52, 0.96, 0.91) * glow, COLOR.a);
}
