extends SceneTree
## Pictures of what the governor throws at the wheel; then tools/cut_smithy_icons.py. Used as make_icons.gd.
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
	sun.light_energy = 2.0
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
	for one: Array in [["thrown_bowl", 0, 0.5], ["thrown_jug", 1, 0.22], ["thrown_vase", 2, 0.25], ["thrown_own", 3, 0.35]]:
		var pot := ThrownPot.new(one[1], true)
		if one[1] == ThrownPot.OWN:
			pot.high = 0.3
			for i: int in ThrownPot.RINGS:
				pot.radii[i] = 0.09 + 0.035 * sin(i * 0.75)
			for y: int in ThrownPot.UP:
				for x: int in ThrownPot.AROUND:
					@warning_ignore("integer_division")
					pot.dot(x, y, 1 + (x / 4 + y / 3) % 4)
		else:
			for x: int in ThrownPot.AROUND:
				for y: int in ([3, 4, 20, 21] if one[1] != 2 else [2, 3, 19, 20]) as Array[int]:
					pot.dot(x, y, 2)
				if one[1] == 2:
					pot.dot(x, 11 + absi(x % 8 - 4), 1)
			if one[1] != 2:
				pot.stamp(12, 12, ThrownPot.SHIP if one[1] == 1 else ThrownPot.GULL, 1)
		var view := PotView.new()
		box.add_child(view)
		view.finished(pot)
		var c := Vector3(0.03 if one[1] == 1 else 0.0, pot.high * 0.5, 0)
		cam.size = 0.5
		cam.position = c + Vector3(0, sin(one[2] as float), cos(one[2] as float)) * 4.0
		cam.look_at(c, Vector3.UP)
		for i: int in 4:
			await process_frame
		box.get_texture().get_image().save_png(out + "/" + one[0] + ".png")
		view.free()
	quit()
