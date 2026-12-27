shader_type canvas_item;
render_mode unshaded;
// The land from above as an old map: ink and watercolour on parchment, with mist over what nobody has seen (ParchmentView).
// It is laid exactly over the picture of the land (the same camera), so one melts into the other.
// field: metres to the sea, metres to fresh water, height, wood (LandChart). marks: roads, fields, quays, one pixel a metre.
#include "res://assets/shaders/known_land.gdshaderinc"

uniform sampler2D field : filter_linear, repeat_disable;
// the same of the land far away, coarser; laid where the first one ends
uniform sampler2D far_field : filter_linear, repeat_disable;
uniform vec4 far_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool far_known = false;
uniform sampler2D marks : filter_linear, repeat_disable;
// from the screen to metres in the region
uniform mat3 to_land = mat3(1.0);
uniform vec2 screen = vec2(1280.0, 720.0);
uniform vec4 field_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float land = 128.0;
// metres in a pixel in the middle of the screen
uniform float metre = 1.0;
// how much of the map covers the land, how much of it is drawn yet
uniform float part = 1.0;
uniform float drawn = 1.0;
uniform float time = 0.0;

const vec3 INK = vec3(0.33, 0.21, 0.13);
const vec3 PAPER = vec3(0.945, 0.878, 0.742);

float line(float d, float half_width) {
	return 1.0 - smoothstep(half_width - 0.8, half_width + 0.8, abs(d));
}

vec4 look(vec2 at) {
	if (!far_known) {
		return texture(field, (at - field_rect.xy) / field_rect.zw);
	}
	vec2 q = abs(at - field_rect.xy - field_rect.zw * 0.5) - field_rect.zw * 0.5;
	float beyond = smoothstep(-70.0, -10.0, max(q.x, q.y));
	vec4 near = beyond < 1.0 ? textureLod(field, (at - field_rect.xy) / field_rect.zw, 0.0) : vec4(0.0);
	return beyond > 0.0 ? mix(near, textureLod(far_field, (at - far_rect.xy) / far_rect.zw, 0.0), beyond) : near;
}

