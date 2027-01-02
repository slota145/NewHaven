// Ground, trees and (later) buildings: flat vertex colours with a 10 cm voxel pattern and the seasons.
// COLOR.rgb = base colour, COLOR.a = how the season treats it (see TerrainDef.vegetation):
//   0 = not alive, 0.03 = red-hot (always shines), 0.1 = window or lantern (shines with `glow`), 0.25 = not alive and under a roof (no snow), 0.5 = evergreen (snow only), 0.75 = grass (mild), 1 = leaves (strong autumn colours).
// For MultiMesh trees INSTANCE_CUSTOM.rgb tints the foliage of each tree.
shader_type spatial;
render_mode cull_back;

// 0 spring, 1 summer, 2 autumn, 3 winter; fractional while blending into the next season.
uniform float season = 1.0;
uniform bool use_instance_tint = false;
// ground only: how worn each cell is by walking (red, 0..1) and dirt roads (green), and where
// puddles gather (blue: 0 = never), one texel per 1 m cell; and the
// region's size
uniform sampler2D wear_map : filter_linear, repeat_disable, hint_default_black;
uniform float region_size = 0.0;
// after rain (RainView): how wet everything is, how hard it rains now, and the sky that puddles mirror
uniform float wet = 0.0;
uniform float rain = 0.0;
uniform vec3 sky = vec3(0.6, 0.7, 0.78);
// surface of the water: what is under it fades into the deep
uniform float water_y = 1.9;
// how brightly windows shine (the material of buildings where somebody is up in the dark)
uniform float glow = 0.0;
uniform vec3 snow_color : source_color = vec3(0.94, 0.95, 0.97);

// trees only: a storm, 0..1
uniform float gale = 0.0;

#ifdef HOLES
// trees while somebody walks (RegionView.see_through): what stands between the eye and them fades, cube by cube
uniform vec3 eye = vec3(0.0);
uniform vec3 who = vec3(0.0);
// how wide the hole is at the figure: small while they work at a tree
uniform float room = 1.15;
#endif

varying vec3 world_pos;
varying vec3 world_normal;

