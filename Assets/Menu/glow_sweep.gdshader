shader_type canvas_item;
render_mode blend_add;

// Additive light for the ornamental button glow.  The texture only contains
// the energy that follows the silver frame, the lettering and the two gems;
// this shader adds a slow band of light travelling along the ornament.
uniform float time = 0.0;
uniform float sweep_strength = 0.55;

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float phase = fract(time * 0.10);
	float distance_to_band = abs(UV.x - phase);
	distance_to_band = min(distance_to_band, 1.0 - distance_to_band);
	float band = exp(-distance_to_band * distance_to_band * 150.0);
	float gain = 0.82 + sweep_strength * band;
	COLOR = vec4(tex.rgb * gain, tex.a * (0.88 + 0.12 * band));
}
