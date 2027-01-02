class_name CitizenMeshes
extends RefCounted
## What belongs to people: the boat they cross water in, loads for their arms, and the camp's tent and fire.
## The people themselves are in PersonMeshes.

static func boat() -> ArrayMesh:
	var b := MeshBuilder.new()
	var wood := Color("#7a5232", 0.0)
	var light := Color("#9c6e45", 0.0)
	b.box(Vector3(-0.45, -0.1, -1.0), Vector3(0.45, 0.05, 1.0), wood)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.5 - 0.06, -0.1, -1.0), Vector3(side * 0.5 + 0.06, 0.35, 1.0), light)
	b.box(Vector3(-0.45, -0.1, -1.1), Vector3(0.45, 0.35, -0.98), light)
	b.box(Vector3(-0.35, -0.05, 1.0), Vector3(0.35, 0.38, 1.2), light, true)
	b.box(Vector3(-0.15, 0.0, 1.2), Vector3(0.15, 0.42, 1.4), wood, true)
	return b.build()


## The terrain material reads the alpha of a colour as something green.
static func _plain(b: MeshBuilder) -> void:
	for i: int in b.colors.size():
		b.colors[i].a = 0.0


## What somebody carries in their arms, around the middle of the load.
## How a load of a good stands on a quay or a deck: a horse travels in a box and looks out of it.
static func piece_of(good: StringName) -> ArrayMesh:
	return load_of(&"horse_box" if good == HorseKeeping.HORSE else good)


## So many pieces for so much of a good.
static func pieces_of(good: StringName, n: int) -> int:
	return n if good == HorseKeeping.HORSE else ceili(n / float(CargoView.PER_LOAD))


## In a crate from a ship: the goods look out at the top.
static func _crated(good: StringName) -> ArrayMesh:
	var b := MeshBuilder.new()
	OrchardModels.crate(b, Vector3(0, -0.14, 0), false)
	var inside := load_of(good)
	var box := inside.get_aabb()
	var small := minf(minf(0.74 / box.size.x, 0.34 / box.size.z), minf(0.34 / box.size.y, 1.0))
	var low := maxf(-0.09, 0.16 - box.size.y * small * 0.6)
	var out := SurfaceTool.new()
	out.append_from(b.build(), 0, Transform3D.IDENTITY)
	var middle := box.get_center() * small
	out.append_from(inside, 0, Transform3D(Basis.from_scale(Vector3.ONE * small), Vector3(-middle.x, low - box.position.y * small, -middle.z)))
	return out.commit()


## Things at work with a left and a right side: in a mirrored building they are mirrored too ("flipped_" before the name).
const SIDED: Array[StringName] = [&"forge_embers", &"iron_bellows", &"iron_folds", &"iron_fire", &"iron_stream", &"tar_turf0", &"tar_turf1", &"tar_turf2", &"tar_turf3"]


