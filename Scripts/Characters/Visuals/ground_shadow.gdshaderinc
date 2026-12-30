// Player-local coordinates relative to the feet. Flatten depth onto the floor.
uniform vec2 cast_offset = vec2(0.0);
uniform float orb_light = 0.0;

float ground_shadow(vec2 p) {
	vec2 contact = p / vec2(35.0, 10.0);
	float base = 0.68 * exp(-dot(contact, contact));
	vec2 broad = (p - cast_offset) / vec2(43.0 + abs(cast_offset.x) * 0.42, 15.0);
	float shade = 0.46 * exp(-dot(broad, broad));
	return (base + shade * (1.0 - base)) * (1.0 - 0.92 * orb_light);
}
