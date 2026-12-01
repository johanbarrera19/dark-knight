shader_type canvas_item;

// Subtle wind on the cape and flag of the reference painting.  The masks are
// generated from the painting itself; everything outside them stays still.
uniform sampler2D cape_mask : filter_linear, repeat_disable;
uniform sampler2D flag_mask : filter_linear, repeat_disable;
uniform float time = 0.0;
uniform float cape_strength = 1.0;
uniform float flag_strength = 1.0;

void fragment() {
	vec2 uv = UV;
	float cape = texture(cape_mask, uv).r;
	float flag = texture(flag_mask, uv).r;

	float s1 = sin(uv.y * 20.0 + time * 1.10 + uv.x * 6.0);
	float s2 = sin(uv.y * 8.0 - time * 0.65 + uv.x * 4.0);
	float s3 = sin(uv.x * 14.0 + time * 0.80 + uv.y * 3.0);

	// The cloth is pinned at the shoulder and free at the left/bottom edge.
	vec2 anchor = vec2(0.30, 0.31);
	float weld = smoothstep(0.02, 0.55, length((uv - anchor) * vec2(1.0, 1.4)));
	float free_edge = smoothstep(0.42, 0.16, uv.x);
	float bottom_guard = smoothstep(0.90, 0.76, uv.y);
	float cape_weight = cape * weld * free_edge * bottom_guard;

	vec2 cape_offset = vec2(
		0.0022 * s1 + 0.0016 * s2,
		0.0010 * s3
	);

	// The banner hangs from its top edge; the wave grows towards the bottom.
	float flag_weight = flag * smoothstep(0.12, 0.36, uv.y);
	float flag_wave = sin(uv.y * 52.0 + time * 2.15 + uv.x * 9.0) * 0.0014
		+ sin(uv.y * 26.0 - time * 1.35) * 0.0009;
	vec2 flag_offset = vec2(flag_wave, 0.0003 * sin(uv.y * 34.0 + time * 1.7));

	vec2 offset = cape_offset * cape_weight * cape_strength
		+ flag_offset * flag_weight * flag_strength;
	vec2 warped = clamp(uv + offset, vec2(0.0), vec2(1.0));
	COLOR = texture(TEXTURE, warped);
}
