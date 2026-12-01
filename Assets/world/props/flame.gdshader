shader_type canvas_item;
render_mode unshaded;

uniform float seed = 0.0;

void fragment() {
	vec2 p = (floor(UV * vec2(15.0, 19.0)) + 0.5) / vec2(15.0, 19.0);
	float t = floor(TIME * 12.0) * 0.31 + seed;
	float y = 1.0 - p.y;
	float offset = (sin(t + y * 8.0) * 0.09 + sin(t * 1.8 - y * 11.0) * 0.054) * y;
	float outline = abs(p.x - 0.5 + offset) + y * y * 0.5;
	float tongue = 0.25 + 0.055 * sin(t + y * 11.0);
	vec4 fire = vec4(0.7, 0.11, 0.035, step(outline, tongue) * step(0.10, y));
	if (outline < tongue * 0.7 && y > 0.13) {
		fire = vec4(1.0, 0.43, 0.11, 0.96);
	}
	if (outline < tongue * 0.43 && y > 0.14) {
		fire = vec4(1.0, 0.83, 0.42, 0.99);
	}
	if (y < 0.12 && abs(p.x - 0.5) < 0.35) {
		fire = vec4(0.23 + 0.11 * sin(p.x * 41.0), 0.09, 0.055, 1.0);
	}
	COLOR *= fire;
}
