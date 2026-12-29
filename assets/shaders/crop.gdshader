// Crops on a field. The meshes are full-grown; this shows them as far as they have grown (`growth`, 0..1 through
// the year of the field), turns them from green to ripe and mows them cell by cell.
// COLOR.rgb = ripe colour, COLOR.a = height above the soil / 2 m; UV.y: 0 = a stalk, 1 = a sheaf left after mowing,
// 2 = a sheaf waiting at the gate.
// INSTANCE_CUSTOM: r = when this cell is sown and mown (0..1 of that work), g = its own shade, b = when the sheaf is fetched.
shader_type spatial;
render_mode cull_back;

instance uniform float growth = 0.0;
// 1 = there was a harvest before: stubble until the cell is sown again
instance uniform float stubble = 0.0;
uniform float season = 1.0;
uniform float wet = 0.0;
// a storm, 0..1
uniform float gale = 0.0;
uniform vec3 sprout = vec3(0.49, 0.66, 0.23);
uniform vec3 snow_color = vec3(0.94, 0.95, 0.97);
// as in Farming
const float SOWN = 0.18;
const float MOW_FROM = 0.62;
const float GATHER_FROM = 0.8;

varying float part;
varying float ripe;
varying float shade;
varying vec3 at;
varying vec3 facing;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	float up = COLOR.a * 2.0;
	float cut = step(INSTANCE_CUSTOM.r + 0.001, (growth - MOW_FROM) / (GATHER_FROM - MOW_FROM));
	// comes up only when everything is sown
	float tall = clamp((growth - SOWN - INSTANCE_CUSTOM.r * 0.02) / 0.36, 0.0, 1.0);
	float old = stubble * step(growth, INSTANCE_CUSTOM.r * SOWN);
	float there = 1.0 - step(INSTANCE_CUSTOM.b, (growth - GATHER_FROM) / (1.0 - GATHER_FROM));
	float size = UV.y > 1.5 ? 1.0 : UV.y > 0.5 ? cut * there : mix(tall, 0.14, max(cut, old));
	VERTEX.y -= up * (1.0 - size) + (size < 0.01 ? 0.4 : 0.0);
	part = clamp(up, 0.0, 1.0);
	ripe = UV.y > 0.5 ? 1.0 : max(smoothstep(0.5, 0.6, growth), old);
	shade = 0.9 + 0.2 * INSTANCE_CUSTOM.g;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	// the wind goes over the field in waves
	float wind = sin(TIME * 1.3 + at.x * 0.35 + at.z * 0.22) * 0.6 + sin(TIME * 2.9 + at.x * 1.1 - at.z * 0.7) * 0.25;
	wind *= 1.0 + 1.6 * gale;
	float sway = UV.y > 0.5 ? 0.0 : up * size * 0.09 * wind;
	VERTEX.xz += (inverse(MODEL_MATRIX) * vec4(sway, 0.0, sway * 0.5, 0.0)).xz;
}

void fragment() {
	float h = hash(floor(at * 10.0 - facing * 0.05));
	vec3 col = mix(sprout, COLOR.rgb, ripe) * shade * (0.9 + 0.2 * h);
	col *= mix(0.62, 1.06, part);  // darker down between the stalks
	float winter = clamp(1.0 - abs(season - 3.0), 0.0, 1.0);
	col = mix(col, snow_color, winter * smoothstep(0.55, 0.85, facing.y) * 0.75);
	col *= 1.0 - 0.17 * wet;
	ALBEDO = to_linear(col);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
