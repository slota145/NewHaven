// Falling rain: thin streaks in a box around what the camera looks at. They stay in their places in the world while the
// camera moves (the box wraps around them). One mesh, one draw call; everything happens in the vertex shader.
// VERTEX = a random place in the box (0..1), UV = the corner of the streak, COLOR.r = from how much rain on it falls.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float strength = 0.0;
uniform vec3 centre;
uniform vec3 box = vec3(30.0, 24.0, 30.0);
// thicker and longer from afar, so that a streak is about a pixel wide
uniform float size = 1.0;
uniform vec3 tint = vec3(0.72, 0.80, 0.88);
// the building that is open: no rain inside (middle x, z, half width, half depth; 0 = none)
uniform vec4 dry = vec4(0.0);

// a storm blows it along (0..1)
uniform float gale = 0.0;

varying float shown;

void vertex() {
	vec3 at = VERTEX;
	vec2 wind = mix(vec2(0.13, 0.05), vec2(0.62, -0.5), gale);
	float speed = 15.0 + 5.0 * COLOR.g;
	at.y -= TIME * speed * (0.6 + 0.4 * size) / box.y;
	vec3 p = (fract(at - centre / box) - 0.5) * box + centre;
	// slanting: it is blown along as it falls
	p.xz -= wind * (p.y - centre.y);
	vec3 along = normalize(vec3(-wind.x, 1.0, -wind.y));
	vec3 right = normalize(cross(along, CAMERA_POSITION_WORLD - p));
	bool inside = dry.z > 0.0 && abs(p.x - dry.x) < dry.z && abs(p.z - dry.y) < dry.w;
	// right before the lens a drop would be a white bar
	bool close = distance(p, CAMERA_POSITION_WORLD) < 9.0 * size;
	shown = COLOR.r < strength && !inside && !close ? 1.0 : 0.0;
	p += (along * (UV.y - 0.5) * (0.42 + 0.3 * COLOR.b) * size + right * (UV.x - 0.5) * 0.022 * size) * shown;
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(VERTEX, 1.0);
	shown *= 0.5 - 0.35 * abs(UV.y - 0.4);
}

void fragment() {
	ALBEDO = tint;
	ALPHA = shown;
}
