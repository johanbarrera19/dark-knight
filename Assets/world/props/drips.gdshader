shader_type canvas_item;

uniform float phase = 0.0;
uniform sampler2D wall_mask : filter_nearest, repeat_disable;
uniform vec2 wall_uv_origin = vec2(0.0);
uniform vec2 wall_uv_span = vec2(1.0);

void fragment() {
	float x = floor(UV.x * 8.0);
	float strip = step(0.60, fract(sin(x * 43.5 + phase) * 7.713));
	float motion = smoothstep(0.69, 1.0, sin(UV.y * 25.0 - TIME * 4.5 + x));
	float falloff = 1.0 - smoothstep(0.42, 1.0, UV.y);
	float wall = smoothstep(0.28, 0.84, texture(wall_mask, wall_uv_origin + UV * wall_uv_span).a);
	float entry = smoothstep(0.0, 0.11, UV.y);
	COLOR = vec4(0.33 + motion * 0.14, 0.053 + motion * 0.02, 0.09,
		strip * falloff * (0.32 + motion * 0.36) * wall * entry);
}
