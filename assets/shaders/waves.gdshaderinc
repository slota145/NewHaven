// The waves of the sea, the same for the water and for all that swims on it: src/view/world/waves.gd has the numbers and
// works out the same sum for the ships.

// one texel per cell: red = depth / 10 m, green = way to the nearest shore / 8 m
uniform sampler2D sea_map : filter_linear, repeat_disable, hint_default_white;
uniform float region_size = 1.0;
// seconds, begins again after Waves.ROUND
uniform float sea_time = 0.0;
// a storm, 0..1: high dark waves with white crests on the open water, broad surf
uniform float gale = 0.0;
// each wave: where it goes (radians per metre along x and z), how fast (radians per second), how high (m)
uniform vec4 wave_a = vec4(0.0);
uniform vec4 wave_b = vec4(0.0);
uniform vec4 wave_c = vec4(0.0);

// 1 on the open sea (Waves.open): no region, no shore
uniform float open_sea = 0.0;

// How much room waves have: low in the river and by the walls of the harbour. sea: a texel of sea_map
float wave_room(vec2 sea) {
	return (0.22 + 0.78 * smoothstep(0.15, 1.0, sea.g)) * smoothstep(0.02, 0.16, sea.r) * (1.0 + 1.7 * gale * (1.0 - open_sea));
}

// How high the water stands there and how steep it is (along x and z), with room for full waves.
vec3 waves(vec2 p) {
	float a = dot(p, wave_a.xy) - sea_time * wave_a.z;
	float b = dot(p, wave_b.xy) - sea_time * wave_b.z;
	float c = dot(p, wave_c.xy) - sea_time * wave_c.z;
	return vec3(sin(a) * wave_a.w + sin(b) * wave_b.w + sin(c) * wave_c.w,
		cos(a) * wave_a.w * wave_a.xy + cos(b) * wave_b.w * wave_b.xy + cos(c) * wave_c.w * wave_c.xy);
}

// Flat at the region's edge, where bigger blocks of water join it, and far away, where the land is drawn in bigger blocks.
float wave_edge(vec2 p, vec3 eye) {
	if (open_sea > 0.5) {
		return 1.0 - smoothstep(420.0, 900.0, distance(p, eye.xz));
	}
	vec2 at = min(p, region_size - p);
	return clamp(min(at.x, at.y) / 6.0, 0.0, 1.0) * (1.0 - smoothstep(75.0, 115.0, distance(p, eye.xz)));
}
