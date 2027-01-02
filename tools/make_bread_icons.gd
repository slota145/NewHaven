extends SceneTree
## Pictures of what the governor bakes; then tools/cut_smithy_icons.py. Used as make_icons.gd.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var box := SubViewport.new()
	box.size = Vector2i(384, 384)
	box.transparent_bg = true
	box.own_world_3d = true
	box.msaa_3d = Viewport.MSAA_4X
	box.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(box)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_energy = 1.7
	box.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0, 0, 0, 0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#cfd6e6")
	world.environment.ambient_light_energy = 0.9
	box.add_child(world)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	box.add_child(cam)
	for one: Array in [["baked_loaf", 0], ["baked_braid", 1], ["baked_pretzel", 2], ["baked_own", 3]]:
		var loaf := BakedLoaf.new(one[1], one[1] != BakedLoaf.OWN)
		if one[1] == BakedLoaf.OWN:
			loaf.brown = Vector2.ONE
			for line: PackedVector2Array in anchor():
				loaf.begin_stroke()
				for p: Vector2 in line:
					loaf.extend(p)
				loaf.end_stroke()
		var rng := RandomNumberGenerator.new()
		rng.seed = 4
		for i: int in 260:
			var p := Vector2(rng.randf_range(-0.24, 0.24), rng.randf_range(-0.18, 0.18))
			if one[1] in [1, 2]:
				loaf.strew(p, 2 - one[1])
		var view := LoafView.new()
		box.add_child(view)
		view.finished(loaf)
		var high := 0.75 if one[1] == 0 else 1.15
		var c := Vector3(0, 0.04, 0)
		cam.size = 0.56
		cam.position = c + Vector3(0, sin(high), cos(high)) * 4.0
		cam.look_at(c, Vector3.UP)
		for i: int in 4:
			await process_frame
		box.get_texture().get_image().save_png(out + "/" + one[0] + ".png")
		view.free()
	quit()


static func anchor() -> Array[PackedVector2Array]:
	var arc := PackedVector2Array()
	for i: int in 25:
		arc.append(Vector2(0, -0.01) + Vector2.from_angle(lerpf(PI * 1.08, PI * 1.92, i / 24.0)) * 0.14)
	var ring := PackedVector2Array()
	for i: int in 17:
		ring.append(Vector2(0, 0.145) + Vector2.from_angle(-PI * 0.5 + TAU * i / 16.0) * 0.04)
	return [arc, PackedVector2Array([Vector2(0, -0.15), Vector2(0, 0.105)]), PackedVector2Array([Vector2(-0.08, 0.06), Vector2(0.08, 0.06)]), ring]
