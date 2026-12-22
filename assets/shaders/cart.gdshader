// A horse with a cart, one mesh in a MultiMesh. COLOR.rgb = colour; COLOR.a = how the part moves:
//   1 not, 0.75 the horse's coat (tinted for each horse), 0.5 a leg (coat too, swings at the hip), 0.25 a wheel.
// INSTANCE_CUSTOM = (metres driven, coat number 0..3, 0, 0)
shader_type spatial;
render_mode cull_back;

const vec3 COATS[4] = { vec3(0.45, 0.28, 0.16), vec3(0.28, 0.18, 0.12), vec3(0.72, 0.52, 0.32), vec3(0.78, 0.75, 0.70) };
const float HIP = 0.85;
const float AXLE = 0.42;

varying vec3 local_pos;
varying vec3 tint;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
	int part = int(round(COLOR.a * 4.0));
	tint = part == 3 || part == 2 ? COLOR.rgb * COATS[clamp(int(round(INSTANCE_CUSTOM.y)), 0, 3)] : COLOR.rgb;
	float driven = INSTANCE_CUSTOM.x;
	float angle = 0.0;
	float y0 = AXLE;
	if (part == 2) {
		// diagonal pairs of legs together, about the middle of the horse
		float pair = sign(VERTEX.x) * sign(VERTEX.z - 2.1);
		angle = sin(driven * 2.6) * 0.5 * pair;
		y0 = HIP;
	} else if (part == 1) {
		angle = driven / AXLE;
	}
	if (angle != 0.0) {
		float z0 = part == 1 ? 0.0 : 2.1 + sign(VERTEX.z - 2.1) * 0.55;
		float c = cos(angle);
		float s = sin(angle);
		vec2 p = vec2(VERTEX.y - y0, VERTEX.z - z0);
		VERTEX.y = y0 + p.x * c - p.y * s;
		VERTEX.z = z0 + p.x * s + p.y * c;
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
}

void fragment() {
	float h = hash(floor(local_pos * 10.0 + 0.01));
	ALBEDO = to_linear(tint * (0.93 + 0.14 * h));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