static func load_of(good: StringName) -> ArrayMesh:
	if good in [&"blue_coat", &"blue_coat_hanging", &"blue_coat_open", &"blue_coat_lap"]:
		return DyeWork.in_blue(load_of(StringName(good.trim_prefix("blue_"))))
	if good.begins_with("flipped_"):
		return BuildingModels.mirrored(load_of(StringName(good.trim_prefix("flipped_"))), false)
	if good.begins_with("crated_"):
		return _crated(StringName(good.trim_prefix("crated_")))
	var b := MeshBuilder.new()
	match good:
		&"wood":
			for at: Vector2 in [Vector2(-0.1, -0.08), Vector2(0.1, -0.08), Vector2(0.0, 0.1)]:
				b.box(Vector3(-0.6, at.y - 0.09, at.x - 0.09), Vector3(0.6, at.y + 0.09, at.x + 0.09), Color("#6b4a2e", 0.0))
				b.box(Vector3(-0.61, at.y - 0.06, at.x - 0.06), Vector3(0.61, at.y + 0.06, at.x + 0.06), Color("#d9b27c", 0.0), true)
		&"planks":
			for i: int in 4:
				b.box(Vector3(-0.75, -0.12 + i * 0.07, -0.16), Vector3(0.75, -0.07 + i * 0.07, 0.16), Color("#d8ab66", 0.0), true)
		&"long_plank":
			return ShipyardModels.plank_mesh()
		&"crate_apples", &"crate_apples_empty":
			OrchardModels.crate(b, Vector3(0, -0.12, 0), good == &"crate_apples")
		&"ladder":
			return OrchardModels.ladder()
		&"ladder_flat":
			# folded, along z; the middle is the origin
			for y: float in [-0.2, 0.2]:
				b.box(Vector3(-0.035, y - 0.03, -0.72), Vector3(0.035, y + 0.03, 0.72), OrchardModels.WOOD, true)
			for i: int in 5:
				b.box(Vector3(-0.05, -0.2, -0.56 + i * 0.28), Vector3(0.05, 0.2, -0.52 + i * 0.28), OrchardModels.WOOD_LIGHT, true)
		&"hops":
			return HopModels.basket().build()
		&"hops_half":
			return HopModels.basket(0.45).build()
		&"stilt_left":
			return HopModels.stilt(-1.0)
		&"stilt_right":
			return HopModels.stilt(1.0)
		&"hop_hook":
			return HopModels.hook()
		&"hop_lap":
			return HopModels.lap()
		&"hop_leaf":
			b.box(Vector3(-0.05, -0.012, -0.04), Vector3(0.05, 0.012, 0.04), Color("#5ca54a", 0.0), true)
		&"apple":
			b.box(Vector3(-0.055, -0.055, -0.055), Vector3(0.055, 0.055, 0.055), OrchardModels.RED, true)
		&"stool":
			b.box(Vector3(-0.17, 0.4, -0.17), Vector3(0.17, 0.46, 0.17), Color("#b98a58", 0.0), true)
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					b.beam(Vector3(x * 0.16, 0, z * 0.16), Vector3(x * 0.1, 0.41, z * 0.1), 0.045, Color("#8a5c36", 0.0))
		&"bundle":
			# belongings tied up in cloth, with a blanket on top
			b.box(Vector3(-0.26, -0.22, -0.18), Vector3(0.26, 0.14, 0.18), Color("#b8906a", 0.0), true)
			b.box(Vector3(-0.28, -0.07, -0.2), Vector3(0.28, -0.02, 0.2), Color("#6b4a2e", 0.0), true)
			b.box(Vector3(-0.3, 0.14, -0.13), Vector3(0.3, 0.32, 0.13), Color("#7d8fae", 0.0), true)
			b.box(Vector3(-0.31, 0.17, -0.09), Vector3(0.31, 0.29, 0.09), Color("#c9d2e0", 0.0), true)
		&"backpack":
			# a full bag with a rolled blanket on top, and a stick to lean on
			b.box(Vector3(-0.19, 0.78, -0.42), Vector3(0.19, 1.24, -0.17), Color("#8a5f3c", 0.0), true)
			b.box(Vector3(-0.2, 1.02, -0.45), Vector3(0.2, 1.26, -0.2), Color("#6b4a2e", 0.0), true)
			b.box(Vector3(-0.1, 0.84, -0.48), Vector3(0.1, 1.0, -0.4), Color("#a9794c", 0.0), true)
			b.box(Vector3(-0.27, 1.26, -0.4), Vector3(0.27, 1.43, -0.2), Color("#5d7396", 0.0), true)
			b.box(Vector3(-0.28, 1.29, -0.37), Vector3(0.28, 1.4, -0.23), Color("#c9d2e0", 0.0), true)
			b.beam(Vector3(0.4, 0.0, 0.16), Vector3(0.36, 1.42, 0.1), 0.045, Color("#8a5c36", 0.0))
		&"rod":
			return PortMeshes.rod()
		&"pole":
			return PortMeshes.pole()
		&"line":
			return PortMeshes.line()
		&"bobber":
			return PortMeshes.bobber()
		&"caught":
			return PortMeshes.caught()
		&"oar":
			return PortMeshes.oar()
		&"rowboat":
			return PortMeshes.rowboat().build()
		&"rowboat_out":
			return PortMeshes.rowboat(false).build()
		&"mooring_left":
			return PortMeshes.mooring(-1)
		&"mooring_right":
			return PortMeshes.mooring(1)
		&"barrow":
			return DockModels.barrow_mesh()
		&"basket":
			return PortMeshes.fish_basket(false)
		&"dry_fish":
			return PortMeshes.caught()
		&"dry_red":
			return PortMeshes.caught(true)
		&"fish_grey":
			return PortMeshes.fish_lying(false)
		&"fish_red":
			return PortMeshes.fish_lying(true)
		&"fish":
			return PortMeshes.fish_basket()
		&"berries", &"mushrooms", &"herbs", &"nuts", &"apples":
			return ForageMeshes.basket(good, true)
		&"heap_berries", &"heap_mushrooms", &"heap_herbs", &"heap_nuts", &"heap_apples":
			return ForageMeshes.basket(StringName(String(good).trim_prefix("heap_")))
		&"meat":
			# a board with two hams
			b.box(Vector3(-0.3, -0.12, -0.18), Vector3(0.3, -0.07, 0.18), Color("#8a6238", 0.0), true)
			for i: int in 2:
				b.box(Vector3(-0.26 + i * 0.27, -0.07, -0.12), Vector3(-0.02 + i * 0.27, 0.1, 0.1), Color("#b4523f", 0.0))
				b.box(Vector3(-0.19 + i * 0.27, -0.03, 0.1), Vector3(-0.09 + i * 0.27, 0.05, 0.22), Color("#efe6d2", 0.0), true)
		&"ham":
			# hangs from its bone
			b.box(Vector3(-0.012, 0.0, -0.012), Vector3(0.012, 0.16, 0.012), Color("#d8c9a4", 0.0), true)
			b.box(Vector3(-0.03, -0.1, -0.03), Vector3(0.03, 0.02, 0.03), Color("#efe6d2", 0.0), true)
			b.box(Vector3(-0.085, -0.4, -0.075), Vector3(0.085, -0.08, 0.075), Color("#b4523f", 0.0), true)
			b.box(Vector3(-0.09, -0.34, -0.05), Vector3(-0.07, -0.16, 0.05), Color("#e6b8a0", 0.0), true)
		&"hide":
			# rolled up and tied
			b.box(Vector3(-0.32, -0.12, -0.13), Vector3(0.32, 0.12, 0.13), Color("#a8683c", 0.0), true)
			b.box(Vector3(-0.325, -0.07, -0.08), Vector3(0.325, 0.07, 0.08), Color("#dcb98c", 0.0), true)
			for x: float in [-0.18, 0.18]:
				b.box(Vector3(x - 0.02, -0.13, -0.14), Vector3(x + 0.02, 0.13, 0.14), Color("#4a3020", 0.0), true)
		&"wet_hide":
			# over both arms, dripping
			b.box(Vector3(-0.36, -0.04, -0.17), Vector3(0.36, 0.04, 0.17), Color("#8f4f30", 0.0), true)
			for z: float in [-0.19, 0.15]:
				b.box(Vector3(-0.3, -0.4, z), Vector3(0.3, 0.03, z + 0.04), Color("#9a5836", 0.0), true)
			b.box(Vector3(-0.1, -0.52, 0.15), Vector3(0.06, -0.38, 0.19), Color("#8f4f30", 0.0), true)
		&"hanging_hide":
			# from the pole down; the pole is the origin
			for part: Array in [[-0.2, 0.2, -0.74, -0.03], [-0.27, 0.27, -0.26, -0.1], [-0.26, 0.26, -0.72, -0.56], [-0.07, 0.07, -0.86, -0.7]]:
				b.box(Vector3(part[0], part[2], -0.025), Vector3(part[1], part[3], 0.025), Color("#a8683c", 0.0), true)
			b.box(Vector3(-0.12, -0.62, 0.025), Vector3(0.12, -0.16, 0.033), Color("#c08455", 0.0), true)
			b.box(Vector3(-0.12, -0.62, -0.033), Vector3(0.12, -0.16, -0.025), Color("#8f5630", 0.0), true)
			for x: float in [-0.14, 0.14]:
				b.box(Vector3(x - 0.02, -0.06, -0.05), Vector3(x + 0.02, 0.07, 0.05), Color("#e8dfc8", 0.0), true)
		&"beam_hide":
			# over the round top of the beam, along z
			for part: Array in [[-0.19, 0.19, 0.17, 0.205, -0.42, 0.44], [-0.25, -0.17, -0.12, 0.19, -0.36, 0.38], [0.17, 0.25, -0.12, 0.19, -0.36, 0.38],
					[-0.27, -0.2, -0.24, -0.1, -0.3, -0.12], [0.2, 0.27, -0.24, -0.1, 0.12, 0.32], [-0.1, 0.1, 0.165, 0.2, 0.42, 0.55]]:
				b.box(Vector3(part[0], part[2], part[4]), Vector3(part[1], part[3], part[5]), Color("#b06f44", 0.0), true)
			b.box(Vector3(-0.12, 0.205, -0.36), Vector3(0.12, 0.212, 0.2), Color("#dcb08a", 0.0), true)
		&"soaking_hide":
			for part: Array in [[-0.3, 0.3, -0.24, 0.24], [-0.44, 0.44, -0.2, -0.06], [-0.42, 0.42, 0.1, 0.22]]:
				b.box(Vector3(part[0], -0.03, part[2]), Vector3(part[1], 0.02, part[3]), Color("#8a4b2e", 0.0), true)
		&"leather":
			# rolled up and tied
			b.box(Vector3(-0.34, -0.12, -0.13), Vector3(0.34, 0.12, 0.13), Color("#b5672f", 0.0), true)
			b.box(Vector3(-0.345, -0.07, -0.08), Vector3(0.345, 0.07, 0.08), Color("#8a4a22", 0.0), true)
			b.box(Vector3(-0.3, -0.14, 0.1), Vector3(0.3, -0.1, 0.24), Color("#c47a40", 0.0), true)
			for x: float in [-0.04, 0.05]:
				b.box(Vector3(x - 0.02, -0.13, -0.14), Vector3(x + 0.02, 0.13, 0.14), Color("#e8dfc8", 0.0), true)
		&"leather_sheet":
			b.box(Vector3(-0.3, 0.0, -0.2), Vector3(0.3, 0.022, 0.2), Color("#a85c2c", 0.0), true)
			b.box(Vector3(-0.29, 0.022, -0.19), Vector3(0.28, 0.043, 0.18), Color("#c1763f", 0.0))
		&"boot", &"boot_raw":
			_boot(b, Vector3.ZERO, good == &"boot")
		&"boots":
			_boot(b, Vector3(-0.075, 0, 0.0), true)
			_boot(b, Vector3(0.075, 0, -0.03), true)
		&"shoes":
			# a crate with tops of boots looking out
			b.box(Vector3(-0.32, -0.16, -0.19), Vector3(0.32, 0.03, 0.19), Color("#b98a58", 0.0), true)
			for y: float in [-0.15, -0.02]:
				b.box(Vector3(-0.335, y, -0.205), Vector3(0.335, y + 0.04, 0.205), Color("#8a6238", 0.0), true)
			for i: int in 6:
				@warning_ignore("integer_division")
				var at := Vector3(-0.2 + (i % 3) * 0.2, 0.0, -0.08 + (i / 3) * 0.17)
				b.box(at + Vector3(-0.055, 0, -0.055), at + Vector3(0.055, 0.12 + 0.03 * (i % 2), 0.055), Color("#7d4a2a" if i % 2 else "#8f5630", 0.0))
				b.box(at + Vector3(-0.065, 0.09 + 0.03 * (i % 2), -0.065), at + Vector3(0.065, 0.13 + 0.03 * (i % 2), 0.065), Color("#b0744a", 0.0))
		&"coat":
			# folded, the collar on top
			b.box(Vector3(-0.28, -0.1, -0.2), Vector3(0.28, 0.03, 0.2), TailorModels.COAT, true)
			b.box(Vector3(-0.27, -0.03, -0.21), Vector3(0.27, 0.0, 0.21), TailorModels.FUR, true)
			b.box(Vector3(-0.17, 0.03, -0.17), Vector3(0.17, 0.09, 0.02), TailorModels.FUR, true)
			b.box(Vector3(-0.08, 0.05, -0.1), Vector3(0.08, 0.095, 0.03), Color("#6d4527", 0.0))
			b.box(Vector3(-0.04, 0.03, 0.02), Vector3(0.04, 0.05, 0.2), TailorModels.FUR)
		&"coat_hanging", &"coat_open":
			# from the bar or the hands down
			var low := 0.86 if good == &"coat_hanging" else 0.7
			b.box(Vector3(-0.21, -low, -0.07), Vector3(0.21, -0.07, 0.07), TailorModels.COAT, true)
			b.box(Vector3(-0.225, -low - 0.02, -0.085), Vector3(0.225, -low + 0.06, 0.085), TailorModels.FUR, true)
			b.box(Vector3(-0.03, -low, 0.07), Vector3(0.03, -0.08, 0.082), TailorModels.FUR)
			b.box(Vector3(-0.15, -0.13, -0.09), Vector3(0.15, -0.02, 0.1), TailorModels.FUR, true)
			b.box(Vector3(-0.215, -low * 0.56, -0.076), Vector3(0.215, -low * 0.56 + 0.05, 0.08), Color("#5a3a22", 0.0), true)
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 0.26 - 0.055, -0.56, -0.06), Vector3(s * 0.26 + 0.055, -0.09, 0.06), Color("#845632", 0.0), true)
				b.box(Vector3(s * 0.26 - 0.065, -0.6, -0.07), Vector3(s * 0.26 + 0.065, -0.52, 0.07), TailorModels.FUR, true)
			if good == &"coat_hanging":
				b.box(Vector3(-0.015, -0.05, -0.015), Vector3(0.015, 0.05, 0.015), Color("#3a3d44", 0.0))
		&"coat_lap":
			b.box(Vector3(-0.36, -0.03, -0.14), Vector3(0.36, 0.05, 0.2), TailorModels.COAT, true)
			b.box(Vector3(-0.42, -0.2, 0.17), Vector3(0.38, 0.02, 0.24), TailorModels.COAT, true)
			b.box(Vector3(-0.44, -0.24, 0.16), Vector3(0.4, -0.18, 0.26), TailorModels.FUR, true)
			b.box(Vector3(0.3, -0.02, -0.16), Vector3(0.44, 0.08, 0.16), TailorModels.FUR, true)
			b.box(Vector3(-0.3, 0.05, 0.0), Vector3(0.3, 0.062, 0.05), TailorModels.FUR)
		&"hide_cut":
			for part: Array in [[-0.34, 0.34, -0.22, 0.24], [-0.44, 0.44, -0.18, -0.04], [-0.4, 0.42, 0.08, 0.2]]:
				b.box(Vector3(part[0], 0.0, part[2]), Vector3(part[1], 0.022, part[3]), Color("#b06f44", 0.0), true)
			b.box(Vector3(-0.22, 0.022, -0.12), Vector3(0.24, 0.027, 0.14), Color("#d9b48c", 0.0))
		&"hide_roll":
			b.box(Vector3(-0.3, -0.08, -0.08), Vector3(0.3, 0.08, 0.08), Color("#a8794f", 0.0), true)
			b.box(Vector3(-0.31, -0.05, -0.05), Vector3(0.31, 0.05, 0.05), TailorModels.FUR, true)
			b.box(Vector3(-0.03, -0.09, -0.09), Vector3(0.03, 0.09, 0.09), Color("#5a3a22", 0.0), true)
		&"puff":
			for p: Array in [[0.0, 0.0, 0.05], [0.05, 0.04, 0.035], [-0.05, 0.03, 0.03], [0.01, 0.075, 0.025]]:
				b.box(Vector3(p[0] - p[2], p[1] - p[2], -p[2]), Vector3(p[0] + p[2], p[1] + p[2], p[2]), Color("#f4f8fb", 0.0), true)
		&"thread":
			b.box(Vector3(-0.007, -0.007, 0.0), Vector3(0.007, 0.007, 1.0), Color("#f0e6cc", 0.0), true)
		&"stretched_hide":
			# the middle of the frame is the origin; the smooth side to the front
			for part: Array in [[-0.34, 0.34, -0.42, 0.4], [-0.5, 0.5, 0.22, 0.44], [-0.5, 0.5, -0.5, -0.3], [-0.12, 0.12, 0.4, 0.62], [-0.05, 0.05, -0.64, -0.4]]:
				b.box(Vector3(part[0], part[2], -0.02), Vector3(part[1], part[3], 0.02), Color("#b87848", 0.0), true)
			b.box(Vector3(-0.2, -0.32, 0.02), Vector3(0.2, 0.32, 0.028), Color("#d3a072", 0.0), true)
			for x: float in [-1.0, 1.0]:
				for y: float in [-0.42, 0.34]:
					b.beam(Vector3(x * 0.48, y, 0), Vector3(x * 0.68, y * 1.25, 0), 0.02, Color("#e8dfc8", 0.0))
		&"arrow":
			# flies towards +z, the point is the origin
			b.box(Vector3(-0.01, -0.01, -0.72), Vector3(0.01, 0.01, -0.06), Color("#9a6b3e", 0.0), true)
			b.box(Vector3(-0.018, -0.018, -0.07), Vector3(0.018, 0.018, 0.0), Color("#8f9498", 0.0), true)
			b.box(Vector3(-0.03, -0.005, -0.72), Vector3(0.03, 0.005, -0.6), Color("#f4f0e6", 0.0), true)
		&"game_pole":
			b.box(Vector3(-0.035, -0.035, -1.65), Vector3(0.035, 0.035, 1.65), Color("#6b4527", 0.0), true)
			for z: float in [-0.5, 0.3]:
				b.box(Vector3(-0.06, -0.09, z - 0.05), Vector3(0.06, 0.05, z + 0.05), Color("#e8dfc8", 0.0), true)
		&"bread":
			b.box(Vector3(-0.3, -0.15, -0.2), Vector3(0.3, 0.08, 0.2), Color("#8a6238", 0.0), true)
			for i: int in 3:
				b.box(Vector3(-0.26 + i * 0.18, 0.05, -0.14), Vector3(-0.1 + i * 0.18, 0.17, 0.14), Color("#c78040", 0.0))
		&"chip":
			b.box(Vector3(-0.045, -0.012, -0.03), Vector3(0.045, 0.012, 0.03), Color("#efd3a4", 0.0), true)
		&"leaf":
			b.box(Vector3(-0.06, -0.012, -0.045), Vector3(0.06, 0.012, 0.045), Color("#5c7f2c", 1.0), true)
		&"needle":
			b.box(Vector3(-0.06, -0.012, -0.045), Vector3(0.06, 0.012, 0.045), Color("#2f4a2c", 0.5), true)
		&"crate_mixed", &"crate_carrots", &"crate_onions", &"crate_beans", &"crate_pumpkins", &"crate_cabbages", &"crate_turnips":
			GardenModels.crate_with(b, StringName(String(good).trim_prefix("crate_")), Vector3(0, -0.12, 0))
			_plain(b)
		&"carrots", &"onions", &"beans", &"pumpkins", &"cabbages", &"turnips":
			GardenModels.crate_with(b, good, Vector3(0, -0.12, 0))
			_plain(b)
		&"one_carrots", &"one_onions", &"one_beans", &"one_pumpkins", &"one_cabbages", &"one_turnips":
			GardenModels.single(b, StringName(String(good).trim_prefix("one_")))
			_plain(b)
		&"tiny_carrot":
			GardenModels.single(b, &"carrots", 0.45)
			_plain(b)
		&"seedling":
			b.box(Vector3(-0.03, -0.04, -0.03), Vector3(0.03, 0.02, 0.03), Color("#5d3d25", 0.0), true)
			b.beam(Vector3.ZERO, Vector3(0, 0.12, 0), 0.02, Color("#7fbf4c", 0.0))
			for s: float in [-1.0, 1.0]:
				b.box(Vector3(s * 0.045 - 0.035, 0.11, -0.025), Vector3(s * 0.045 + 0.035, 0.135, 0.025), Color("#7fbf4c", 0.0), true)
		&"sapling", &"sapling_fir":
			# a very small tree with its roots in a ball of earth
			b.box(Vector3(-0.1, -0.12, -0.1), Vector3(0.1, 0.03, 0.1), Color("#5d3d25", 0.0), true)
			var small := MeshBuilder.new()
			if good == &"sapling":
				small.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, TreeMeshes.LEAVES + 0.1, 0.15), Color(TreeMeshes.TRUNK, 0.0))
				for box: Array in TreeMeshes.LEAFY_CROWN:
					small.box(box[0], box[1], Color(TreeMeshes.LEAFY, 1.0), true)
			else:
				small.box(Vector3(-0.15, 0.0, -0.15), Vector3(0.15, TreeMeshes.NEEDLES + 0.1, 0.15), Color(TreeMeshes.TRUNK, 0.0))
				for i: int in TreeMeshes.CONIFER_WIDTHS.size():
					var box := TreeMeshes._crown_box(RegionMap.TREE_CONIFER, i)
					small.box(box[0], box[1], Color(TreeMeshes.CONIFER, 0.5), true)
			b.append(small, Transform3D(Basis.from_scale(Vector3.ONE * ForestryView.SMALLEST), Vector3.ZERO))
		&"seedlings":
			b.box(Vector3(-0.17, 0, -0.12), Vector3(0.17, 0.11, 0.12), Color("#a87846", 0.0), true)
			b.box(Vector3(-0.15, 0.1, -0.1), Vector3(0.15, 0.12, 0.1), Color("#5d3d25", 0.0))
			for i: int in 6:
				@warning_ignore("integer_division")
				var at := Vector3(-0.1 + (i % 3) * 0.1, 0.12, -0.05 + (i / 3) * 0.1)
				b.box(at + Vector3(-0.01, 0, -0.01), at + Vector3(0.01, 0.07, 0.01), Color("#7fbf4c", 0.0))
				b.box(at + Vector3(-0.04, 0.07, -0.02), at + Vector3(0.04, 0.09, 0.02), Color("#8fcf58", 0.0), true)
		&"spices":
			# three open sacks in a crate, each of another colour
			b.box(Vector3(-0.32, -0.15, -0.19), Vector3(0.32, -0.02, 0.19), Color("#8a6238", 0.0), true)
			for i: int in 3:
				var x := -0.2 + i * 0.2
				b.box(Vector3(x - 0.095, -0.12, -0.13), Vector3(x + 0.095, 0.09, 0.13), Color("#d9c49a" if i % 2 else "#cbb283", 0.0))
				b.box(Vector3(x - 0.105, 0.06, -0.14), Vector3(x + 0.105, 0.1, 0.14), Color("#e8d9b4", 0.0), true)
				var heap := [Color("#c23b1e", 0.0), Color("#efb01f", 0.0), Color("#8a4a22", 0.0)][i] as Color
				b.box(Vector3(x - 0.08, 0.09, -0.1), Vector3(x + 0.08, 0.13, 0.1), heap)
				b.box(Vector3(x - 0.045, 0.13, -0.055), Vector3(x + 0.045, 0.17, 0.055), heap.lightened(0.12))
		&"glass":
			# panes and bottles standing in straw
			b.box(Vector3(-0.32, -0.16, -0.19), Vector3(0.32, 0.0, 0.19), Color("#a87846", 0.0), true)
			for y: float in [-0.15, -0.04]:
				b.box(Vector3(-0.335, y, -0.205), Vector3(0.335, y + 0.04, 0.205), Color("#8a6238", 0.0), true)
			b.box(Vector3(-0.29, 0.0, -0.17), Vector3(0.29, 0.03, 0.17), Color("#e3c063", 0.0))
			for i: int in 4:
				var x := -0.26 + i * 0.07
				b.box(Vector3(x, 0.02, -0.15), Vector3(x + 0.025, 0.25, 0.15), Color("#8fd6da" if i % 2 else "#a9e3e0", 0.0))
			for i: int in 3:
				@warning_ignore("integer_division")
				var at := Vector3(0.09 + (i % 2) * 0.13, 0.03, -0.08 + (i / 2) * 0.15)
				var tint := [Color("#3f9c7a", 0.0), Color("#3e7fb8", 0.0), Color("#d58a2e", 0.0)][i] as Color
				b.box(at + Vector3(-0.045, 0, -0.045), at + Vector3(0.045, 0.14, 0.045), tint)
				b.box(at + Vector3(-0.018, 0.14, -0.018), at + Vector3(0.018, 0.21, 0.018), tint.lightened(0.15))
		&"rope":
			b.box(Vector3(-0.016, -0.016, 0.0), Vector3(0.016, 0.016, 1.0), HouseModels.ROPE, true)
		&"hook":
			b.box(Vector3(-0.025, -0.14, -0.025), Vector3(0.025, 0.02, 0.025), HouseModels.IRON, true)
			b.box(Vector3(-0.025, -0.2, -0.025), Vector3(0.09, -0.14, 0.025), HouseModels.IRON, true)
			b.box(Vector3(0.05, -0.15, -0.025), Vector3(0.09, -0.08, 0.025), HouseModels.IRON, true)
		&"hung_sack":
			_sack(b, Vector3(0, -0.68, 0), WorkshopModels.SACKING)
		&"flour_sack":
			_sack(b, Vector3.ZERO, Color("#e6d9b8", 0.0), 0.88)
		&"grain_sack":
			# held at its middle
			_sack(b, Vector3(0, -0.3, 0), WorkshopModels.SACKING, 0.95)
		&"grain":
			b.box(Vector3.ONE * -0.022, Vector3.ONE * 0.022, Color("#e8c25a", 0.0), true)
		&"grain_box", &"grain_bin":
			_grain(b, GranaryModels.BOX if good == &"grain_box" else GranaryModels.BIN)
		&"grain_tower":
			for i: int in 8:
				var one := MeshBuilder.new()
				var r := GranaryModels.TOWER_R - 0.14
				var h := r * tan(PI / 8.0)
				one.quad(Vector3(r, 0, -h), Vector3(r, 0, h), Vector3(r, 1, h), Vector3(r, 1, -h), Vector3.RIGHT, Color("#cf9f3c", 0.0))
				one.quad(Vector3(0, 1.03, 0), Vector3(r, 1, -h), Vector3(r, 1, h), Vector3(0, 1.03, 0), Vector3.UP, Color("#e6bb52" if i % 2 else "#dfb148", 0.0))
				b.append(one, Transform3D(Basis(Vector3.UP, i * PI / 4.0), Vector3.ZERO))
		&"onion_braid":
			b.box(Vector3(-0.012, -0.62, -0.012), Vector3(0.012, 0.16, 0.012), GardenModels.STRAW, true)
			for i: int in 8:
				var a := i * 2.2
				var at := Vector3(cos(a) * 0.065, -0.58 + i * 0.08, sin(a) * 0.065)
				b.box(at - Vector3(0.055, 0.045, 0.055), at + Vector3(0.055, 0.05, 0.055), GardenModels.RED_ONION if i == 3 else GardenModels.ONION, true)
			_plain(b)
		&"hung_fish":
			b.box(Vector3(-0.008, -0.02, -0.008), Vector3(0.008, 0.16, 0.008), HouseModels.ROPE, true)
			b.box(Vector3(-0.025, -0.12, -0.05), Vector3(0.025, 0.0, 0.05), Color("#7f98a8", 0.0), true)
			b.box(Vector3(-0.035, -0.34, -0.065), Vector3(0.035, -0.12, 0.065), Color("#8fa9b8", 0.0), true)
			b.box(Vector3(-0.02, -0.4, -0.03), Vector3(0.02, -0.34, 0.03), Color("#7f98a8", 0.0), true)
			b.box(Vector3(-0.015, -0.47, -0.075), Vector3(0.015, -0.4, 0.075), Color("#6d8594", 0.0), true)
		&"mouse":
			b.box(Vector3(-0.035, 0.0, -0.06), Vector3(0.035, 0.065, 0.05), Color("#8d8378", 0.0))
			b.box(Vector3(-0.025, 0.01, 0.05), Vector3(0.025, 0.055, 0.1), Color("#9a9085", 0.0))
			for s: float in [-0.025, 0.025]:
				b.box(Vector3(s - 0.017, 0.05, 0.035), Vector3(s + 0.017, 0.085, 0.05), Color("#e3b3a8", 0.0), true)
			b.box(Vector3(-0.007, 0.01, -0.2), Vector3(0.007, 0.022, -0.06), Color("#d9a598", 0.0), true)
		&"cat_sit_0", &"cat_sit_1", &"cat_sit_2", &"cat_sit_b_0", &"cat_sit_b_1", &"cat_sit_b_2", &"cat_sleep_0", &"cat_sleep_1", &"cat_sleep_2", \
				&"cat_walk_a_0", &"cat_walk_a_1", &"cat_walk_a_2", &"cat_walk_b_0", &"cat_walk_b_1", &"cat_walk_b_2":
			var what := String(good)
			CatMeshes.add(b, what.substr(4, what.length() - 6), what.right(1).to_int())
		&"drop":
			b.box(Vector3(-0.012, -0.035, -0.012), Vector3(0.012, 0.035, 0.012), Color("#8fd0ee", 0.0), true)
		&"seed":
			b.box(Vector3.ONE * -0.018, Vector3.ONE * 0.018, Color("#e8c76a", 0.0), true)
		&"straw":
			b.box(Vector3(-0.012, -0.012, -0.12), Vector3(0.012, 0.012, 0.12), Color("#e3b24c", 0.0), true)
		&"stone_chip":
			b.box(Vector3(-0.03, -0.025, -0.025), Vector3(0.03, 0.025, 0.025), Color("#c2bdb3", 0.0), true)
		&"cut_stone":
			b.box(Vector3(-0.2, -0.05, -0.15), Vector3(0.2, 0.2, 0.15), Color("#c2bdb3", 0.0), true)
		&"sheaf":
			# lies across the arms
			b.box(Vector3(-0.5, -0.05, -0.15), Vector3(-0.08, 0.25, 0.15), Color("#cf8f2c", 0.0), true)
			b.box(Vector3(-0.08, -0.02, -0.12), Vector3(0.06, 0.22, 0.12), Color("#7a5232", 0.0), true)
			b.box(Vector3(0.06, -0.09, -0.2), Vector3(0.5, 0.31, 0.2), Color("#e3ac45", 0.0), true)
		&"mill_log", &"mill_sawn", &"mill_board", &"mill_stick", &"mill_kerf", &"mill_sash", &"mill_crank", &"mill_rod", &"mill_stone", &"mill_blade", &"spark":
			SawmillModels.thing(b, good)
		&"egg", &"eggs", &"heap_eggs", &"hen_crate", &"coop_door", &"pancakes", &"cake", &"cake_raw":
			CoopWork.thing(b, good)
		&"wool", &"wool_heap", &"wool_tuft", &"hay_load", &"rack_hay", &"dung", &"heap_dung":
			PastureModels.thing(b, good)
		&"amber":
			b = PortMeshes.basket_shape()
			AmberView.thing(b, good)
		&"amber_lump", &"pebble", &"heap_amber":
			AmberView.thing(b, good)
		&"truffle", &"truffle_hole", &"heap_truffles":
			TruffleWork.thing(b, good)
		&"truffles":
			b = PortMeshes.basket_shape()
			TruffleWork.thing(b, good)
		&"swill", &"peelings", &"scrap_0", &"scrap_1", &"scrap_2", &"mud_drop":
			StyModels.thing(b, good)
		&"horse", &"horse_box", &"carrot", &"team_harness":
			StudModels.thing(b, good)
		&"milk", &"milk_can", &"milk_stool", &"milk_pail", &"milk_stream", &"milk_drop", &"hay_wisp":
			CowModels.thing(b, good)
		&"cheese", &"cheese_wheel", &"cheese_raw", &"cheese_cut", &"cheese_mould", &"curd", &"kettle_milk", &"press_board":
			DairyWork.thing(b, good)
		&"honey", &"honey_pot", &"honey_pot_open", &"comb", &"honey_pool", &"honey_drop", &"bees", &"gingerbread", &"gingerbread_heart", &"gingerbread_raw":
			ApiaryWork.thing(b, good)
		&"salt", &"salted_fish", &"sauerkraut", &"salt_barrel", &"salt_barrel_open", &"salt_crock", &"salt_crock_open", &"salt_cone", &"salt_yoke", &"salt_heap", &"salt_bowl", &"salt_fish", &"salt_cabbage", &"salt_drop", &"salt_crust", &"salt_wheel", &"salt_sails":
			SaltWork.thing(b, good)
		&"clay", &"clay_heap", &"clay_lump", &"clay_mash", &"pots", &"pot_tray", &"pot_jug", &"pot_raw", &"pot_bowl", &"pot_plates", &"pot_plate", &"pot_plain", &"pot_paints", &"pot_crooked", &"pot_wheel", &"bricks", &"brick_tray", &"brick_pile", &"tile_pile", &"brick_raw", &"brick_mould":
			PotteryWork.thing(b, good)
		&"tar", &"tar_barrel", &"tar_barrel_open", &"tar_bucket", &"tar_wood", &"tar_log", &"tar_turf0", &"tar_turf1", &"tar_turf2", &"tar_turf3", &"tar_coals", &"tar_stream", &"tar_drop", &"tar_pool", &"tar_smoke", &"tar_strands":
			TarWork.thing(b, good)
		&"powder", &"powder_barrel", &"saltpetre", &"saltpetre_heap", &"dung_heap", &"powder_bar", &"powder_roller", &"powder_mash", &"powder_dust", &"powder_grain", &"powder_tub", &"powder_sieve", &"smoke_white", &"smoke_dark":
			PowderWork.thing(b, good)
		&"cannon", &"cannon_gun", &"mould_clay", &"mould_pit", &"mould_bits", &"mould_half", &"cannon_raw", &"cannon_barrel", &"trestle", &"mould_glow":
			BatteryModels.thing(b, good)
		&"gambeson", &"arms":
			GarrisonView.thing(b, good)
		&"soup", &"soup_cut", &"soup_tray", &"soup_bowl_0", &"soup_bowl_1", &"soup_bowl_2", &"soup_bowl_3", &"soup_bits_0", &"soup_bits_1", &"soup_bits_2", &"soup_bits_3", \
				&"soup_whole_0", &"soup_whole_1", &"soup_whole_2", &"soup_whole_3":
			KitchenWork.thing(b, good)
		&"blast_shield", &"blast_stone", &"fuse", &"flash":
			BlastWork.thing(b, good)
		&"grapes", &"grapes_empty", &"grape_bunch", &"grape", &"vine_leaf", &"grape_hod", &"grape_hod_empty":
			VineModels.thing(b, good)
		&"olives", &"olive_sheet", &"olive_sheet_half", &"olive_sheet_full", &"olive_haul", &"olive_bundle", &"olive_roll", &"olive_rake", &"olive", &"olive_green", &"olive_leaf":
			OliveModels.thing(b, good)
		&"fresh_spices", &"spice_basket", &"sachets", &"sachet_0", &"sachet_1", &"sachet_2", &"spice_bundle_0", &"spice_bundle_1", &"spice_bundle_2", &"spice_bundle_3", &"spice_bowl", \
				&"spice_cup_0", &"spice_cup_1", &"spice_cup_2", &"spice_heap_0", &"spice_heap_1", &"spice_heap_3", &"spice_powder", &"spice_dust_0", &"spice_dust_1", &"spice_dust_2", &"pestle", \
				&"scale_stand", &"scale_beam", &"scale_pan", &"one_saffron", &"one_pepper", &"one_ginger", &"one_fennel", &"one_poppies", &"tiny_ginger":
			SpiceWork.thing(b, good)
		&"woad", &"woad_basket", &"one_woad", &"woad_ball", &"woad_tray", &"woad_mash", &"blue_dye", &"dye_sack", &"dye_bowl", &"dye_powder", &"blue_cloth", &"wet_cloth", &"dyed_0", &"dyed_1", &"dyed_2", \
				&"turning_0", &"turning_1", &"turning_2", &"turning_3", &"turning_4", &"turning_5", &"dye_stick", &"rinsed", &"drop_blue", &"drop_green", &"dye_fire", &"dye_steam":
			DyeWork.thing(b, good)
		&"oil", &"amphora", &"soap", &"soap_bar_0", &"soap_bar_1", &"soap_bar_2", &"soap_block", &"soap_mash", &"soap_bubble", &"mill_olives", &"olive_pulp", &"olive_pail", &"press_mat", &"oil_press", &"oil_drop", &"oil_thread", &"oil_pool", &"oil_jug", &"oil_lamp", &"oil_lamp_lit":
			OilWork.thing(b, good)
		&"bath_pail", &"bath_towels", &"bath_towel":
			BathWork.thing(b, good)
		&"wine", &"cask_wine", &"raisins", &"raisin_tray", &"grape_tray", &"tub_grapes", &"tub_must", &"press_must", &"must_drop":
			WineWork.thing(b, good)
		&"coal":
			b = PortMeshes.basket_shape()
			TarWork.thing(b, good)
		&"ore":
			b = PortMeshes.basket_shape()
			MineWork.thing(b, good)
		&"ore_lump", &"mine_cart", &"mine_load", &"mine_drum", &"mine_rope", &"mine_bucket", &"mine_bucket_empty":
			MineWork.thing(b, good)
		&"iron", &"iron_bar", &"iron_fire", &"iron_hot", &"iron_warm", &"iron_set", &"iron_stream", &"iron_wheel", &"iron_bellows", &"iron_folds", &"iron_rod", &"iron_charge", &"toast_fork", &"toast", &"toast_done":
			IronWork.thing(b, good)
		&"tools", &"fittings", &"new_axe", &"new_spade", &"new_saw", &"new_hammer", &"new_axe_head", &"new_ring", &"horseshoe", &"forge_embers", &"forge_flame", &"forge_tongs", &"forge_spark", &"forge_steam", &"forge_nail", &"straw_hat", &"forged_hook", &"forged_shoe", &"forged_axe", &"forged_sword", &"forged_board", &"forged_iron", &"forged_silver", &"forged_gold":
			ForgeWork.thing(b, good)
		&"cider", &"beer", &"mead", &"cask_mead", &"cask_cider", &"cask_beer", &"apple_bar", &"apple_stone", &"mill_apples", &"mill_pulp", &"pulp_pail", &"tub_pulp", &"cider_press", &"juice_drop", &"wort_drop", &"mash", &"hop_bit":
			BreweryWork.thing(b, good)
		&"tray":
			TavernWork.thing(b, good)
		&"pie":
			InnWork.thing(b, good)
		&"gold":
			# a small chest with iron bands, its lid not quite shut
			b.box(Vector3(-0.27, -0.17, -0.18), Vector3(0.27, 0.05, 0.18), Color("#7a4e2c", 0.0), true)
			b.box(Vector3(-0.23, 0.05, -0.14), Vector3(0.23, 0.085, 0.14), Color("#f2c342", 0.0))
			b.box(Vector3(-0.28, 0.08, -0.19), Vector3(0.28, 0.15, 0.19), Color("#8f5e36", 0.0), true)
			b.box(Vector3(-0.24, 0.15, -0.14), Vector3(0.24, 0.2, 0.14), Color("#9a673c", 0.0))
			for x: float in [-0.19, 0.19]:
				b.box(Vector3(x - 0.03, -0.175, -0.195), Vector3(x + 0.03, 0.05, 0.195), Color("#5f636b", 0.0), true)
				b.box(Vector3(x - 0.03, 0.08, -0.2), Vector3(x + 0.03, 0.21, 0.2), Color("#5f636b", 0.0), true)
			b.box(Vector3(-0.045, -0.02, 0.18), Vector3(0.045, 0.1, 0.21), Color("#e0a92e", 0.0), true)
		&"post_stake":
			# sharpened, its foot at the bottom
			b.box(Vector3(-0.09, 0.0, -0.09), Vector3(0.09, 1.5, 0.09), MoatsView.LOG, true)
			b.box(Vector3(-0.06, 1.5, -0.06), Vector3(0.06, 1.62, 0.06), MoatsView.TIP)
			b.box(Vector3(-0.03, 1.62, -0.03), Vector3(0.03, 1.74, 0.03), MoatsView.TIP)
		&"billet", &"split_wood":
			HutModels.thing(b, good)
		&"half_log":
			# half of a short log standing upright, its flat side to +x
			b.box(Vector3(-0.12, 0.0, -0.11), Vector3(0.0, 0.34, 0.11), Color("#6b4730", 0.0), true)
			b.box(Vector3(-0.09, 0.0, -0.085), Vector3(0.004, 0.345, 0.085), Color("#efd3a4", 0.0), true)
		&"dough":
			b.box(Vector3(-0.2, 0.0, -0.14), Vector3(0.2, 0.13, 0.14), Color("#f0e2c2", 0.0), true)
			b.box(Vector3(-0.15, 0.13, -0.1), Vector3(0.15, 0.17, 0.1), Color("#f7ecd2", 0.0))
		&"loaf_raw", &"loaf":
			var crust := Color("#f0e2c2", 0.0) if good == &"loaf_raw" else Color("#c78040", 0.0)
			b.box(Vector3(-0.1, 0.0, -0.065), Vector3(0.1, 0.075, 0.065), crust, true)
			b.box(Vector3(-0.075, 0.075, -0.045), Vector3(0.075, 0.1, 0.045), Color(crust.r * 1.08, crust.g * 1.08, crust.b * 1.08, 0.0))
			for i: int in 2:
				b.box(Vector3(-0.045 + i * 0.06, 0.1, -0.04), Vector3(-0.025 + i * 0.06, 0.106, 0.04), Color("#f3dcae", 0.0))
		&"shovel":
			# held at the origin, the plate far ahead
			b.box(Vector3(-0.022, -0.022, -0.17), Vector3(0.022, 0.022, 0.78), Color("#b98f5e", 0.0), true)
			b.box(Vector3(-0.21, -0.02, 0.75), Vector3(0.21, 0.01, 1.3), Color("#d8b98a", 0.0), true)
		&"glow":
			b.box(Vector3(-0.02, 0.0, -0.3), Vector3(0.02, 0.34, 0.3), Color("#ff9a3c", HouseModels.GLOWS), true)
		&"stone":
			b.box(Vector3(-0.26, -0.16, -0.18), Vector3(0.26, 0.16, 0.18), Color("#b0aba2", 0.0), true)
		_:
			# a sack; grain shows at the top
			b.box(Vector3(-0.24, -0.2, -0.17), Vector3(0.24, 0.2, 0.17), Color("#e6d9b8" if good == &"flour" else "#b9945a", 0.0), true)
			b.box(Vector3(-0.14, 0.2, -0.1), Vector3(0.14, 0.28, 0.1), Color("#f3ead6" if good == &"flour" else "#e0b44e", 0.0))
	return b.build()


