// The glass of the lanterns in the harbour. COLOR.a = number of the lantern in the round of the lamplighter / 255 (255: burns by itself).
shader_type spatial;

uniform float night = 0.0;
// how many lanterns burn already, and whether the round of this evening counts (0 = all burn when it is dark)
uniform float lit = 0.0;
uniform float evening = 0.0;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

void fragment() {
	float number = round(COLOR.a * 255.0);
	float glow = number > 254.0 || evening < 0.5 ? night : clamp(lit - number, 0.0, 1.0) * max(night, 0.5);
	ALBEDO = to_linear(COLOR.rgb) * mix(0.55, 1.0, glow);
	EMISSION = to_linear(vec3(1.0, 0.76, 0.38)) * glow * 1.6;
	ROUGHNESS = 0.9;
}
