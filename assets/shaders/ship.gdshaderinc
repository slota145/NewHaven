// Ships: like terrain.gdshader, but the 10 cm voxel pattern belongs to the ship and moves with it.
// COLOR.a: 0 = wood and other things, 0.5 = shines at night (windows, lanterns), 0.65 = shines in its own colour (amber), 1 = cloth (sails and flags)

uniform float water_y = 1.9;
uniform float night = 0.0;
// how far cloth moves in the wind (m): sails swell, flags (flying along z from their pole) wave
uniform float swell = 0.0;
uniform float wave = 0.0;

// Tar on the hull (HullTarring): how strong it is, how far it reaches from the middle to both ends (m), and up to where (m).
uniform float tar = 0.0;
uniform float tar_reach = 0.0;
uniform float tar_top = 0.7;
uniform float tar_side = 3.0;
// Iron bands on the sides (HullFitting): how far they reach from the middle to both ends (m).
uniform float bands = 0.0;

// What is drawn on the sails (ShipPaint): 0 = nothing, 1 = a pattern that repeats every `tile` metres (UV2), 2 = one emblem (UV).
uniform float dressed = 0.0;
uniform float tile = 2.0;
uniform sampler2D dress : filter_linear_mipmap_anisotropic, repeat_enable;

#ifdef WOUNDS
// A ship in a battle (WoundsView): cells of 20 cm of both sides, the -x one in the left half. Red: 0 = whole, 0.5 = a hole into
// the hull, 1 = right through the rail, 0.12 = new planks (HullMending); green: half of the width of the hull there / 8 m; blue: height of the deck / 8 m.
uniform sampler2D wounds : filter_nearest, repeat_disable, hint_default_black;
uniform vec2 wounds_from = vec2(0.0);
uniform vec2 wounds_size = vec2(1.0);
// What a mast lost: between x and y along the ship, above z; w = 1: that is not drawn, -1: only that is.
uniform vec4 broken = vec4(0.0);
// Ropes between these places along the ship were made fast to it: they came down too.
uniform vec2 loose = vec2(0.0);
// How ragged the sails are, 0..1.
uniform float torn = 0.0;

vec4 wound_at(float side, float z, float y) {
	vec2 at = (floor((vec2(z, y) - wounds_from) * 5.0) + 0.5) / (wounds_size * 5.0);
	if (at.x <= 0.0 || at.x >= 1.0 || at.y <= 0.0 || at.y >= 1.0) {
		return vec4(0.0);
	}
	return textureLod(wounds, vec2(at.x * 0.5 + (side > 0.0 ? 0.5 : 0.0), at.y), 0.0);
}
#endif

varying vec3 local_pos;
varying vec3 local_normal;
varying float world_y;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	if (COLOR.a > 0.9) {
		VERTEX.z += sin(TIME * 1.4 + VERTEX.x * 0.7 + VERTEX.y * 0.9) * swell;
		VERTEX.x += sin(VERTEX.z * 2.6 - TIME * 5.0 + VERTEX.y * 0.6) * wave * clamp(abs(VERTEX.z), 0.0, 2.0);
	}
	world_y = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
#ifdef WOUNDS
	if (broken.w != 0.0) {
		bool gone = local_pos.z > broken.x && local_pos.z < broken.y && local_pos.y > broken.z + 0.25 * hash(floor(local_pos.xxz * 8.0));
		if (gone == (broken.w > 0.0)) {
			discard;
		}
		if (local_pos.z > loose.x && local_pos.z < loose.y && local_pos.y > 4.4 && COLOR.a < 0.1 && COLOR.r < 0.32 && COLOR.r > 0.24 && COLOR.r > COLOR.b * 1.5) {
			discard;
		}
	}
	if (torn > 0.0 && COLOR.a > 0.9) {
		// a ragged hole here and there, in cubes of 12 cm
		vec2 cloth = floor(vec2(abs(local_pos.x) > 0.7 || abs(local_normal.z) > 0.5 ? local_pos.x : local_pos.z, local_pos.y) / 0.12) * 0.12;
		vec2 patch_ = floor(cloth / 1.7);
		float turn = hash(vec3(patch_, 2.0));
		if (turn < torn) {
			vec2 middle = (patch_ + 0.32 + 0.36 * vec2(hash(vec3(patch_, 4.0)), hash(vec3(patch_, 5.0)))) * 1.7;
			vec2 off = cloth - middle;
			if (length(off * vec2(1.0, 0.8)) < 0.2 + 0.3 * hash(vec3(patch_, 6.0)) + 0.16 * hash(vec3(cloth, 7.0))) {
				discard;
			}
		}
	}
	vec3 inside = vec3(-1.0);
	bool mended = false;
	if (COLOR.a < 0.95) {
		vec4 cell = wound_at(local_pos.x, local_pos.z, local_pos.y - local_normal.y * 0.02);
		mended = cell.r > 0.05 && cell.r < 0.2 && abs(local_pos.x) > cell.g * 8.0 - 0.27;
		if (cell.r > 0.2 && abs(local_pos.x) > cell.g * 8.0 - 0.27) {
			if (cell.r > 0.8) {
				discard;
			}
			// look through the hole: the broken ends of the planks around it, then ribs, then the dark hold
			vec3 look = normalize((inverse(VIEW_MATRIX * MODEL_MATRIX) * vec4(-VIEW, 0.0)).xyz);
			float side = sign(local_pos.x);
			float into = max(-look.x * side, 0.12);
			float deck = cell.b * 8.0;
			inside = vec3(0.075, 0.055, 0.045);
			for (int i = 1; i <= 5; i++) {
				float deep = 0.05 * float(i);
				vec3 p = local_pos + look * (deep / into);
				if (wound_at(side, p.z, p.y).r < 0.2) {
					inside = vec3(0.80, 0.60, 0.38) * (0.78 + 0.3 * hash(floor(p * 14.0))) * (1.0 - 0.09 * float(i));
					break;
				}
			}
			if (inside.r < 0.1) {
				vec3 rib = local_pos + look * (0.42 / into);
				vec3 far = local_pos + look * (1.5 / into);
				if (abs(fract(rib.z / 1.15) - 0.5) < 0.11) {
					inside = vec3(0.30, 0.20, 0.125) * (0.85 + 0.3 * hash(floor(rib * 10.0)));
				} else if (rib.y > deck - 0.22 && rib.y < deck) {
					inside = vec3(0.34, 0.235, 0.15);
				} else {
					inside *= 0.75 + 0.55 * hash(floor(far * 4.0));
				}
			}
		}
	}