## A tied sack standing at `at`.
static func _sack(b: MeshBuilder, at: Vector3, c: Color, k := 1.0) -> void:
	var one := MeshBuilder.new()
	one.box(Vector3(-0.21, 0, -0.17), Vector3(0.21, 0.12, 0.17), WorkshopModels._tint(c, 0.92), true)
	one.box(Vector3(-0.23, 0.08, -0.19), Vector3(0.23, 0.4, 0.19), c, true)
	one.box(Vector3(-0.17, 0.4, -0.14), Vector3(0.17, 0.5, 0.14), WorkshopModels._tint(c, 0.97))
	one.box(Vector3(-0.065, 0.5, -0.065), Vector3(0.065, 0.56, 0.065), HouseModels.ROPE)
	one.box(Vector3(-0.11, 0.56, -0.09), Vector3(0.11, 0.66, 0.09), WorkshopModels._tint(c, 1.06), true)
	b.append(one, Transform3D(Basis.from_scale(Vector3.ONE * k), at))


## Grain that fills a bin of this size to the brim, heaped up a little.
static func _grain(b: MeshBuilder, half: Vector3) -> void:
	var x := half.x - 0.055
	var z := half.z - 0.055
	var rng := HouseModels._dice(3, 77)
	b.box(Vector3(-x, 0.0, -z), Vector3(x, half.y - 0.08, z), Color("#d9aa42", 0.0))
	b.box(Vector3(-x * 0.72, half.y - 0.08, -z * 0.72), Vector3(x * 0.72, half.y - 0.02, z * 0.72), Color("#e2b54c", 0.0))
	b.box(Vector3(-x * 0.36, half.y - 0.02, -z * 0.36), Vector3(x * 0.36, half.y + 0.035, z * 0.36), Color("#e9c05a", 0.0))
	for i: int in 12:
		var at := Vector3(rng.randf_range(-x, x - 0.08), half.y - 0.08, rng.randf_range(-z, z - 0.08))
		b.box(at, at + Vector3(0.08, 0.018, 0.08), Color(["#edc968", "#cf9d38"][i % 2], 0.0))


