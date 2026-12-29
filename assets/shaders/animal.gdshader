// Animals (AnimalMeshes) in MultiMeshes. Like people they have no skeletons: the vertices know their bone and the
// movement comes from the instance's data. Everything looks towards +z.
// COLOR.a = bone / 16 (0 body, 1 neck, 2 head, 3/4 forelegs, 5/6 hind legs, 7 tail, 8 inner wing, 9 outer wing); 3, 5 = the left one.
// INSTANCE_CUSTOM = (gait: 0 standing, 1..2 walking at that phase, 3..4 leaping, 5..6 flying, 7..8 and 9..10 standing
//   with the left or the right forefoot lifted that far; head down 0..1;
//   lying 0..1; fallen on its side 0..1)
shader_type spatial;
render_mode cull_back;

// joints in metres: height, z (and of legs the height of the knee)
uniform vec3 fore = vec3(0.7, 0.35, 0.35);
uniform vec3 hind = vec3(0.75, -0.42, 0.4);
uniform vec2 neck = vec2(0.95, 0.4);
uniform vec2 skull = vec2(1.42, 0.6);
// how far the neck goes down to the ground, and how much the head turns back
uniform vec2 grazes = vec2(2.2, -1.1);
// how high it sits up when it looks around (hares)
uniform float sits = 0.0;
// half of the width of the body, for lying on the side
uniform float side_width = 0.17;
uniform float leap = 0.22;
// whether it chews the cud while it stands or lies
uniform float chews = 0.0;
// height of the body's middle in flight
uniform float swing = 1.0;

varying vec3 local_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// Around the x axis: a positive angle moves what stands up forwards and what hangs down backwards.
void turn_x(inout vec3 v, inout vec3 n, float angle, vec2 at) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 d = v.yz - at;
	v = vec3(v.x, at.x + d.x * c - d.y * s, at.y + d.x * s + d.y * c);
	n = vec3(n.x, n.y * c - n.z * s, n.y * s + n.z * c);
}

