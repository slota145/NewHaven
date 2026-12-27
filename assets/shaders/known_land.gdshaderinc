// What of the land is known: a patch around the region with an uneven edge, in metres of the region.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 known_middle = vec2(64.0);
uniform float known_half = 400.0;

float noise(vec2 at) {
	return textureLod(grain, at, 0.0).r * 2.0 - 1.0;
}

float known_land(vec2 at, float now) {
	vec2 q = max(abs(at - known_middle) - known_half * 0.55, 0.0);
	float d = length(q) - known_half * 0.45;
	// never over the region itself
	float far = smoothstep(0.0, 0.3, length(q) / known_half);
	d += far * (150.0 * noise(at / 1700.0 + now * 0.0006) + 70.0 * noise(at / 520.0 - now * 0.0011));
	return 1.0 - smoothstep(-110.0, 40.0, d);
}
