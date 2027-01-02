extends SceneTree
## Pictures of what the governor forges, of the bellows and the grindstone; then tools/cut_smithy_icons.py. Used as make_icons.gd.
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var box := SubViewport.new()
	box.size = Vector2i(384, 384); box.transparent_bg = true; box.own_world_3d = true; box.msaa_3d = Viewport.MSAA_4X
	box.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(box)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-52, -12, 0); sun.light_energy = 2.3; box.add_child(sun)
	var world := WorldEnvironment.new(); world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR; world.environment.background_color = Color(0,0,0,0)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; world.environment.ambient_light_color = Color("#cfd6e6"); world.environment.ambient_light_energy = 1.0
	box.add_child(world)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; box.add_child(cam)
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.vertex_color_is_srgb = true; mat.roughness = 1.0; mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node := MeshInstance3D.new(); node.material_override = mat; box.add_child(node)
	for one: Array in [["forged_hook", 0.75, 1.2], ["forged_shoe", PI * 0.5, 1.3], ["forged_axe", 2.4, 1.1], ["forged_sword", 0.75, 1.2], ["bellows", 0.5, 0.55], ["grindstone", 0.9, 0.35]]:
		var m := MeshBuilder.new()
		if one[0] == "bellows":
			CitizenMeshes.load_of(&"iron_bellows")
			for s: float in [-0.13, 0.13]:
				m.box(Vector3(-0.42, s - 0.025, -0.24), Vector3(0.3, s + 0.025, 0.24), WorkshopModels.LIGHT, true)
				m.box(Vector3(-0.72, s - 0.02, -0.05), Vector3(-0.42, s + 0.02, 0.05), WorkshopModels.PALE, true)
			for i: int in 5:
				var w := 0.2 if i % 2 else 0.235
				m.box(Vector3(-0.4, -0.105 + i * 0.042, -w), Vector3(0.27, -0.063 + i * 0.042, w), Color("#7a4327", 0.0) if i % 2 else Color("#9a5a35", 0.0), true)
			m.box(Vector3(0.28, -0.06, -0.07), Vector3(0.5, 0.06, 0.07), HouseModels.IRON, true)
			m.box(Vector3(0.5, -0.035, -0.035), Vector3(0.72, 0.035, 0.035), HouseModels.IRON, true)
		elif one[0] == "grindstone":
			for x: float in [-0.17, 0.17]:
				for z: float in [-0.25, 0.25]:
					m.box(Vector3(x - 0.04, -0.6, z - 0.05), Vector3(x + 0.04, 0.0, z + 0.05), WorkshopModels.LIGHT, true)
				m.box(Vector3(x - 0.05, -0.1, -0.36), Vector3(x + 0.05, 0.0, 0.36), WorkshopModels.WOOD, true)
			for i: int in 6:
				var t := Transform3D(Basis(Vector3.RIGHT, i * PI / 6.0), Vector3.ZERO)
				var p := MeshBuilder.new(); p.box(Vector3(-0.09, -0.36, -0.1), Vector3(0.09, 0.36, 0.1), Color("#b7b2a6", 0.0) if i % 2 else Color("#a8a397", 0.0), true); m.append(p, t)
			m.box(Vector3(-0.3, -0.035, -0.035), Vector3(0.36, 0.035, 0.035), HouseModels.IRON, true)
		else:
			m.append(ForgedPiece.finished(ForgeWork.FORGED.find(StringName(one[0]))), Transform3D(Basis(Vector3.UP, one[1]), Vector3.ZERO))
		node.mesh = m.build()
		var pitch: float = one[2]
		var turn: float = one[1] if one[0] in ["bellows", "grindstone"] else 0.0
		var c := node.mesh.get_aabb().get_center()
		cam.size = node.mesh.get_aabb().size.length() * 0.95
		cam.position = c + Vector3(sin(turn) * cos(pitch), sin(pitch), cos(turn) * cos(pitch)) * 4.0
		cam.look_at(c, Vector3.UP)
		for i: int in 4: await process_frame
		box.get_texture().get_image().save_png(out + "/" + one[0] + ".png")
	quit()
