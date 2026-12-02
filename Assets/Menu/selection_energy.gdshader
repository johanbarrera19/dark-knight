shader_type canvas_item;
render_mode blend_add, unshaded;

uniform sampler2D selection_mask : filter_linear, repeat_disable;
uniform float presence : hint_range(0.0, 1.0);
uniform float confirmation : hint_range(0.0, 1.0);
uniform float elapsed;

void fragment() {
	// R follows the engraved silhouette. G isolates the metal on both side ornaments.
	vec2 mask = texture(selection_mask, UV).rg;
	float pulse = 0.83 + 0.17 * sin(elapsed * 3.5);
	float wave = pow(0.5 + 0.5 * cos((abs(UV.x - 0.5) * 2.0 - elapsed * 0.38) * TAU), 4.0);
	float rim = pow(mask.r, 6.0);
	float halo = pow(mask.r, 2.2);
	float metal = mask.g * (0.62 + 0.30 * wave);
	float padding = smoothstep(0.0, 0.07, min(UV.y, 1.0 - UV.y));
	float energy = halo * (0.23 + 0.13 * wave) + rim * 0.39 + metal * 0.65;
	vec3 crimson = vec3(0.98, 0.038, 0.14);
	COLOR = vec4(crimson, min(1.0, energy * pulse * (1.0 + 0.32 * confirmation)) * presence * padding);
}
