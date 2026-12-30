// The hot spring: milky turquoise, paler at the rim and deep in the middle, with rings that well up and little glints, all in
// 14 cm voxels. Opaque, so whoever sits in it is seen from the shoulders up. Deep towards the origin.
shader_type spatial;
render_mode cull_disabled;

varying vec3 local_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void vertex() {
	local_pos = VERTEX;
}

void fragment() {
	vec2 voxel = (floor(local_pos.xz * 7.0) + 0.5) / 7.0;
	float near = 1.0 - smoothstep(35.0, 90.0, -VERTEX.z);
	float h = hash(voxel);
	float deep = clamp(1.0 - length(voxel) / 2.6 + (h - 0.5) * 0.12 * near, 0.0, 1.0);
	vec3 col = mix(vec3(0.62, 0.88, 0.83), vec3(0.33, 0.76, 0.77), smoothstep(0.05, 0.45, deep));
	col = mix(col, vec3(0.17, 0.62, 0.70), smoothstep(0.4, 1.0, deep));
	// it wells up in the middle
	float ring = sin(length(voxel - vec2(0.3, -0.2)) * 7.0 - TIME * 1.6 + h * 0.8);
	col += near * 0.05 * smoothstep(0.55, 1.0, ring);
	// glints that come and go
	float glint = step(0.955, hash(voxel + floor(TIME * 1.1 + h * 3.0)));
	col = mix(col, vec3(0.93, 1.0, 0.98), glint * near * 0.7);
	ALBEDO = to_linear(min(col, vec3(1.0)));
	ROUGHNESS = 0.35;
	SPECULAR = 0.4;
}
