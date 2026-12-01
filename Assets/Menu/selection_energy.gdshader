shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float presence : hint_range(0.0, 1.0);
uniform float confirmation : hint_range(0.0, 1.0);
uniform float elapsed;

// The geometry matches the shared 147 × 28 engraved plate.
vec2 segment(vec2 p, vec2 a, vec2 b) {
	vec2 edge = b - a;
	float t = clamp(dot(p - a, edge) / dot(edge, edge), 0.0, 1.0);
	return vec2(length(p - a - t * edge), t);
}

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(147.0, 28.0);
	vec2 q = abs(p);
	vec2 rail = segment(q, vec2(0.0, 10.45), vec2(61.5, 10.45));
	vec2 bevel = segment(q, vec2(61.5, 10.45), vec2(69.0, 0.0));
	float distance_to_rim = min(rail.x, bevel.x);
	float u = (rail.x < bevel.x ? rail.y * 61.5 : 61.5 + bevel.y * 12.86) / 297.44;
	u = p.x < 0.0 ? -u : u;
	u = p.y > 0.0 ? 0.5 - u : u;

	float phase = fract(u - elapsed * 0.27);
	float wake = pow(1.0 - fract(phase * 2.0), 5.0);
	float glint = pow(0.5 + 0.5 * cos(phase * 12.56637), 24.0);
	float pulse = 0.78 + 0.22 * sin(elapsed * 3.3 + u * 12.56637);
	float chroma = 0.5 + 0.5 * sin(elapsed * 1.5 + u * 6.28318);
	vec3 violet = mix(vec3(0.39, 0.19, 0.69), vec3(0.69, 0.16, 0.31), chroma);
	vec3 gold = vec3(0.98, 0.65, 0.32);
	vec3 white = vec3(1.0, 0.93, 0.84);

	float rim = exp(-distance_to_rim * distance_to_rim * 3.8);
	float halo = exp(-distance_to_rim * (0.79 - confirmation * 0.27));
	float turbulence = sin(p.x * 0.38 + elapsed * 3.4 + sin(p.x * 0.091 - elapsed * 2.1));
	float smoke = smoothstep(-0.25, 1.0, turbulence)
		* exp(-abs(distance_to_rim - 1.5 - 0.75 * turbulence) * 0.72);
	float tips = exp(-length(vec2(q.x - 65.0, p.y) * vec2(0.22, 0.65)));
	float ring = exp(-abs(distance_to_rim - (1.0 - confirmation) * 4.0) * 2.5) * confirmation;

	vec3 light = violet * (halo * (0.39 + wake * 0.27) + smoke * 0.19) * pulse;
	light += rim * (violet * 0.34 + mix(gold, white, glint) * (wake * 0.73 + glint * 0.37));
	light += gold * tips * (0.15 + 0.58 * pow(0.5 + 0.5 * sin(elapsed * 5.0), 5.0));
	light += mix(violet, gold, 0.55) * ring * 0.52;

	// One deterministic population per row. Particles emerge at the rail and
	// drift through the padding so the effect stays clear of the adjacent buttons.
	float band = floor((p.x + 64.0) / 9.0);
	float lifetime = fract(elapsed * 0.73 + hash(band + sign(p.y) * 17.0));
	vec2 spark = vec2(band * 9.0 - 60.0 + hash(band + 4.0) * 3.0
		+ lifetime * 2.0, sign(p.y) * (9.2 + lifetime * (3.2 + confirmation)));
	vec2 offset = abs(p - spark);
	float mote = exp(-dot(offset, offset * vec2(1.6, 4.8)))
		* sin(lifetime * 3.14159) * step(abs(spark.x), 62.0);
	light += mix(gold, white, hash(band)) * mote * (0.70 + confirmation * 0.32);

	float envelope = smoothstep(0.0, 1.2, 14.0 - q.y)
		* smoothstep(0.0, 1.8, 73.5 - q.x);
	COLOR = vec4(light, envelope * presence * (0.86 + confirmation * 0.32));
}