## A boot standing with its toe to +z; unfinished: only a piece of leather over the wooden foot.
static func _boot(b: MeshBuilder, at: Vector3, finished: bool) -> void:
	var brown := Color("#8a4f2c", 0.0)
	var wood := Color("#ddb98a", 0.0)
	b.box(at + Vector3(-0.052, 0.0, -0.09), at + Vector3(0.052, 0.025, 0.17), Color("#4a2c1a", 0.0) if finished else wood, true)
	b.box(at + Vector3(-0.05, 0.025, 0.02), at + Vector3(0.05, 0.085, 0.165), brown, true)
	b.box(at + Vector3(-0.05, 0.025, -0.085), at + Vector3(0.05, 0.12, 0.05), brown, true)
	if finished:
		b.box(at + Vector3(-0.05, 0.1, -0.085), at + Vector3(0.05, 0.25, 0.03), brown, true)
		b.box(at + Vector3(-0.06, 0.21, -0.095), at + Vector3(0.06, 0.26, 0.04), Color("#b0744a", 0.0), true)
		for i: int in 3:
			b.box(at + Vector3(-0.03, 0.1 + i * 0.035, 0.03), at + Vector3(0.03, 0.115 + i * 0.035, 0.057), Color("#e8dfc8", 0.0), true)
	else:
		b.box(at + Vector3(-0.036, 0.11, -0.075), at + Vector3(0.036, 0.2, 0.0), wood, true)


