// Water: turquoise shallows to a deep blue sea by the depth of the bed, foam breaking at the shore and at
// walls and posts standing in it, slow swells and glints, all in 20 cm voxels. The bed shows through where it
// is shallow (terrain.gdshader darkens what is deep under water). Kept simple for the Mobile renderer.
shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform float wave_height = 0.04;
// one texel per cell: red = depth / 10 m, green = way to the nearest shore / 8 m; around the region the same
// values are in COLOR.rg
uniform sampler2D sea_map : filter_linear, repeat_disable, hint_default_white;
uniform float region_size = 1.0;
// how hard it rains, 0..1
uniform float rain = 0.0;
// a storm, 0..1: high dark waves with white crests on the open water, broad surf
uniform float gale = 0.0;

varying vec3 world_pos;

vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float inside(vec2 at) {
	vec2 d = min(at, 1.0 - at);
	return step(0.0, min(d.x, d.y));
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// flat at the region's edge, where bigger blocks of water join it
	vec2 at = world_pos.xz / region_size;
	vec2 d = min(at, 1.0 - at) * region_size;
	float calm = clamp(min(d.x, d.y) / 6.0, 0.0, 1.0);
	VERTEX.y += (sin(TIME * 1.3 + world_pos.x * 0.8 + world_pos.z * 0.55) * wave_height
		+ sin(TIME * 0.9 - world_pos.z * 0.9) * wave_height * 0.5) * calm;
	if (gale > 0.0) {
		// where there is room for them: not in the river nor right by a wall
		float room = smoothstep(0.25, 1.0, textureLod(sea_map, at, 0.0).g);
		VERTEX.y += (sin(TIME * 1.7 - world_pos.z * 0.62 + world_pos.x * 0.21) * 0.2 + sin(TIME * 2.3 - world_pos.z * 0.4 - world_pos.x * 0.5) * 0.12) * gale * room * calm;
	}
}

void fragment() {
	vec2 voxel = (floor(world_pos.xz * 5.0) + 0.5) / 5.0;
	vec2 at = voxel / region_size;
	vec2 sea = mix(COLOR.rg, texture(sea_map, at).rg, inside(world_pos.xz / region_size));
	float depth = sea.r * 10.0;
	float shore = sea.g * 8.0;
	// single voxels only near the camera: from afar they would flicker
	float near = 1.0 - smoothstep(35.0, 100.0, -VERTEX.z);
	float h = hash(voxel);

	vec3 col = mix(vec3(0.56, 0.83, 0.80), vec3(0.27, 0.68, 0.73), smoothstep(0.3, 1.8, depth));
	col = mix(col, vec3(0.13, 0.46, 0.58), smoothstep(1.5, 4.5, depth));
	col = mix(col, vec3(0.08, 0.28, 0.43), smoothstep(4.0, 9.0, depth));

	// long swells coming in from the sea
	float bend = sin(voxel.x * 0.11 + TIME * 0.12) * 2.0 + sin(voxel.x * 0.31) * 0.7;
	float swell = sin((voxel.y + bend) * 0.55 - TIME * 0.7) * sin(voxel.x * 0.17 + voxel.y * 0.08 + TIME * 0.2);
	col *= 1.0 + 0.07 * swell + 0.03 * (h - 0.5) * near;
	// little crests on the open water
	float gusts = sin(voxel.x * 0.071 + voxel.y * 0.043 + TIME * 0.11) * sin(voxel.y * 0.057 - voxel.x * 0.029 - TIME * 0.07)
		+ 0.35 * sin(voxel.x * 0.9 + voxel.y * 0.37);
	float crest = step(0.9, swell) * step(0.62, h) * step(0.35, gusts) * smoothstep(2.5, 5.0, depth);
	if (gale > 0.0) {
		// rollers one behind the other, their tops torn into foam
		float row = sin((voxel.y + bend * 1.6) * 0.62 - TIME * 1.7) + 0.55 * sin(voxel.x * 0.23 + voxel.y * 0.15 - TIME * 0.8) + 0.4 * sin(voxel.x * 0.51 - TIME * 0.6);
		col = mix(col, col * vec3(0.50, 0.62, 0.66) + vec3(0.02, 0.035, 0.035), gale * 0.85);
		col *= 1.0 + 0.16 * row * gale;
		float torn = step(1.22 - 0.35 * h, row) * step(0.28, hash(voxel + floor(TIME * 3.0)));
		crest = max(crest, torn * smoothstep(1.2, 3.0, depth) * step(1.02 - gale, h) * 1.4);
	}
	// glints
	float glint = sin(TIME * 2.0 + voxel.x * 3.1 + voxel.y * 2.3) * sin(TIME * 1.7 - voxel.y * 2.7);
	col += vec3(0.05) * smoothstep(0.6, 1.0, glint) * near;

	if (rain > 0.0) {
		// greyer under the clouds, and pricked by drops: rings of 20 cm voxels
		col = mix(col, vec3(dot(col, vec3(0.33))) * vec3(0.92, 1.0, 1.05), 0.35 * min(rain * 2.0, 1.0));
		vec2 place = floor(voxel);
		float turn = TIME * 1.4 + hash(place) * 7.0;
		float age = fract(turn);
		vec2 middle = place + 0.25 + 0.5 * vec2(hash(place + floor(turn)), hash(place - floor(turn)));
		float ring = step(abs(distance(voxel, middle) - age * 0.55), 0.1) * (1.0 - age);
		col += 0.16 * ring * step(hash(place + 0.5 + floor(turn)), 0.2 + 0.7 * rain) * near;
	}

	// foam: a ragged edge at the shore and lines of surf running up to it
	float ragged = 0.35 * sin(TIME * 0.9 + voxel.x * 0.7 + voxel.y * 0.5) + 0.7 * (h - 0.5);
	float deep = smoothstep(1.5, 3.0, depth);
	// by a wall in deep water only a thin line along it (the wall is half a metre from the middle of its cell)
	float foam = mix(1.0 - step(0.75 + ragged * 0.6, shore), step(0.42, shore) * (1.0 - step(0.62 + ragged * 0.25, shore)), step(0.5, deep));
	float surf = fract((shore + TIME * 0.35 + 0.3 * sin(voxel.x * 0.4 + voxel.y * 0.3)) / 3.2);
	foam = max(foam, step(surf, 0.1) * step(0.35, h) * (1.0 - smoothstep(3.0, 6.0, shore)) * step(0.3, depth) * (1.0 - deep) * 0.8);
	if (gale > 0.0) {
		foam = max(foam, step(surf, 0.1 + 0.3 * gale) * step(0.25, h) * (1.0 - smoothstep(4.0, 7.5, shore)) * step(0.2, depth) * (1.0 - deep) * gale);
	}
	foam = max(foam, crest * 0.6);
	col = mix(col, vec3(0.90, 0.96, 0.95), foam * 0.8);

	ALBEDO = to_linear(clamp(col, 0.0, 1.0));
	ALPHA = mix(mix(0.5, 0.86, smoothstep(0.3, 6.0, depth)), 0.95, foam);
	// every voxel leans a little its own way: the sun breaks up into glitter instead of one white spot
	float lean = (0.07 + 0.03 * sin(TIME * 1.5 + h * 40.0)) * near;
	vec3 normal = normalize(vec3((h - 0.5) * lean * 2.0, 1.0, (hash(voxel + 9.0) - 0.5) * lean * 2.0 + 0.05 * swell));
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = 0.55;
	SPECULAR = 0.2;
}
