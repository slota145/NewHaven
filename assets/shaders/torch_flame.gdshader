// The flames of all torches of a castle in one mesh. COLOR.a = number of the torch / 255, UV.y = how far up in the flame,
// UV2 = the middle of the torch (x, z); NORMAL.x is a number of its own for every flame.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float burns[128];

varying float there;

void vertex() {
	float number = round(COLOR.a * 255.0);
	there = burns[int(number)];
	float s = number * 2.7 + NORMAL.x * 1.9;
	float h = UV.y;
	float up = 0.84 + 0.13 * sin(TIME * 9.0 + s) + 0.09 * sin(TIME * 15.7 + s * 2.3);
	float foot = UV.x;
	VERTEX.y = foot + (VERTEX.y - foot) * mix(0.05, up, there);
	VERTEX.xz = UV2 + (VERTEX.xz - UV2) * mix(0.1, 1.0, there);
	VERTEX.x += h * h * there * (0.05 * sin(TIME * 6.3 + s) + 0.03 * sin(TIME * 11.0 + s * 1.7));
	VERTEX.z += h * h * there * (0.05 * cos(TIME * 5.1 + s * 1.3));
}

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void fragment() {
	if (there < 0.03) {
		discard;
	}
	ALBEDO = to_linear(COLOR.rgb);
}
