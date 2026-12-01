shader_type canvas_item;

uniform vec4 ambient : source_color = vec4(0.18, 0.22, 0.27, 1.0);
uniform vec4 highlights : source_color = vec4(0.92, 0.89, 0.88, 1.0);
uniform float ground_blend = 0.0;
uniform float edge_blend = 0.0;
uniform float top_blend = 0.0;
uniform float phase = 0.0;
uniform float sway = 0.0;
uniform bool hangs = false;

void vertex() {
	float tip = hangs ? UV.y : 1.0 - UV.y;
	VERTEX.x += tip * tip * sway * sin(TIME * 1.19 + phase + tip * 0.34);
}

void fragment() {
	float light = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));
	vec3 palette = mix(ambient.rgb, highlights.rgb, smoothstep(0.08, 0.7, light));
	vec3 color = mix(COLOR.rgb, COLOR.rgb * 0.82 + palette * light * 0.18, 0.78);
	float grounding = 1.0 - ground_blend * smoothstep(0.78, 0.995, UV.y);
	float side = 1.0 - edge_blend * (1.0 - smoothstep(0.0, 0.09, min(UV.x, 1.0 - UV.x)));
	float crest = 1.0 - top_blend * (1.0 - smoothstep(0.0, 0.12, UV.y));
	COLOR = vec4(color * mix(0.65, 1.0, grounding), COLOR.a * grounding * side * crest);
}
