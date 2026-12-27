shader_type canvas_item;
render_mode unshaded, skip_vertex_transform;
// Drawn trees, mountains and rocks of the map (ParchmentView): thousands of them, each standing upright at its place in the land.
// INSTANCE_CUSTOM: x, z in the region (m), height (pixels at the size they were set for), which picture.
#include "res://assets/shaders/known_land.gdshaderinc"

uniform mat3 to_screen = mat3(1.0);
uniform float grow = 1.0;
uniform float shown = 1.0;
uniform vec4 pictures[12];
uniform vec2 sheet = vec2(256.0, 64.0);

void vertex() {
	vec2 at = INSTANCE_CUSTOM.xy;
	vec3 q = to_screen * vec3(at, 1.0);
	vec4 from = pictures[int(INSTANCE_CUSTOM.w + 0.5)];
	float tall = INSTANCE_CUSTOM.z * grow;
	VERTEX = q.z > 0.0 ? q.xy / q.z + VERTEX * vec2(tall * from.z / from.w, tall) : vec2(-9999.0);
	UV = (from.xy + UV * from.zw) / sheet;
	COLOR = vec4(1.0, 1.0, 1.0, shown * known_land(at, 0.0));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(mix(c.rgb, vec3(0.93, 0.90, 0.72), 0.32), c.a) * COLOR;
}
