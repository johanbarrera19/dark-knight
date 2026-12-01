shader_type canvas_item;
render_mode unshaded;

uniform vec4 veil_tint : source_color = vec4(0.67, 0.39, 0.74, 1.0);

void fragment() {
	float thread = UV.x - 0.5 + sin(UV.y * 74.0 - TIME * 2.3) * 0.07;
	float core = exp(-abs(thread) * 18.0);
	float plume = pow(max(0.0, 1.0 - abs(UV.x * 2.0 - 1.0)), 3.0);
	float gust = 0.45 + 0.36 * sin(UV.y * 147.0 - TIME * 4.9 + UV.x * 21.0);
	float taper = smoothstep(0.01, 0.14, UV.y) * (1.0 - smoothstep(0.84, 1.0, UV.y));
	COLOR = vec4(veil_tint.rgb, (core * 0.37 + plume * gust * 0.26) * taper);
}
