shader_type canvas_item;
render_mode blend_mul, unshaded;
// The map of the coast in ink and watercolour, painted onto the paper below (multiplied, so its grain and the shadows on it stay).
// field: metres to the sea, metres to fresh water, height, wood (CoastChart). The unknown is empty paper.

uniform sampler2D field : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// from pixels of the picture to the map (0..1), a paper lying on a table seen at a slant
uniform mat3 to_map = mat3(1.0);
uniform vec2 picture = vec2(2576.0, 1449.0);
// pixels of the picture to the map: its size, and metres in one of them
uniform vec2 sheet = vec2(1600.0, 1120.0);
uniform float metre = 6.4;
// how far inland people have been
uniform float known = 2100.0;
uniform float top_fade = 0.0;

const vec3 INK = vec3(0.33, 0.21, 0.13);

float noise(vec2 at) {
	return texture(grain, at).r * 2.0 - 1.0;
}

float line(float d, float half_width) {
	return 1.0 - smoothstep(half_width - 0.8, half_width + 0.8, abs(d));
}

void fragment() {
	vec3 q = to_map * vec3(UV * picture, 1.0);
	vec2 uv = q.xy / q.z;
	vec2 p = uv * sheet;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		COLOR = vec4(1.0);
	} else {
		float slow = noise(p / 900.0);
		float middle = noise(p / 340.0 + 0.37);
		float fine = noise(p / 90.0 + 0.11);
		// a hand that is not a ruler
		vec2 shaky = uv + vec2(fine, noise(p / 90.0 + 0.6)) * 2.2 / sheet;
		vec4 f = texture(field, shaky);
		float s = f.r / metre;
		float w = f.g / metre;
		vec3 c;
		float ink = 0.0;
		if (s < 0.0) {
			float d = -s;
			c = mix(vec3(0.66, 0.84, 0.83), vec3(0.76, 0.87, 0.85), smoothstep(0.0, 70.0, d + slow * 25.0));
			c = mix(c, vec3(0.86, 0.92, 0.88), 0.6 * smoothstep(-0.6, 0.9, middle * 0.4 + slow * 1.2));
			// lines that follow the shore
			ink += 0.50 * line(d - 13.0 - fine * 2.0, 1.0) * step(-0.25, middle + fine * 0.5);
			ink += 0.36 * line(d - 25.0 - fine * 3.0, 0.9) * step(-0.05, slow * 1.6 + fine * 0.7);
			ink += 0.26 * line(d - 39.0 - fine * 4.0, 0.8) * step(0.1, middle - fine * 0.6);
			// strokes of the pen along the sea
			float row = floor(p.y / 8.0);
			float where = noise(vec2(p.x / 700.0, row * 0.137));
			ink += 0.34 * line(fract(p.y / 8.0) * 8.0 - 4.0, 0.7) * step(0.16, where) * step(d, 34.0 + 34.0 * where) * step(5.0, d) * step(-0.1, slow);
			// cliffs: the coast is seen from the sea
			float above = texture(field, shaky - vec2(0.0, 12.0 / sheet.y)).r / metre;
			float steep = smoothstep(0.02, 0.12, middle * 0.7 + slow);
			if (above > 0.0 && steep > 0.0) {
				float face = 12.0 * steep;
				float edge = texture(field, shaky - vec2(0.0, face / sheet.y)).r / metre;
				if (edge > 0.0) {
					c = vec3(0.80, 0.66, 0.51) + 0.05 * fine;
					ink = 0.45 * line(fract(p.x / 5.5 + fine * 0.3) * 5.5 - 2.7, 0.7) * step(-0.2, noise(p / 60.0));
				}
				ink = max(ink, line(edge, 1.3) * 0.9);
			}
		} else {
			vec3 green = mix(vec3(0.79, 0.86, 0.60), vec3(0.70, 0.80, 0.53), smoothstep(-0.3, 0.5, middle));
			vec3 ochre = vec3(0.94, 0.86, 0.66);
			c = mix(green, ochre, smoothstep(0.0, 0.45, slow * 1.3 + fine * 0.25 + 0.08));
			c = mix(c, vec3(0.72, 0.79, 0.52), 0.6 * smoothstep(0.0, 0.3, f.a));
			c = mix(c, vec3(0.86, 0.79, 0.66), 0.85 * smoothstep(8.0, 18.0, f.b + fine * 2.0));
			// sand, and the paint gathering at the edge
			c = mix(vec3(0.95, 0.88, 0.70), c, smoothstep(2.0, 12.0, s + fine * 3.0));
			c *= 0.94 + 0.06 * smoothstep(1.0, 9.0, s);
			// tufts of grass
			vec2 cell = floor(p / 23.0);
			vec2 in_cell = fract(p / 23.0) * 23.0 - 11.5;
			float tuft = noise(cell * 0.173);
			if (tuft > 0.18 && s > 16.0 && f.b < 9.0) {
				in_cell += vec2(noise(cell * 0.31), noise(cell * 0.47)) * 9.0;
				float blade = abs(fract(in_cell.x / 3.6 + in_cell.y * 0.05) - 0.5) * 3.6;
				ink += 0.45 * (1.0 - smoothstep(0.4, 1.3, blade)) * step(abs(in_cell.x), 6.0) * step(abs(in_cell.y + abs(in_cell.x) * 0.3), 2.8);
			}
			float wet = 1.0 - smoothstep(-0.7, 0.7, w);
			c = mix(c, vec3(0.62, 0.80, 0.83), wet);
			ink = mix(ink, 0.0, wet);
			ink = max(ink, line(w - 0.4, 0.8) * 0.8);
		}
		ink = max(ink, line(s, 1.7));
		c = mix(c, c * INK, clamp(ink, 0.0, 1.0));
		// what nobody has seen yet is not painted
		float away = max(f.r, 0.0) + (middle * 0.6 + slow) * 900.0;
		float seen = 1.0 - smoothstep(known - 750.0, known, away);
		seen *= smoothstep(0.0, 0.045, uv.x + fine * 0.01) * smoothstep(0.0, 0.03, 1.0 - uv.x + fine * 0.01);
		seen *= smoothstep(0.0, 0.03, 1.0 - uv.y + fine * 0.01) * smoothstep(top_fade - 0.12, top_fade + 0.03, uv.y + fine * 0.03);
		c = mix(vec3(1.0), c, seen);
		COLOR = vec4(c, 1.0);
	}
}
