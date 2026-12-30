shader_type canvas_item;
render_mode unshaded, blend_add;
#include "ground_shadow.gdshaderinc"

uniform vec2 center = vec2(0.5);
uniform vec2 feet_uv;
uniform vec2 local_per_uv;

void fragment() {
	vec2 offset = (SCREEN_UV - center) / SCREEN_PIXEL_SIZE * SCREEN_PIXEL_SIZE.y;
	float r2 = dot(offset, offset);
	float glow = 0.035 + 0.13 * exp(-9.0 * r2) + 0.31 * exp(-175.0 * r2);
	vec2 floor_pos = (SCREEN_UV - feet_uv) * local_per_uv;
	if (abs(floor_pos.y) < 64.0 && abs(floor_pos.x) < 160.0) {
		glow *= 1.0 - ground_shadow(floor_pos);
	}
	COLOR = vec4(vec3(0.52, 0.96, 0.91) * glow, COLOR.a);
}
