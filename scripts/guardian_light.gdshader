shader_type canvas_item;
render_mode unshaded;

uniform vec4 edge_light : source_color;
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 ink = texture(TEXTURE, UV);
	float upper = texture(TEXTURE, UV - vec2(0.0, TEXTURE_PIXEL_SIZE.y * 1.5)).a;
	float side = texture(TEXTURE, UV - vec2(TEXTURE_PIXEL_SIZE.x, 0.0)).a;
	float rim = ink.a * (1.0 - min(upper, side));
	vec3 detail = pow(ink.rgb, vec3(0.86));
	COLOR = vec4(detail * tint.rgb + edge_light.rgb * rim * 0.34, ink.a * tint.a);
}
