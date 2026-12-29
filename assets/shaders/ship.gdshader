// Ships: like terrain.gdshader, but the 10 cm voxel pattern belongs to the ship and moves with it.
// COLOR.a: 0 = wood and other things, 0.5 = shines at night (windows, lanterns), 0.65 = shines in its own colour (amber), 1 = cloth (sails and flags)
shader_type spatial;
render_mode cull_disabled;

uniform float water_y = 1.9;
uniform float night = 0.0;
// how far cloth moves in the wind (m): sails swell, flags (flying along z from their pole) wave
uniform float swell = 0.0;
uniform float wave = 0.0;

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
	vec3 voxel = floor(local_pos * 10.0 - local_normal * 0.05);
	float h = hash(voxel);
	bool shines = COLOR.a > 0.3 && COLOR.a < 0.7;
	vec3 col = COLOR.rgb * (COLOR.a > 0.9 ? 0.96 + 0.07 * h : 0.92 + 0.16 * h);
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
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
