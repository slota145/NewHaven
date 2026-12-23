// The picture behind the main menu comes alive: the water ripples and glitters, the brig rolls on the waves,
// the lantern flickers. mask: red = water, green = the brig (tools/cut_interface.py).
shader_type canvas_item;

uniform sampler2D mask : filter_linear;
const vec2 SIZE = vec2(2576.0, 1152.0);
const float WATERLINE = 860.0;
const vec2 LANTERN = vec2(993.0, 750.0);

float dice(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * SIZE;
	vec4 m = texture(mask, UV);
	float t = TIME;
	// the higher above the water, the farther it swings; the reflection swings the other way
	float roll = sin(t * 0.75) * 0.011 + sin(t * 0.47 + 1.3) * 0.005;
	vec2 move = vec2((WATERLINE - p.y) * roll, sin(t * 0.6 + 0.8) * 2.2) * m.g;
	float deep = clamp((p.y - 340.0) / 800.0, 0.0, 1.0);
	float wave = sin(p.y * mix(0.32, 0.09, deep) - t * 1.6 + sin(p.x * 0.012 + t * 0.4) * 2.0);
	move.x += wave * mix(0.8, 3.4, deep) * m.r;
	move.y += sin(p.x * 0.03 + p.y * 0.06 + t * 1.1) * mix(0.3, 1.5, deep) * m.r;
	vec3 c = textureLod(TEXTURE, UV + move / SIZE, 0.0).rgb;
	// glints: small dashes that light up for a moment
	vec2 cell = floor(p / vec2(11.0, 3.0));
	float when = fract(dice(cell) + t * 0.11);
	float lit = step(0.99, dice(cell + 7.3)) * smoothstep(0.0, 0.08, when) * smoothstep(0.22, 0.1, when);
	c += vec3(1.0, 0.95, 0.8) * lit * smoothstep(0.85, 1.0, m.r) * 0.32;
	float glow = exp(-dot(p - LANTERN, p - LANTERN) / 2600.0) * (0.24 + 0.05 * sin(t * 5.3) + 0.04 * sin(t * 8.9 + 2.0));
	c += vec3(1.0, 0.65, 0.25) * glow;
	COLOR = vec4(c, 1.0);
}
