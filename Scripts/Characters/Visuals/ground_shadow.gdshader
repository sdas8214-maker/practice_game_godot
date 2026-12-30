shader_type canvas_item;
render_mode unshaded;
#include "ground_shadow.gdshaderinc"

varying vec2 local_offset;

void vertex() {
	local_offset = VERTEX;
}

void fragment() {
	COLOR = vec4(0.012, 0.009, 0.025, ground_shadow(local_offset));
}
