shader_type canvas_item;
render_mode unshaded;

uniform vec4 spirit : source_color = vec4(0.69, 0.36, 1.0, 1.0);
uniform float charge = 0.0;
uniform float surge = 0.0;
uniform float clock = 0.0;

void fragment() {
	vec2 p = (floor(UV * vec2(60.0, 96.0)) + 0.5) / vec2(60.0, 96.0) - 0.5;
	p *= vec2(2.0, 2.0);
	float taper = mix(1.0, 0.14, smoothstep(0.3, 1.0, -p.y));
	float mask = (1.0 - smoothstep(taper - 0.09, taper, abs(p.x))) * smoothstep(-1.0, -0.92, p.y);
	float radius = length(p * vec2(1.0, 0.76));
	float angle = atan(p.y, p.x);
	float bands = sin(angle * 3.0 + radius * (15.0 + 7.0 * surge) + clock * 4.0
		+ 0.5 * sin(angle * 7.0 - clock * 2.0));
	float filament = pow(max(bands, 0.0), 3.0) * (0.52 + 0.48 * sin(radius * 33.0 - clock * 5.0));
	float center = exp(-radius * (6.0 - surge * 2.0));
	float force = 0.13 + 0.87 * charge;
	vec3 ink = vec3(0.045, 0.021, 0.061);
	vec3 chroma = spirit.rgb * force * (0.12 + 0.70 * filament + center * 1.3);
	COLOR = vec4(ink + chroma + vec3(center * surge * 0.48), mask * (0.7 + force * 0.3));
}
