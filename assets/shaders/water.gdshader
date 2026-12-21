// Water: colour by depth from the vertex colour (shallow turquoise to deep blue, foam at the shore),
// gentle waves and a soft shimmer. Kept simple for the Mobile renderer.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform float wave_height = 0.04;

varying vec3 world_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(TIME * 1.3 + world_pos.x * 0.8 + world_pos.z * 0.55) * wave_height
		+ sin(TIME * 0.9 - world_pos.z * 0.9) * wave_height * 0.5;
}

void fragment() {
	vec3 col = COLOR.rgb;
	float shimmer = sin(TIME * 2.0 + world_pos.x * 3.1 + world_pos.z * 2.3) * sin(TIME * 1.7 - world_pos.z * 2.7);
	col += vec3(0.05) * smoothstep(0.6, 1.0, shimmer);
	ALBEDO = to_linear(col);
	ALPHA = mix(0.75, 0.92, COLOR.a);
	ROUGHNESS = 0.15;
	SPECULAR = 0.6;
}
