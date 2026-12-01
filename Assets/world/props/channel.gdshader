shader_type canvas_item;

uniform float span = 144.0;

void fragment() {
	float x = floor(UV.x * span * 0.5) * 0.11;
	float y = floor(UV.y * 28.0) / 28.0;
	float time = floor(TIME * 16.0) / 16.0;
	float distance_to_bank = min(UV.x, 1.0 - UV.x) * span;
	y -= 0.053 + 0.035 * sin(x * 1.75 - time * 3.2) + 0.013 * sin(x * 3.8 + time * 1.6);
	float current = sin(x * 1.1 - time * 2.4 + y * 19.0) * 0.6 + sin(x * 0.55 + y * 28.0) * 0.4;
	vec3 color = mix(vec3(0.45, 0.082, 0.12), vec3(0.10, 0.022, 0.054), smoothstep(0.0, 0.88, y));
	color += vec3(0.21, 0.044, 0.037) * smoothstep(0.56, 1.0, current) * (1.0 - clamp(y, 0.0, 1.0));
	color *= mix(0.45, 1.0, smoothstep(0.0, 24.0, distance_to_bank));
	COLOR = vec4(color, step(0.0, y) * smoothstep(0.0, 7.0, distance_to_bank) *
		(1.0 - smoothstep(0.56, 0.96, y)));
}
