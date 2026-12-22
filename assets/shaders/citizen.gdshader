// People: one mesh for everyone in a MultiMesh; clothes, hair and the walk come from the instance's data,
// so there are no skeletons (docs/ARCHITECTURE.md, section 5).
// COLOR.r = what the part is, in tenths (0 shirt, 1 trousers or skirt, 2 skin, 3 hair, 4 shoes, 5 axe handle, 6 axe head, 7 saw,
//   8 hoe handle, 9 hoe head)
// COLOR.g = how it swings, in tenths (0 not, 1 left leg, 2 right leg, 3 left arm, 4 right arm, 5 slides with the saw)
// COLOR.b = height of the joint it swings around, in units of 2 m
// INSTANCE_CUSTOM = (shirt colour, trousers colour + 16 × skin, hair colour, pose);
//   pose: 0 standing, 1..2 = walking at that phase, 3..4 = chopping, 5..6 = sawing (with the saw), 7..8 = sawing
//   (the other end), 9..10 = busy at a bench, 11 = sitting, 13..14 = hoeing, 15..16 = walking with a load in the arms,
//   17..18 = waving, 19..20 = rowing, 21..22 = bending down
//   to something ahead, up, and down again
shader_type spatial;
render_mode cull_back;

const vec3 SHIRTS[8] = {
	vec3(0.70, 0.23, 0.19), vec3(0.25, 0.44, 0.69), vec3(0.79, 0.64, 0.24), vec3(0.95, 0.92, 0.84),
	vec3(0.31, 0.44, 0.24), vec3(0.61, 0.43, 0.27), vec3(0.17, 0.29, 0.48), vec3(0.81, 0.42, 0.27) };
const vec3 TROUSERS[6] = {
	vec3(0.35, 0.23, 0.13), vec3(0.37, 0.36, 0.34), vec3(0.17, 0.29, 0.48), vec3(0.48, 0.32, 0.20),
	vec3(0.56, 0.18, 0.13), vec3(0.24, 0.35, 0.14) };
const vec3 SKINS[4] = { vec3(0.91, 0.79, 0.63), vec3(0.87, 0.70, 0.54), vec3(0.72, 0.53, 0.38), vec3(0.50, 0.35, 0.25) };
const vec3 HAIRS[6] = {
	vec3(0.23, 0.14, 0.08), vec3(0.48, 0.32, 0.20), vec3(0.85, 0.70, 0.35), vec3(0.66, 0.29, 0.12),
	vec3(0.12, 0.11, 0.12), vec3(0.82, 0.81, 0.79) };  // the last one: grey, for elders

const float HIP = 0.72;

varying vec3 tint;
varying vec3 local_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	int part = int(round(COLOR.r * 10.0));
	int limb = int(round(COLOR.g * 10.0));
	float joint = COLOR.b * 2.0;
	int lower = int(round(INSTANCE_CUSTOM.y));
	tint = part == 0 ? SHIRTS[clamp(int(round(INSTANCE_CUSTOM.x)), 0, 7)]
		: part == 1 ? TROUSERS[clamp(lower % 16, 0, 5)]
		: part == 2 ? SKINS[clamp(lower / 16, 0, 3)]
		: part == 3 ? HAIRS[clamp(int(round(INSTANCE_CUSTOM.z)), 0, 5)]
		: part == 4 ? vec3(0.23, 0.14, 0.08)
		: part == 5 || part == 8 ? vec3(0.48, 0.32, 0.20)
		: part == 9 ? vec3(0.37, 0.36, 0.34) : vec3(0.69, 0.67, 0.64);
	local_pos = VERTEX;
	float pose = INSTANCE_CUSTOM.w;
	bool chopping = pose > 2.5 && pose < 4.5;
	bool hoeing = pose > 12.5 && pose < 14.5;
	bool saw = pose > 4.5 && pose < 6.5;
	float angle = 0.0;
	float bend = 0.0;  // of the whole body above the hips
	if (chopping) {
		// slowly up, quickly down
		float t = pose - 3.0;
		float lift = t < 0.7 ? smoothstep(0.0, 0.7, t) : 1.0 - smoothstep(0.7, 0.85, t);
		if (limb == 3 || limb == 4) {
			angle = -0.7 - 1.9 * lift;
		}
	} else if (pose > 20.5) {
		bend = 0.5 + 0.5 * cos((pose - 21.0) * TAU);
		angle = limb == 3 || limb == 4 ? -1.15 + 0.35 * bend : 0.0;
	} else if (pose > 18.5) {
		// sitting, both arms go forward and pull back
		float s = sin((pose - 19.0) * TAU);
		angle = limb == 1 || limb == 2 ? -1.4 : limb == 3 || limb == 4 ? -1.15 - 0.4 * s : 0.0;
		bend = 0.12 + 0.3 * s;
	} else if (pose > 16.5) {
		angle = limb == 4 ? -2.75 + 0.35 * sin((pose - 17.0) * TAU) : 0.0;
	} else if (pose > 14.5) {
		float s = sin((pose - 15.0) * TAU);
		angle = limb == 1 ? s * 0.55 : limb == 2 ? -s * 0.55 : limb == 3 || limb == 4 ? -1.25 : 0.0;
		VERTEX.y += abs(s) * 0.03;
	} else if (hoeing) {
		float s = 0.5 + 0.5 * sin((pose - 13.0) * TAU);
		angle = limb == 3 || limb == 4 ? -0.35 - 0.75 * s : 0.0;
	} else if (pose > 10.5) {
		angle = limb == 1 || limb == 2 ? -1.5 : limb == 3 || limb == 4 ? -0.8 : 0.0;
	} else if (pose > 8.5) {
		float s = sin((pose - 9.0) * TAU);
		angle = limb == 3 ? -1.0 + s * 0.25 : limb == 4 ? -1.0 - s * 0.25 : 0.0;
	} else if (pose > 4.5) {
		float s = sin((pose - 5.0) * TAU) * (saw ? 1.0 : -1.0);  // one pulls while the other pushes
		angle = limb == 3 || limb == 4 ? -1.15 - s * 0.35 : 0.0;
		if (limb == 5) {
			VERTEX.z += s * 0.18;
		}
	} else if (pose > 0.5) {
		float s = sin((pose - 1.0) * TAU);
		angle = limb == 1 ? s * 0.6 : limb == 2 ? -s * 0.6 : limb == 3 ? -s * 0.5 : limb == 4 ? s * 0.5 : 0.0;
		VERTEX.y += abs(s) * 0.03;
	}
	if ((part == 7 && !saw) || (part >= 8 && !hoeing) || ((part == 5 || part == 6) && !chopping)) {
		VERTEX = vec3(0.0, joint, 0.0);  // the axe is only out while cutting
	} else if (limb > 0 && limb < 5) {
		float c = cos(angle);
		float s = sin(angle);
		float y = VERTEX.y - joint;
		VERTEX = vec3(VERTEX.x, joint + y * c - VERTEX.z * s, y * s + VERTEX.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
	if (bend != 0.0 && limb != 1 && limb != 2 && VERTEX.y > HIP) {
		float c = cos(bend);
		float s = sin(bend);
		float y = VERTEX.y - HIP;
		VERTEX = vec3(VERTEX.x, HIP + y * c - VERTEX.z * s, y * s + VERTEX.z * c);
		NORMAL = vec3(NORMAL.x, NORMAL.y * c - NORMAL.z * s, NORMAL.y * s + NORMAL.z * c);
	}
}

void fragment() {
	float h = hash(floor(local_pos * 10.0 + 0.01));
	ALBEDO = to_linear(tint * (0.94 + 0.12 * h));
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
