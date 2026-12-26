// Pools of light around lanterns, laid over the deck and the water. COLOR.r = how bright; on water it glitters.
// COLOR.b = 1 on water. COLOR.g = number of the lantern / 255, as in lamp_glass.gdshader.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float night = 0.0;
uniform float lit = 0.0;
uniform float evening = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float b = COLOR.r * COLOR.r;
	vec2 cell = floor(at.xz * 5.0);
	float glitter = 0.55 + 0.45 * sin(TIME * 1.7 + cell.x * 2.3 + sin(cell.y * 1.7 + TIME) * 2.0);
	b *= mix(1.0, glitter * 0.75, COLOR.b);
	float number = round(COLOR.g * 255.0);
	float glow = number > 254.0 || evening < 0.5 ? night : clamp(lit - number, 0.0, 1.0) * max(night, 0.35);
	ALBEDO = vec3(1.0, 0.55, 0.18) * b * glow * 0.55;
}
