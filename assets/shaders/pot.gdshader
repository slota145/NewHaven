// A pot (ThrownPot): a plain tube whose points know their ring (UV.y), pushed out to its real shape here, so that it can change
// all the time. UV.x = around; COLOR.r = 1 inside, COLOR.g = 1 the bottom. Painted dot by dot, before and after the fire.
shader_type spatial;
render_mode cull_disabled;

uniform float radii[25];
uniform float high = 0.2;
uniform float wall = 0.012;
uniform float askew = 0.0;
uniform float wet = 0.0;
uniform float fired = 1.0;
uniform float heat = 20.0;
uniform sampler2D dots : filter_nearest, repeat_enable;
uniform vec3 paints[5] : source_color;
varying float ring;

void vertex() {
	float f = clamp(UV.y, 0.0, 1.0) * 24.0;
	int i = min(int(f), 23);
	float r = mix(radii[i], radii[i + 1], f - float(i));
	float y = UV.y * high;
	if (COLOR.r > 0.5) {
		r = max(r - wall, 0.004);
		y = max(y, 0.014);
	}
	if (COLOR.g > 0.5) {
		r = 0.0;
	}
	ring = UV.y;
	// soft clay leans to one side as it turns
	VERTEX = vec3(VERTEX.x * r + askew * (0.25 + UV.y) * 0.03, y, VERTEX.z * r);
}

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	bool inside = COLOR.r > 0.5;
	float grain = fract(sin(dot(floor(vec2(UV.x * 48.0, ring * 24.0)), vec2(12.98, 78.23))) * 43758.5);
	float line = step(0.5, fract(ring * 12.0));
	vec3 raw = mix(vec3(0.52, 0.31, 0.20), vec3(0.33, 0.155, 0.085), wet) * (0.93 + 0.1 * line);
	vec3 burnt = vec3(0.50, 0.125, 0.05) * (0.88 + 0.14 * grain + 0.06 * line);
	vec3 c = mix(raw, burnt, fired);
	float glaze = 0.0;
	if (!inside) {
		int d = int(texture(dots, vec2(UV.x, ring)).r * 255.0 + 0.5);
		if (d > 0) {
			// before the fire paint is pale and dull
			vec3 p = paints[min(d, 4)];
			c = mix(mix(p, vec3(0.55, 0.5, 0.45), 0.38), p, fired) * (0.95 + 0.08 * grain);
			glaze = fired;
		}
	} else {
		c *= 0.55 + 0.45 * ring;
	}
	float hot = smoothstep(450.0, 1000.0, heat);
	ALBEDO = c * (1.0 - 0.5 * hot);
	EMISSION = vec3(1.0, 0.2, 0.03) * hot * hot * (0.8 + 0.3 * grain);
	ROUGHNESS = mix(mix(0.85, 0.3, wet * (1.0 - fired)), 0.35, glaze);
	METALLIC = 0.0;
}
