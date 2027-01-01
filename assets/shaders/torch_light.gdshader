// The light around the torches of a castle, added to what is there. COLOR.r = how bright, COLOR.g = number of the torch / 255.
// COLOR.b = 1: a soft shine around the flame that turns to the camera; UV goes across it, the vertex lies in its middle.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform, fog_disabled;

uniform float burns[128];
uniform float night = 0.0;

varying float there;
varying float shine;

void vertex() {
	float number = round(COLOR.g * 255.0);
	there = burns[int(number)] * night * (0.92 + 0.06 * sin(TIME * 8.0 + number * 2.7) + 0.04 * sin(TIME * 13.3 + number));
	shine = COLOR.b;
	VERTEX = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (shine > 0.5) {
		VERTEX += vec3(UV * 1.25, 0.25);
	}
}

void fragment() {
	float b = COLOR.r * COLOR.r;
	if (shine > 0.5) {
		b = pow(max(1.0 - length(UV), 0.0), 2.6) * 0.55;
	}
	ALBEDO = vec3(1.0, 0.5, 0.15) * b * there * 0.6;
}
