shader_type canvas_item;
render_mode unshaded;

uniform float age = 0.0;
uniform vec2 seal = vec2(0.5, 0.1);
uniform vec4 seal_color : source_color = vec4(0.5, 0.8, 0.9, 1.0);
uniform float attention = 0.0;
uniform float edge_feather = 0.0;
uniform bool ambient_only = false;

float hash(vec2 point) {
	return fract(sin(dot(point, vec2(127.1, 311.7))) * 43758.5453);
}

float mist(vec2 point) {
	vec2 cell = floor(point);
	vec2 t = fract(point);
	t = t * t * (3.0 - 2.0 * t);
	return mix(mix(hash(cell), hash(cell + vec2(1, 0)), t.x),
		mix(hash(cell + vec2(0, 1)), hash(cell + vec2(1, 1)), t.x), t.y);
}

void fragment() {
	vec3 art = texture(TEXTURE, UV).rgb;
	if (ambient_only) {
		vec2 spread = vec2(0.022, 0.017);
		vec3 softened = art * 0.28;
		softened += texture(TEXTURE, UV - spread).rgb * 0.18;
		softened += texture(TEXTURE, UV + spread).rgb * 0.18;
		softened += texture(TEXTURE, UV + vec2(spread.x, -spread.y)).rgb * 0.18;
		softened += texture(TEXTURE, UV + vec2(-spread.x, spread.y)).rgb * 0.18;
		COLOR = vec4(softened * vec3(0.30, 0.21, 0.26), COLOR.a);
	} else {
		float near_fog = mist(UV * vec2(8.0, 35.0) + vec2(age * 0.23, age * 0.05));
		float far_fog = mist(UV * vec2(17.0, 43.0) - vec2(age * 0.07, 0.0));
		float fog = smoothstep(0.38, 0.93, near_fog * 0.72 + far_fog * 0.28);
		float warm = max(art.r - art.b * 1.12, 0.0) * smoothstep(0.28, 0.67, art.r);
		float fire_band = smoothstep(0.38, 0.46, UV.y) * (1.0 - smoothstep(0.72, 0.78, UV.y));
		float flicker = mist(UV * vec2(65.0, 96.0) + vec2(0.0, age * 3.2));
		float fissures = warm * fire_band * (0.12 + 0.30 * flicker);
		vec2 delta = (UV - seal) * vec2(1.4, 1.0);
		float light = exp(-20.0 * length(delta)) * attention * (0.55 + 0.45 * sin(age * 5.0));
		float corners = smoothstep(0.34, 0.72, length(UV - 0.5));
		vec3 shown = art * (0.83 - corners * 0.17) * (0.94 + near_fog * 0.12);
		shown += vec3(0.12, 0.16, 0.20) * fog * (0.39 + 0.15 * sin(UV.y * 37.0));
		shown += vec3(1.0, 0.33, 0.10) * fissures + seal_color.rgb * light * 0.38;
		float edge = min(UV.x, 1.0 - UV.x);
		float opacity = edge_feather > 0.0 ? smoothstep(0.0, edge_feather, edge) : 1.0;
		COLOR = vec4(shown, COLOR.a * opacity);
	}
}
