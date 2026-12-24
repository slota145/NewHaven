// Washing on a line (HomeYard): hangs down from y = 0 and billows in the wind, the more the lower.
// COLOR.a = 1: takes the colour of the piece; 0: a peg. INSTANCE_CUSTOM = (colour, how stiffly frozen: 0..1).
shader_type spatial;
render_mode cull_back;

varying vec3 tint;
varying vec3 local;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	local = VERTEX;
	tint = COLOR.rgb * mix(vec3(1.0), INSTANCE_CUSTOM.rgb, step(0.5, COLOR.a));
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float low = max(-VERTEX.y, 0.0);
	float loose = step(0.5, COLOR.a) * (1.0 - INSTANCE_CUSTOM.a);
	// gusts go over the settlement, the cloth follows with small waves of its own
	float gust = 0.55 + 0.45 * sin(TIME * 0.5 + at.x * 0.05 + at.z * 0.03);
	float swing = (0.3 + 0.25 * sin(TIME * 1.9 + at.x * 0.5 + at.z * 0.5)) * gust;
	float wave = sin(TIME * 4.2 - low * 5.0 + VERTEX.x * 3.0 + at.x) * 0.07 * gust;
	VERTEX.z += loose * (low * swing + min(low, 0.5) * wave * 2.0);
	VERTEX.y += loose * low * swing * swing * 0.5;
}

void fragment() {
	float h = hash(floor(local * 22.0 + 0.01));
	ALBEDO = to_linear(tint * (0.94 + 0.09 * h));
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