#endif
	vec3 voxel = floor(local_pos * 10.0 - local_normal * 0.05);
	float h = hash(voxel);
	bool shines = COLOR.a > 0.3 && COLOR.a < 0.7;
	vec3 col = COLOR.rgb * (COLOR.a > 0.9 ? 0.96 + 0.07 * h : 0.92 + 0.16 * h);
	float shine = 0.0;
	if (dressed > 0.5 && COLOR.a > 0.9) {
		vec4 drawn = texture(dress, dressed > 1.5 ? UV : UV2 / tile);
		float on = dressed > 1.5 ? drawn.a * step(0.0, UV.x) * step(UV.x, 1.0) * step(0.0, UV.y) * step(UV.y, 1.0) : drawn.a;
		// the seams of the cloth can still be seen
		col = mix(col, drawn.rgb * (0.96 + 0.07 * h) * mix(1.0, COLOR.g / 0.9, 0.5 * step(0.8, COLOR.g)), on);
	}
#ifdef WOUNDS
	if (inside.r >= 0.0) {
		col = inside;
	} else if (mended) {
		// a new plank here, a new plank there, with a nail at its end
		float plank = hash(vec3(floor(local_pos.y / 0.2), floor(local_pos.z / 0.9 + hash(vec3(floor(local_pos.y / 0.2), 1.0, 5.0))), 3.0));
		col = vec3(0.74, 0.54, 0.33) * (0.84 + 0.22 * plank + 0.08 * h);
	}
#endif
	if (tar > 0.0 && COLOR.a < 0.1) {
		// brushed on by hand: the edge is not quite straight, and runs down a little
		float edge = tar_top - 0.12 * step(0.72, hash(vec3(voxel.z, 3.0, sign(local_pos.x))));
		float there = tar * step(abs(local_pos.z) + 0.5 * hash(vec3(voxel.y, 7.0, 1.0)), tar_reach);
		float on = there * step(local_pos.y, edge);
		// bare planks of the sides above the painted belt are only stained by it
		float bare = step(COLOR.g * 1.32, COLOR.r) * step(COLOR.b * 1.1, COLOR.g) * step(abs(local_normal.y), 0.5) * step(local_pos.y, tar_side) * step(0.9, abs(local_pos.x));
		col = mix(col, vec3(0.115, 0.095, 0.09) * (0.8 + 0.5 * h), max(on * 0.88, there * bare * 0.62));
		shine = max(on, there * bare * 0.6);
	}
	if (bands > 0.0 && COLOR.a < 0.1 && abs(local_normal.y) < 0.6 && abs(local_pos.x) > 0.9 && local_pos.y < tar_side && abs(local_pos.z) < bands) {
		float along = abs(mod(local_pos.z + 0.75, 1.5) - 0.75);
		if (along < 0.09) {
			// black iron with a bright nail now and then
			bool nail = along < 0.035 && mod(local_pos.y, 0.4) < 0.07;
			col = nail ? vec3(0.68, 0.7, 0.72) : vec3(0.27, 0.285, 0.31) * (0.9 + 0.2 * h);
			shine = 0.7;
		}
	}
	float under = water_y - world_y;
	if (under > 0.0) {
		float weed = 1.0 - smoothstep(0.0, 0.9, under + 0.5 * h);
		col = mix(col, vec3(0.30, 0.42, 0.22) * (0.8 + 0.4 * h), weed * 0.4);
		col = mix(col * vec3(0.72, 0.95, 0.93), vec3(0.06, 0.24, 0.34), 1.0 - exp(-under * 0.32));
	}
	ALBEDO = to_linear(col);
	if (shines) {
		EMISSION = (COLOR.a > 0.57 ? to_linear(col) * 0.75 : to_linear(vec3(1.0, 0.76, 0.38)) * 1.6) * night;
	}
	if (COLOR.a > 0.9) {
		// the sun shines through the cloth
		BACKLIGHT = to_linear(col) * 0.35;
	}
	ROUGHNESS = 0.95 - 0.5 * shine;
	SPECULAR = 0.2 + 0.3 * shine;
}