void vertex() {
	local_pos = VERTEX;
	int bone = int(round(COLOR.a * 16.0));
	float gait = INSTANCE_CUSTOM.x;
	float down = INSTANCE_CUSTOM.y;
	float lie = INSTANCE_CUSTOM.z;
	float fall = INSTANCE_CUSTOM.w;
	float own = fract(float(INSTANCE_ID) * 0.6180339);
	float t = TIME + own * 60.0;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	float alive = 1.0 - step(0.01, fall);

	float hip = 0.0;
	float knee = 0.0;
	float pitch = 0.0;
	float up = 0.0;
	float nod = 0.03 * sin(t * 0.9) * alive;
	float turn_head = 0.0;
	bool front = bone == 3 || bone == 4;
	bool left = bone == 3 || bone == 5;
	if (gait > 0.5 && gait < 2.5) {
		// each foot in its own quarter of the step
		float a = (gait - 1.0 + (front ? 0.0 : 0.25) + (left ? 0.0 : 0.5)) * TAU;
		hip = -0.42 * sin(a);
		knee = 0.75 * max(cos(a), 0.0) * (front ? 1.0 : -1.0);
		knee = front ? knee : -knee;
		up = 0.012 * sin((gait - 1.0) * TAU * 2.0);
		nod += 0.05 * sin((gait - 1.0) * TAU * 2.0);
	} else if (gait > 2.5 && gait < 4.5) {
		// gathered, stretched out in the air, down on the forelegs
		float a = (gait - 3.0) * TAU + (left ? 0.0 : 0.35);
		float s = sin(a);
		hip = front ? -0.95 * s : 0.95 * sin(a + 0.5);
		knee = 0.9 * max(front ? -cos(a) : cos(a), 0.0);
		pitch = 0.13 * cos((gait - 3.0) * TAU);
		up = leap * max(sin((gait - 3.0) * TAU), 0.0);
		nod += 0.25 - pitch;
	} else if (gait > 6.5) {
		// the foot in the lap of whoever looks at it
		float lift = gait > 8.5 ? gait - 9.0 : gait - 7.0;
		if (front && left == (gait < 8.5)) {
			hip = -0.4 * lift;
			knee = 1.75 * lift;
		}
	} else if (gait > 4.5) {
		hip = 0.9;
		knee = 0.3;
		pitch = -0.1;
	} else {
		turn_head = 0.5 * sin(t * 0.31) * smoothstep(0.35, 0.8, sin(t * 0.23)) * (1.0 - down) * alive;
		// chews and pulls at the grass
		nod += 0.07 * down * sin(t * 5.0) * alive * step(0.0, sin(t * 0.8));
		nod += 0.035 * chews * (1.0 - down) * sin(t * 6.5) * step(-0.3, sin(t * 0.35));
	}

	if (bone >= 3 && bone <= 6) {
		vec3 joint = front ? fore : hind;
		// folded under the body when lying
		hip = mix(hip, front ? -1.25 : -1.1, lie);
		knee = mix(knee, front ? 2.55 : 2.3, lie);
		if (fall > 0.0) {
			hip += fall * (front ? -0.25 : 0.2) * (left ? 1.0 : 0.5);
		}
		float bend = smoothstep(joint.z + 0.03, joint.z - 0.03, v.y);
		if (bend > 0.5) {
			turn_x(v, n, knee, vec2(joint.z, joint.y));
		}
		turn_x(v, n, hip, joint.xy);
		if (front && sits > 0.0) {
			v.y -= 0.02 * (1.0 - down);
		}
	} else if (bone == 1 || bone == 2) {
		float low = down * (1.0 - 0.6 * lie);
		if (bone == 2) {
			turn_x(v, n, grazes.y * low + nod, skull);
			float c = cos(turn_head);
			float s = sin(turn_head);
			vec2 d = vec2(v.x, v.z - skull.y);
			v.xz = vec2(d.x * c + d.y * s, d.y * c - d.x * s + skull.y);
			n.xz = vec2(n.x * c + n.z * s, n.z * c - n.x * s);
		}
		turn_x(v, n, grazes.x * low + nod * 0.5 + fall * 0.55, neck);
	} else if (bone == 7) {
		float wag = 0.25 * sin(t * 9.0) * step(0.93, sin(t * 0.7)) * alive;
		v.x += (hind.x - v.y + 0.2) * wag * 0.4;
	} else if (bone >= 8) {
		float side = sign(v.x);
		float out_x = max(abs(v.x) - side_width, 0.0);
		bool flies = gait > 4.5 && gait < 6.5;
		if (flies) {
			float beat = sin((gait - 5.0) * TAU);
			float a = beat * 0.9 + 0.15;
			v = vec3(side * (side_width + out_x * cos(a)), v.y + out_x * sin(a), v.z);
		} else {
			// folded along the body
			v = vec3(side * (side_width + 0.012 + 0.01 * step(8.5, float(bone))), v.y - 0.02 - v.z * 0.12, v.z * 0.55 - out_x * 0.45 + 0.02);
			n = vec3(side, 0.0, 0.0);
		}
	}
	if (sits > 0.0 && gait < 0.5 && bone != 5 && bone != 6 && bone != 7) {
		// the front half rises, the forelegs stay under it
		float rise = sits * (1.0 - down) * (1.0 - lie) * alive;
		if (front) {
			turn_x(v, n, rise * 0.9, fore.xy);
		}
		turn_x(v, n, -rise, hind.xy);
		if (bone == 2 || bone == 1) {
			turn_x(v, n, rise * 0.9, neck + vec2(0.05, 0.0));
		}
	}
	turn_x(v, n, pitch, vec2(hind.x, 0.0));
	v.y += up;
	v.y -= lie * (min(fore.x, hind.x) - side_width * 0.75);
	if (fall > 0.0) {
		float a = fall * 1.5;
		float c = cos(a);
		float s = sin(a);
		float x = v.x + side_width;
		v = vec3(x * c + v.y * s - side_width, -x * s + v.y * c + side_width * 2.0 * s, v.z);
		n = vec3(n.x * c + n.y * s, -n.x * s + n.y * c, n.z);
	}
	VERTEX = v;
	NORMAL = n;
}

void fragment() {
	float h = hash(floor(local_pos * 22.0 + 0.01));
	ALBEDO = to_linear(COLOR.rgb * (0.93 + 0.12 * h));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
