// Pools of light around lanterns, laid over the deck and the water. COLOR.r = how bright; on water it glitters.
// COLOR.b = 1 on water.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform float night = 0.0;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float b = COLOR.r * COLOR.r;
	vec2 cell = floor(at.xz * 5.0);
	float glitter = 0.55 + 0.45 * sin(TIME * 1.7 + cell.x * 2.3 + sin(cell.y * 1.7 + TIME) * 2.0);
	b *= mix(1.0, glitter * 0.75, COLOR.b);
	ALBEDO = vec3(1.0, 0.55, 0.18) * b * night * 0.55;
}
