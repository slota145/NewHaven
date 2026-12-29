// A horse with a cart, one mesh in a MultiMesh. COLOR.rgb = colour; COLOR.a = how the part moves:
//   1 not, 0.875 the neck and head (coat too, turn and nod), 0.75 the horse's coat (tinted for each horse), 0.625 white hair on the head or a leg (not tinted; dark on the feet of dark horses), 0.5 a leg (coat too, swings at the hip), 0.25 a wheel.
// INSTANCE_CUSTOM = (metres driven, coat number 0..3 + 0.45 × how far a forefoot is lifted + 0.5 when it is the left one, head turned (radians), head lowered)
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
	int part = int(round(COLOR.a * 8.0));
	bool head = part == 7;
	bool pale = part == 5;
	head = head || pale && VERTEX.y > 1.0;
	part /= 2;
	float look = INSTANCE_CUSTOM.y + 0.001;
	tint = part == 3 || part == 2 ? COLOR.rgb * COATS[clamp(int(floor(look)), 0, 3)] : COLOR.rgb;
	int coat = clamp(int(floor(look)), 0, 3);
	if (pale) {
		tint = coat == 1 && !head ? vec3(0.23, 0.18, 0.15) : COLOR.rgb;
	} else if (coat == 2 && part >= 2 && abs(COLOR.r - 0.45) < 0.06 && COLOR.g < 0.42 && COLOR.g > 0.3) {
		tint = vec3(0.92, 0.85, 0.69) * (COLOR.r / 0.45);  // light horses have light manes
	}
	float lift = fract(look);
	float side = lift > 0.49 ? 1.0 : -1.0;
	lift = clamp((lift > 0.49 ? lift - 0.5 : lift) / 0.45, 0.0, 1.0);
	float driven = INSTANCE_CUSTOM.x;
	float angle = 0.0;
	float y0 = AXLE;
	if (part == 2) {
		// diagonal pairs of legs together, about the middle of the horse
		float pair = sign(VERTEX.x) * sign(VERTEX.z - 2.1);
		angle = sin(driven * 2.6) * 0.5 * pair;
		y0 = HIP;
		if (lift > 0.01 && VERTEX.z > 2.1 && sign(VERTEX.x) == side) {
			// this foot is in the lap of the smith: the shin folded back, the knee a little ahead
			angle = -0.4 * lift;
			if (VERTEX.y < 0.46 || NORMAL.y > 0.5 && VERTEX.y < 0.48) {
				float c = cos(1.75 * lift);
				float s = sin(1.75 * lift);
				vec2 p = vec2(VERTEX.y - 0.47, VERTEX.z - 2.65);
				VERTEX.y = 0.47 + p.x * c - p.y * s;
				VERTEX.z = 2.65 + p.x * s + p.y * c;
				NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
			}
		}
	} else if (part == 1) {
		angle = driven / AXLE;
	}
	if (head) {
		vec3 d = VERTEX - vec3(0.0, 1.25, 2.72);
		float c = cos(INSTANCE_CUSTOM.w);
		float s = sin(INSTANCE_CUSTOM.w);
		d = vec3(d.x, d.y * c - d.z * s, d.y * s + d.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
		c = cos(INSTANCE_CUSTOM.z);
		s = sin(INSTANCE_CUSTOM.z);
		VERTEX = vec3(d.x * c + d.z * s, d.y, d.z * c - d.x * s) + vec3(0.0, 1.25, 2.72);
		NORMAL = vec3(NORMAL.x * c + NORMAL.z * s, NORMAL.y, NORMAL.z * c - NORMAL.x * s);
	}
	if (angle != 0.0) {
		float z0 = part == 1 ? 0.0 : 2.1 + sign(local_pos.z - 2.1) * 0.55;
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