## Crates and barrels by the campfire while the camp is the store.
static func camp_store() -> ArrayMesh:
	var b := MeshBuilder.new()
	var crate := Color("#9c6e45", 0.0)
	var beam := Color("#5a3a22", 0.0)
	for at: Vector3 in [Vector3(-0.8, 0.0, 0.0), Vector3(0.1, 0.0, 0.1), Vector3(-0.35, 0.7, 0.05)]:
		b.box(at + Vector3(-0.38, 0.0, -0.35), at + Vector3(0.38, 0.7, 0.35), crate)
		b.box(at + Vector3(-0.4, 0.3, -0.37), at + Vector3(0.4, 0.4, 0.37), beam, true)
	b.box(Vector3(0.65, 0.0, -0.3), Vector3(1.2, 0.8, 0.25), Color("#7a5232", 0.0))
	b.box(Vector3(0.62, 0.2, -0.33), Vector3(1.23, 0.28, 0.28), Color("#5f5b55", 0.0), true)
	b.box(Vector3(0.62, 0.55, -0.33), Vector3(1.23, 0.63, 0.28), Color("#5f5b55", 0.0), true)
	return b.build()


static func tent() -> ArrayMesh:
	var b := MeshBuilder.new()
	var steps := 6
	for i: int in steps:
		var half := 1.25 * (1.0 - float(i) / steps)
		var shade := 1.0 - 0.06 * (i % 2)
		var y := i * 0.3
		var cloth := Color(0.94 * shade, 0.89 * shade, 0.78 * shade, 0.0)
		b.box(Vector3(-half, y, -1.2), Vector3(half, y + 0.3, 1.2), cloth)
		if i < 4:  # the dark way in
			b.box(Vector3(-half * 0.4, y, 1.2), Vector3(half * 0.4, y + 0.3, 1.22), Color("#3b2415", 0.0))
	b.box(Vector3(-0.05, 1.8, -1.25), Vector3(0.05, 1.95, 1.25), Color("#5a3a22", 0.0))
	return b.build()


static func campfire() -> ArrayMesh:
	var b := MeshBuilder.new()
	for i: int in 8:
		var d := Vector2.from_angle(i * TAU / 8.0) * 0.6
		b.box(Vector3(d.x - 0.14, 0.0, d.y - 0.14), Vector3(d.x + 0.14, 0.2, d.y + 0.14), Color("#88837c", 0.0))
	b.box(Vector3(-0.5, 0.0, -0.1), Vector3(0.5, 0.18, 0.1), Color("#5a3a22", 0.0))
	b.box(Vector3(-0.1, 0.05, -0.5), Vector3(0.1, 0.23, 0.5), Color("#5a3a22", 0.0))
	return b.build()


static func flame() -> ArrayMesh:
	var b := MeshBuilder.new()
	b.box(Vector3(-0.22, 0.2, -0.22), Vector3(0.22, 0.5, 0.22), Color("#e8873a"))
	b.box(Vector3(-0.13, 0.5, -0.13), Vector3(0.13, 0.75, 0.13), Color("#ffb84a"))
	b.box(Vector3(-0.06, 0.75, -0.06), Vector3(0.06, 0.95, 0.06), Color("#ffd98a"))
	return b.build()
