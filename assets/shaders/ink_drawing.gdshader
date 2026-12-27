shader_type canvas_item;
render_mode unshaded;
// Turns the picture of a building or a ship (assets/ui/icons) into a drawing: brown outlines and pale watercolour.

float grey(vec4 c) {
	return mix(1.0, dot(c.rgb, vec3(0.3, 0.55, 0.15)), c.a);
}

void fragment() {
	// about a pixel of the screen
	vec2 e = max(fwidth(UV) * 1.0, TEXTURE_PIXEL_SIZE);
	vec4 c = texture(TEXTURE, UV) * 0.4;
	vec4 l = texture(TEXTURE, UV - vec2(e.x, 0.0));
	vec4 r = texture(TEXTURE, UV + vec2(e.x, 0.0));
	vec4 u = texture(TEXTURE, UV - vec2(0.0, e.y));
	vec4 d = texture(TEXTURE, UV + vec2(0.0, e.y));
	c += (l + r + u + d) * 0.15;
	float full = max(max(l.a, r.a), max(u.a, d.a));
	float rim = full - min(min(l.a, r.a), min(u.a, d.a));
	float edge = abs(grey(l) - grey(r)) + abs(grey(u) - grey(d));
	float ink = clamp(max(rim * 0.9, smoothstep(0.16, 0.6, edge) * 0.45), 0.0, 1.0);
	vec3 colour = c.rgb / max(c.a, 0.01);
	float g = dot(colour, vec3(0.3, 0.55, 0.15));
	colour = mix(vec3(g), colour, 0.8);
	colour = mix(vec3(0.97, 0.91, 0.79), sqrt(colour) * vec3(1.03, 0.98, 0.88), 0.72);
	COLOR = vec4(mix(colour, vec3(0.27, 0.16, 0.09), ink), max(c.a, rim * full)) * COLOR;
}
