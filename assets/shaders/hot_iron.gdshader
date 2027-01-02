// Iron on the anvil (ForgedPiece.mesh): it glows by its real heat, grey scale flakes on it, and it shines where the stone was.
// COLOR: red = cooler than the rest, green = ground, blue = a hole. The colours of heat are those of Glow.colour (keep both).
shader_type spatial;
render_mode cull_back;

uniform float heat = 20.0;
varying vec3 at;

vec3 glow(float t) {
	vec3 c = mix(vec3(0.0), vec3(0.16, 0.006, 0.0), smoothstep(480.0, 640.0, t));
	c = mix(c, vec3(0.62, 0.03, 0.005), smoothstep(640.0, 800.0, t));
	c = mix(c, vec3(1.0, 0.17, 0.015), smoothstep(800.0, 950.0, t));
	c = mix(c, vec3(1.0, 0.46, 0.06), smoothstep(950.0, 1100.0, t));
	c = mix(c, vec3(1.0, 0.78, 0.33), smoothstep(1100.0, 1220.0, t));
	return mix(c, vec3(1.0, 0.97, 0.85), smoothstep(1220.0, 1330.0, t));
}

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec3 cell = floor(at * 85.0 + 0.01);
	float grain = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
	float t = heat * (1.0 - 0.3 * COLOR.r) + (grain - 0.5) * 70.0;
	float hot = smoothstep(500.0, 760.0, t);
	float ground = COLOR.g;
	vec3 iron = mix(vec3(0.05, 0.05, 0.058) * (0.7 + 0.7 * grain), vec3(0.50, 0.53, 0.58) * (0.92 + 0.12 * grain), ground);
	float hole = step(0.5, COLOR.b);
	ALBEDO = mix(iron * (1.0 - 0.6 * hot), vec3(0.006), hole);
	METALLIC = mix(0.15, 0.55, ground) * (1.0 - hole);
	ROUGHNESS = mix(0.75, 0.25, ground);
	// flakes of scale lie dark on the bright iron
	float flake = step(0.88, grain) * (1.0 - smoothstep(1100.0, 1200.0, t));
	EMISSION = glow(t) * (1.0 - 0.55 * flake) * mix(1.0, 0.25, hole) * 1.5;
}
