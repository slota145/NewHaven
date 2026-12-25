// Vegetables in a garden (GardenModels). The meshes are full-grown; every plant grows from its own place in the soil,
// flowers, gets its fruit and is pulled up, cell by cell.
// COLOR.rgb = colour, COLOR.a = height above the soil / 2 m; UV2 = the place of the plant in its cell; UV.y =
//   0 leaf, 1 pole, 2 fruit, 3 flower, 4 crate on the bed, 5 crate at the gate, 6 what is left after the harvest.
// INSTANCE_CUSTOM: r = when the turn of this cell comes (0..1 of planting and of pulling up), a = how long it takes,
//   g = its own shade and size, b = when the crate is fetched.
shader_type spatial;
render_mode cull_back;

instance uniform float growth = 0.0;
instance uniform float stubble = 0.0;
uniform float season = 1.0;
uniform float wet = 0.0;
uniform vec3 snow_color = vec3(0.94, 0.95, 0.97);
// as in Farming
const float SOWN = 0.18;
const float MOW_FROM = 0.62;
const float GATHER_FROM = 0.8;

varying vec3 tint;
varying float part;
varying vec3 at;
varying vec3 facing;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	int kind = int(round(UV.y));
	float set = step(INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.a * 0.55 + 0.0001, growth / SOWN);
	float cut = step(INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.a * 0.75 + 0.0001, (growth - MOW_FROM) / (GATHER_FROM - MOW_FROM));
	float g = clamp((growth - SOWN) / (MOW_FROM - SOWN), 0.0, 1.0);
	float leaf = set * (1.0 - cut) * (0.26 + 0.74 * smoothstep(0.0, 0.8, g)) * (0.9 + 0.2 * INSTANCE_CUSTOM.g);
	float up = COLOR.a * 2.0;
	tint = COLOR.rgb;
	float size = leaf;
	if (kind == 0) {
		tint *= mix(vec3(1.18, 1.2, 0.95), vec3(1.0), smoothstep(0.0, 0.5, g));
	} else if (kind == 1) {
		size = 1.0;
		VERTEX.y -= max(set, stubble) < 0.5 ? up + 0.4 : 0.0;
	} else if (kind == 2) {
		size = leaf * smoothstep(0.5, 0.95, g);
		tint = mix(vec3(0.46, 0.62, 0.24), tint, smoothstep(0.7, 0.95, g));
	} else if (kind == 3) {
		size = leaf * smoothstep(0.36, 0.48, g) * (1.0 - smoothstep(0.72, 0.84, g));
	} else if (kind == 4) {
		// when the gardener has gone on to the next place
		size = step(INSTANCE_CUSTOM.r + INSTANCE_CUSTOM.a, (growth - MOW_FROM) / (GATHER_FROM - MOW_FROM)) * (1.0 - step(INSTANCE_CUSTOM.b, (growth - GATHER_FROM) / (1.0 - GATHER_FROM)));
	} else if (kind == 5) {
		size = 1.0;
	} else {
		size = max(cut, stubble * (1.0 - set));
	}
	vec3 root = vec3(UV2.x, 0.0, UV2.y);
	VERTEX = root + (VERTEX - root) * size;
	if (size < 0.01) {
		VERTEX.y -= 0.5;
	}
	part = kind == 0 ? clamp(up * size * 2.0, 0.0, 1.0) : 1.0;
	tint *= 0.92 + 0.16 * INSTANCE_CUSTOM.g;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (kind == 0 || kind == 3) {
		float wind = sin(TIME * 1.5 + at.x * 0.6 + at.z * 0.4) * 0.6 + sin(TIME * 3.1 + at.x * 1.7) * 0.25;
		VERTEX.xz += (inverse(MODEL_MATRIX) * vec4(wind * min(up, 0.6) * size * 0.06, 0.0, 0.0, 0.0)).xz;
	}
}

void fragment() {
	float h = hash(floor(at * 14.0 - facing * 0.05));
	vec3 col = tint * (0.9 + 0.2 * h) * mix(0.72, 1.04, part);
	float winter = clamp(1.0 - abs(season - 3.0), 0.0, 1.0);
	col = mix(col, snow_color, winter * smoothstep(0.55, 0.85, facing.y) * 0.75);
	col *= 1.0 - 0.17 * wet;
	ALBEDO = to_linear(col);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
