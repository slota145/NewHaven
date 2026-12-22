// Gulls in a MultiMesh. COLOR.a: 0 body, 0.25 legs, 0.5 inner wing, 1 outer wing (PortMeshes.gull).
// INSTANCE_CUSTOM = (lift of the wings -1..1, 0 flying .. 1 sitting with folded wings, 0, 0)
shader_type spatial;
render_mode cull_back;

varying vec3 local_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void vertex() {
	local_pos = VERTEX;
	float sit = INSTANCE_CUSTOM.y;
	float side = sign(VERTEX.x);
	if (COLOR.a > 0.4) {
		float out_x = abs(VERTEX.x) - 0.07;
		float inner = min(out_x, 0.31);
		float outer = max(out_x - 0.31, 0.0);
		float a = INSTANCE_CUSTOM.x * 0.8 + 0.12;
		float b = INSTANCE_CUSTOM.x * 1.1 - 0.12;
		vec3 fly = vec3(side * (0.07 + inner * cos(a) + outer * cos(b)), VERTEX.y + inner * sin(a) + outer * sin(b), VERTEX.z - outer * 0.25);
		// folded: along the back
		vec3 folded = vec3(side * (0.095 + 0.01 * (VERTEX.y - 0.03)), VERTEX.y + 0.02 - inner * 0.05, VERTEX.z * 0.7 - out_x * 0.42 + 0.02);
		VERTEX = mix(fly, folded, sit);
	} else if (COLOR.a > 0.1) {
		VERTEX.y = mix(-0.07, VERTEX.y, sit);
	}
}

void fragment() {
	ALBEDO = to_linear(COLOR.rgb);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
