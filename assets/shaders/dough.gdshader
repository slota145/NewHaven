// Dough and bread (LoafView): a dome (COLOR.r = 1; UV.y = how far from its middle) or ropes that are built where they lie. Raw it is
// pale, in the oven each side gets brown by itself, cuts open and show what is inside.
shader_type spatial;
render_mode cull_disabled;

uniform vec2 brown = vec2(0.0);
uniform float swell = 0.0;
uniform float radius = 0.175;
uniform float high = 0.105;
uniform float lumps = 0.0;
uniform float floury = 0.0;
uniform float heat = 0.0;
uniform bool cut = false;
uniform sampler2D cuts : filter_nearest, repeat_disable;
varying vec3 at;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	if (COLOR.r > 0.5) {
		float t = UV.y;
		float far = t;
		float y = sqrt(max(1.0 - pow(t, 2.6), 0.0));
		if (COLOR.g > 0.5) {
			far = 0.0;
			y = 0.0;
		}
		vec2 way = vec2(cos(UV.x * TAU), sin(UV.x * TAU));
		float lump = lumps * (hash(floor(vec3(way * 3.0 + 9.0, t * 5.0))) - 0.5);
		VERTEX = vec3(way.x * far * (radius + swell + lump * 0.05), y * (high + swell + lump * 0.05), way.y * far * (radius + swell + lump * 0.05));
	} else {
		VERTEX += NORMAL * swell;
		VERTEX.y = max(VERTEX.y, 0.0);
	}
	at = VERTEX;
}

vec3 crust(float b) {
	vec3 c = mix(vec3(0.84, 0.59, 0.31), vec3(0.58, 0.215, 0.042), smoothstep(0.1, 0.8, b));
	c = mix(c, vec3(0.25, 0.066, 0.014), smoothstep(0.85, 1.45, b));
	return mix(c, vec3(0.03, 0.022, 0.018), smoothstep(1.4, 1.9, b));
}

void fragment() {
	NORMAL = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	float grain = hash(floor(at * 70.0 + 0.01));
	float b = mix(brown.x, brown.y, smoothstep(-0.1, 0.1, at.x));
	// the top gets more of it than the sides
	b *= 0.72 + 0.36 * smoothstep(0.0, 0.075, at.y) + 0.14 * (grain - 0.5);
	vec3 c = crust(b) * (0.94 + 0.1 * grain);
	float flour = step(1.0 - 0.55 * floury, hash(floor(at * 90.0 + 5.01)));
	c = mix(c, vec3(0.90, 0.86, 0.78), flour * 0.75 * (1.0 - 0.5 * smoothstep(1.2, 1.8, b)));
	if (cut && COLOR.r > 0.5) {
		vec2 uv = at.xz / (2.0 * (radius + swell)) + 0.5;
		float one = texture(cuts, uv).r;
		float px = 1.0 / 48.0;
		float wide = max(max(texture(cuts, uv + vec2(px, 0.0)).r, texture(cuts, uv - vec2(px, 0.0)).r), max(texture(cuts, uv + vec2(0.0, px)).r, texture(cuts, uv - vec2(0.0, px)).r));
		float opened = smoothstep(0.25, 0.7, b);
		vec3 crumb = mix(vec3(0.88, 0.60, 0.30), crust(b * 0.55), 0.45);
		c = mix(c, mix(vec3(0.42, 0.29, 0.16), crumb, opened), one);
		c = mix(c, mix(c, crumb * 0.93, opened), wide * (1.0 - one));
	}
	ALBEDO = c;
	EMISSION = vec3(1.0, 0.3, 0.06) * heat * (0.05 + 0.03 * grain);
	ROUGHNESS = mix(0.95, 0.6, smoothstep(0.4, 1.0, b) * (1.0 - flour));
	METALLIC = 0.0;
}
