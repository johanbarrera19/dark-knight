shader_type canvas_item;

varying vec4 vertex_tint;

void vertex() {
	vertex_tint = COLOR;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float lightness = max(max(art.r, art.g), art.b);
	vec3 embers = mix(vec3(0.10, 0.007, 0.012), vec3(0.94, 0.075, 0.09), smoothstep(0.05, 0.83, lightness));
	embers = mix(embers, vec3(1.0, 0.60, 0.46), smoothstep(0.84, 1.0, lightness));
	COLOR = vec4(embers, art.a * vertex_tint.a);
}
