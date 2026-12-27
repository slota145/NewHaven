shader_type canvas_item;
// Everything on the captain's table that lies on the map or around it: the same picture as below, with a hole where the paper is free.
uniform sampler2D paper : filter_linear, repeat_disable;
// the part of this picture that the paper mask covers: from, size (0..1)
uniform vec2 from_at = vec2(0.0);
uniform vec2 part = vec2(1.0);

void fragment() {
	vec2 at = (UV - from_at) / part;
	float free = (at.x < 0.0 || at.x > 1.0) ? 0.0 : texture(paper, at).r;
	COLOR.a *= 1.0 - free;
}
