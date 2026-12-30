// Steam over the hot spring: like smoke.gdshader, but white, slower and closer to the water; it thins out quickly.
// INSTANCE_CUSTOM.r = when a puff starts (0..1), g = its own chance, b = size, a = how high it goes (m).
shader_type spatial;
render_mode cull_back, shadows_disabled;

// 0 = warm air, 1 = frost: the colder, the more there is to see
uniform float cold = 0.0;
// a storm blows it away
uniform float gale = 0.0;

varying float age;

void vertex() {
	float own = INSTANCE_CUSTOM.g;
	age = fract(TIME * mix(0.075, 0.115, own) + INSTANCE_CUSTOM.r);
	float seen = step(own, 0.72 + 0.28 * cold);
	float size = smoothstep(0.0, 0.22, age) * (1.0 - smoothstep(0.35, 1.0, age)) * INSTANCE_CUSTOM.b * (0.8 + 0.35 * cold) * seen;
	vec3 way = vec3(sin(age * 4.0 + own * 6.0) * 0.22 + age * age * 0.7, age * INSTANCE_CUSTOM.a * (0.85 + 0.3 * cold), cos(age * 3.0 + own * 9.0) * 0.18);
	way = mix(way, vec3(-age * 4.0, age * 0.9, -age * 3.2), gale);
	VERTEX = VERTEX * size + way;
}

void fragment() {
	ALBEDO = mix(vec3(0.86, 0.92, 0.93), vec3(0.97, 0.98, 1.0), age);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
