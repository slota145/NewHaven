// Puffs of smoke over chimneys: little cubes that rise, drift with the wind, grow and shrink away. Opaque, so cheap on phones.
// INSTANCE_CUSTOM.r = when the puff starts (0..1), g = its own chance (0..1).
shader_type spatial;
render_mode cull_back, shadows_disabled;

// a storm blows it away, 0..1
uniform float gale = 0.0;

varying float age;

void vertex() {
	age = fract(TIME * 0.11 + INSTANCE_CUSTOM.r);
	float own = INSTANCE_CUSTOM.g;
	float size = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.45, 1.0, age)) * (0.55 + 0.35 * own);
	vec3 way = vec3(age * age * 1.7 + sin(age * 5.0 + own * 6.0) * 0.18, age * 3.4, age * 0.5 * (own - 0.3));
	way = mix(way, vec3(-age * 5.0, age * 1.1, -age * 4.0), gale);
	VERTEX = VERTEX * size + way;
}

void fragment() {
	ALBEDO = mix(vec3(0.50, 0.50, 0.52), vec3(0.80, 0.81, 0.83), age);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