// m: metres in a pixel for the grain of the painting; it goes in steps, so that nothing swims while the view rises
vec3 paint(vec2 at, float m) {
	vec2 p = at / m;
	float slow = noise(p / 900.0);
	float middle = noise(p / 340.0 + 0.37);
	float fine = noise(p / 90.0 + 0.11);
	// a hand that is not a ruler
	at += vec2(fine, noise(p / 90.0 + 0.6)) * 2.2 * metre;
	vec4 f = look(at);
	float s = f.r / metre;
	float w = f.g / metre;
	vec3 c;
	float ink = 0.0;
	if (s < 0.0) {
		float d = -s;
		c = mix(vec3(0.66, 0.84, 0.83), vec3(0.76, 0.87, 0.85), smoothstep(0.0, 70.0, d + slow * 25.0));
		c = mix(c, vec3(0.86, 0.92, 0.88), 0.6 * smoothstep(-0.6, 0.9, middle * 0.4 + slow * 1.2));
		ink += 0.50 * line(d - 13.0 - fine * 2.0, 1.0) * step(-0.25, middle + fine * 0.5);
		ink += 0.36 * line(d - 25.0 - fine * 3.0, 0.9) * step(-0.05, slow * 1.6 + fine * 0.7);
		ink += 0.26 * line(d - 39.0 - fine * 4.0, 0.8) * step(0.1, middle - fine * 0.6);
		float row = floor(p.y / 8.0);
		float where = noise(vec2(p.x / 700.0, row * 0.137));
		ink += 0.34 * line(fract(p.y / 8.0) * 8.0 - 4.0, 0.7) * step(0.16, where) * step(d, 34.0 + 34.0 * where) * step(5.0, d) * step(-0.1, slow);
		float above = look(at - vec2(0.0, 12.0 * metre)).r;
		float steep = smoothstep(0.02, 0.12, middle * 0.7 + slow);
		if (above > 0.0 && steep > 0.0) {
			float edge = look(at - vec2(0.0, 12.0 * steep * metre)).r / metre;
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
		c = mix(vec3(0.95, 0.88, 0.70), c, smoothstep(2.0, 12.0, s + fine * 3.0));
		c *= 0.94 + 0.06 * smoothstep(1.0, 9.0, s);
		vec2 cell = floor(p / 23.0);
		vec2 in_cell = fract(p / 23.0) * 23.0 - 11.5;
		if (noise(cell * 0.173) > 0.18 && s > 16.0 && f.b < 9.0) {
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
	// what the settlers have made
	vec3 made = texture(marks, at / land).rgb * step(0.0, min(at.x, at.y)) * step(max(at.x, at.y), land);
	float soft = clamp(metre * 0.7, 0.12, 0.5);
	float road = smoothstep(0.5 - soft, 0.5 + soft, made.r);
	float crop = smoothstep(0.5 - soft, 0.5 + soft, made.g);
	float stone = smoothstep(0.5 - soft, 0.5 + soft, made.b);
	c = mix(c, vec3(0.93, 0.76, 0.42), crop);
	ink = mix(ink, 0.32 * line(fract((p.x + p.y) / 6.0) * 6.0 - 3.0, 0.7) * step(-0.35, middle + fine), crop);
	c = mix(c, vec3(0.93, 0.85, 0.67), road);
	c = mix(c, vec3(0.78, 0.74, 0.67), stone);
	ink = mix(ink, 0.0, max(road, stone));
	ink = max(ink, 0.75 * max(max(line((made.r - 0.5) / (soft * 0.8), 0.8) * 0.7, line((made.g - 0.5) / (soft * 0.8), 0.8) * 0.8), line((made.b - 0.5) / (soft * 0.8), 0.8)) * step(0.02, made.r + made.g + made.b));
	// the border of the land one can build on
	vec2 q = abs(at - land * 0.5) - land * 0.5;
	float border = max(q.x, q.y) / metre;
	float along = (q.x > q.y ? at.y : at.x) / m;
	c = mix(c, vec3(0.62, 0.42, 0.16), 0.55 * line(border, 0.9) * step(0.42, fract(along / 15.0)));
	return mix(c, c * INK, clamp(ink, 0.0, 1.0));
}

void fragment() {
	vec3 q = to_land * vec3(UV * screen, 1.0);
	vec2 at = q.xy / q.z;
	float octave = log2(metre);
	float low = floor(octave);
	float next = smoothstep(0.35, 0.65, octave - low);
	float m = exp2(low);
	vec3 c = next < 1.0 ? paint(at, m) : vec3(0.0);
	if (next > 0.0) {
		c = mix(c, paint(at, m * 2.0), next);
	}
	vec2 p = at / m;
	float grain_here = mix(noise(p / 120.0) + 0.5 * noise(p / 37.0), noise(p / 240.0) + 0.5 * noise(p / 74.0), next);
	vec3 paper = PAPER * (1.0 + 0.035 * grain_here * vec3(0.7, 1.0, 1.5));
	// painted onto the paper: its colour shines through
	c = paper * mix(vec3(1.0), c * 1.06, drawn);
	// the mist drifts slowly over the edge of the known
	float seen = known_land(at, time);
	vec2 wind = vec2(time * 0.011, time * 0.004);
	float cloud = noise(at / 5200.0 + wind * 0.4) + 0.5 * noise(at / 2300.0 - wind * 0.7) + 0.2 * noise(at / 900.0 + wind);
	vec3 mist = mix(paper * vec3(0.975, 0.97, 0.97), vec3(0.972, 0.945, 0.88), smoothstep(-0.7, 0.8, cloud));
	// curls of it, drawn with a thin pen
	float bent = noise(at / 3100.0 - wind * 0.5) * 3.0;
	float curl = line((fract(bent) - 0.5) / max(fwidth(bent), 0.0001), 0.6) * step(0.05, cloud);
	mist = mix(mist, vec3(0.74, 0.67, 0.56), 0.28 * curl);
	c = mix(mist, c, seen);
	// old paper is darker at its edges
	vec2 rim = abs(UV - 0.5) * 2.0;
	c *= mix(vec3(1.0), vec3(0.84, 0.74, 0.60), smoothstep(0.78, 1.55, length(rim * vec2(1.0, 0.95)) + 0.05 * grain_here));
	// the land gives way to the drawing in blots
	float blot = 0.5 + 0.5 * clamp(noise(UV * vec2(screen.x / screen.y, 1.0) * 0.8) * 1.3 + noise(UV * 3.1) * 0.5, -1.0, 1.0);
	COLOR = vec4(c, smoothstep(blot * 0.75, blot * 0.75 + 0.25, part));
}
