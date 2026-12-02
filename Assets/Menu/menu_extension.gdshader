shader_type canvas_item;
render_mode unshaded;

uniform vec4 art_rect;

void fragment() {
	vec2 p = (UV - art_rect.xy) / max(art_rect.zw, vec2(0.001));
	if (all(greaterThan(p, vec2(0.003))) && all(lessThan(p, vec2(0.997)))) {
		discard;
	}
	vec2 edge = clamp(p, 0.0, 1.0);
	vec2 outside = p - edge;
	float soften = smoothstep(0.0, 0.13, length(outside));
	vec2 reflected = edge - sign(outside) * min(abs(outside), vec2(0.025, 0.05));
	vec2 blur = vec2(0.006, 0.066) * soften;
	vec3 color = texture(TEXTURE, reflected).rgb * 0.4;
	color += texture(TEXTURE, clamp(reflected + blur, 0.0, 1.0)).rgb * 0.3;
	color += texture(TEXTURE, clamp(reflected - blur, 0.0, 1.0)).rgb * 0.3;
	COLOR = vec4(color * mix(vec3(1.0), vec3(0.45, 0.39, 0.53), soften), 1.0);
}