// vertex colours are written in sRGB (palette values); lighting works in linear space
vec3 to_linear(vec3 c) {
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

// 1 at the season's centre, 0 one season away (wraps around the year).
float season_weight(float centre) {
	float d = abs(season - centre);
	d = min(d, 4.0 - d);
	return clamp(1.0 - d, 0.0, 1.0);
}

void vertex() {
	if (use_instance_tint) {
		COLOR.rgb = mix(COLOR.rgb, COLOR.rgb * INSTANCE_CUSTOM.rgb, step(0.4, COLOR.a));
	}
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (gale > 0.0) {
		// trees bend away from the sea and shake; the pattern on them stays where it is
		float high = max(VERTEX.y - 0.8, 0.0);
		vec3 root = MODEL_MATRIX[3].xyz;
		float gust = 0.6 + 0.4 * sin(TIME * 0.9 + root.x * 0.07 - root.z * 0.09);
		float lean = high * high * 0.016 * gale * (gust + 0.35 * sin(TIME * 5.0 + root.x * 1.3 + root.z * 0.7));
		VERTEX += (inverse(MODEL_MATRIX) * vec4(-lean * 0.75, 0.0, -lean * 0.65, 0.0)).xyz;
	}
}

void fragment() {
	vec3 col = COLOR.rgb;
	float veg = COLOR.a;
	// a 10 cm voxel pattern: every voxel slightly lighter or darker
	vec3 voxel = floor(world_pos * 10.0 - world_normal * 0.05);
	float h = hash(voxel);
#ifdef HOLES
	{
		vec3 way = who - eye;
		float along = dot(world_pos - eye, way) / max(dot(way, way), 0.01);
		float off = distance(world_pos, eye + way * clamp(along, 0.0, 1.0));
		// wide before the camera, narrow at the figure; the edge is ragged in cubes of 20 cm
		float r = mix(1.9, room, clamp(along, 0.0, 1.0));
		// the tree they work at stays whole: what lies low, and what is right beside them
		bool stays = room < 1.0 && (along > 0.68 || world_pos.y < who.y - 0.3) || world_pos.y < who.y - 0.55;
		if (!stays && off < r + 0.45 * hash(floor(world_pos * 5.0 - world_normal * 0.05))) discard;
	}
#endif
	col *= 0.92 + 0.16 * h;

	// trodden ground: voxel by voxel the grass gives way to bare earth
	float under_roof = step(0.2, veg) * step(veg, 0.3);  // inside buildings no snow falls
	float bare = 0.0;
	float pool = 0.0;
	if (region_size > 0.0 && world_normal.y > 0.5) {
		// the ground is drawn in big slabs: every metre of it a little lighter or darker
		col *= 0.95 + 0.1 * hash(vec3(floor(world_pos.xz), 7.0));
	}
	if (region_size > 0.0 && veg > 0.4 && world_normal.y > 0.5) {
		vec2 at = (voxel.xz + 0.5) / 10.0 / region_size;
		vec3 ground = texture(wear_map, at).rgb;
		float worn = ground.r;
		if (worn > 0.08) {
			bare = smoothstep(0.0, 0.16, worn - 0.08 - 0.42 * hash(voxel + 17.0));
			vec3 earth = vec3(0.61, 0.44, 0.28) * (0.88 + 0.2 * h);
			col = mix(col, earth, bare);
		}
		// a road: packed gravel with a slightly ragged edge
		float road = 0.0;
		if (ground.g > 0.38) {
			road = step(0.38 + 0.24 * hash(voxel + 5.0), ground.g);
			float stone = hash(voxel + 31.0);
			vec3 gravel = mix(vec3(0.66, 0.54, 0.38), vec3(0.62, 0.59, 0.53), step(0.72, stone)) * (0.88 + 0.2 * h);
			col = mix(col, gravel, road);
			bare = max(bare, road);
		}
		// bare earth holds the water better than grass
		if (wet > 0.05) pool = step(0.05, ground.b) * step(1.08 - 0.5 * wet, ground.b + 0.16 * max(road, min(worn * 1.5, 1.0)) + 0.05 * (hash(voxel + 3.0) - 0.5)) * step(0.05, wet);
		veg *= 1.0 - bare;
	}

	float spring = season_weight(0.0);
	float autumn = season_weight(2.0);
	float winter = season_weight(3.0);
	float seasonal = step(0.6, veg);          // grass and leaves
	float leaves = step(0.9, veg);            // leaves only
	// spring: fresher, brighter green
	col = mix(col, col * vec3(1.05, 1.15, 0.85), spring * seasonal);
	// autumn: leaves orange / yellow / red per voxel, grass towards ochre
	vec3 fall = h < 0.33 ? vec3(0.83, 0.35, 0.12) : (h < 0.66 ? vec3(0.91, 0.54, 0.17) : vec3(0.95, 0.73, 0.2));
	col = mix(col, fall * (0.85 + 0.15 * h), autumn * leaves * 0.85);
	vec3 dry_grass = vec3(0.72, 0.62, 0.25) * (0.9 + 0.2 * h);
	col = mix(col, dry_grass, autumn * seasonal * (1.0 - leaves) * 0.7);
	// winter: snow on everything that faces up
	float up = smoothstep(0.55, 0.85, world_normal.y);
	col = mix(col, snow_color * (0.96 + 0.04 * h), winter * up * (1.0 - 0.55 * bare) * (1.0 - under_roof));

	float shine = 0.0;
	if (wet > 0.0) {
		float soaked = wet * (1.0 - under_roof);
		col *= 1.0 - soaked * mix(0.12, 0.24, up);
		shine = soaked * up * 0.5;
		if (pool > 0.5) {
			// a piece of the sky, with the voxels of the bottom still showing a little
			col = mix(col * 0.6, sky * (0.95 + 0.08 * h), 0.62);
			shine = 1.0;
		}
		if (rain > 0.0) {
			float near = 1.0 - smoothstep(30.0, 60.0, -VERTEX.z);
			// rings in the puddles, and drops bursting everywhere else
			vec2 place = floor(voxel.xz / 5.0);
			float turn = TIME * 1.3 + hash(place.xyy) * 9.0;
			float age = fract(turn);
			vec2 middle = (place + 0.3 + 0.4 * vec2(hash(vec3(place, floor(turn))), hash(vec3(floor(turn), place)))) * 5.0;
			float ring = step(abs(distance(voxel.xz + 0.5, middle) - age * 3.2), 0.5) * (1.0 - age) * step(hash(place.yxx + floor(turn)), 0.3 + rain);
			float burst = step(1.0 - 0.009 * rain, hash(voxel + floor(TIME * 9.0) * 0.37)) * up * (1.0 - under_roof);
			col += (pool * ring * 0.22 + (1.0 - pool) * burst * 0.13) * near;
		}
	}

	float under = water_y - world_pos.y;
	if (under > 0.0) {
		// green with algae at the surface of walls and posts, darker and bluer further down
		col = COLOR.rgb * (0.92 + 0.16 * h);
		float algae = (1.0 - smoothstep(0.0, 1.2, under + 0.5 * h)) * (1.0 - step(0.5, world_normal.y));
		col = mix(col, vec3(0.30, 0.42, 0.22) * (0.8 + 0.4 * h), algae * 0.6);
		float light = sin(world_pos.x * 1.9 + TIME * 0.8 + sin(world_pos.z * 1.3)) * sin(world_pos.z * 2.1 - TIME * 0.6);
		col += vec3(0.10, 0.12, 0.09) * smoothstep(0.55, 0.95, light) * exp(-under * 0.6);
		col = mix(col * vec3(0.72, 0.95, 0.93), vec3(0.06, 0.24, 0.34), 1.0 - exp(-under * 0.32));
	}

	ALBEDO = to_linear(col);
	float lamp = step(0.05, COLOR.a) * step(COLOR.a, 0.15) * glow;
	// coloured panes shine in their own colour, plain ones and lanterns in that of the fire
	float strong = max(COLOR.r, max(COLOR.g, COLOR.b));
	vec3 fire = mix(vec3(1.0, 0.55, 0.16), COLOR.rgb * COLOR.rgb * 1.5, 0.75 * step(0.55, strong) * step(strong, 0.92));
	EMISSION = fire * (0.75 + 0.35 * h) * lamp;
	EMISSION += COLOR.rgb * COLOR.rgb * (0.65 + 0.3 * h) * step(0.02, COLOR.a) * step(COLOR.a, 0.045);
	ROUGHNESS = mix(0.95, 0.55, shine);
	SPECULAR = mix(0.2, 0.25, shine);
}
