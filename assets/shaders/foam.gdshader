// Foam that swims on the waves: the white edge around a hull (a flat mesh), and with `trail` the wake of the ships: voxels
// in a MultiMesh, each left where a ship was. They drift apart, sink and go out by themselves (WakeView writes each only once).
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, skip_vertex_transform, shadows_disabled;
#include "waves.gdshaderinc"

uniform bool trail = false;
uniform float water_y = 0.0;
// seconds of the game's own time, begins again after WakeView.ROUND
uniform float now = 0.0;
const float ROUND = 1024.0;
// so long a voxel is pushed aside (s)
const float PUSH = 4.0;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec2 at = world.xz;
	float up = 0.09;
	if (trail) {
		// custom: when it was left, how long it stays, its speed along x and z; colour: alpha, how high it stands, its size
		float k = mod(now - INSTANCE_CUSTOM.x + ROUND, ROUND) / max(INSTANCE_CUSTOM.y, 0.01);
		vec2 middle = MODEL_MATRIX[3].xz + INSTANCE_CUSTOM.zw * PUSH * (1.0 - exp(-k * INSTANCE_CUSTOM.y / PUSH));
		float left = k < 1.0 ? 1.0 - k : 0.0;
		float size = COLOR.b * smoothstep(0.0, 0.35, left) * step(0.001, left);
		at = middle + VERTEX.xz * size;
		up = 0.03 + VERTEX.y * (0.03 + COLOR.g * left * left);
		COLOR = vec4(vec3(0.92, 0.98, 0.97) * (0.86 + 0.14 * NORMAL.y), COLOR.a * smoothstep(0.0, 0.5, left));
		world.xz = middle;
	}
	float high = waves(world.xz).x * wave_room(textureLod(sea_map, world.xz / region_size, 0.0).rg) * wave_edge(world.xz, CAMERA_POSITION_WORLD);
	VERTEX = (VIEW_MATRIX * vec4(at.x, water_y + high + up, at.y, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));
	ALPHA = COLOR.a;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
