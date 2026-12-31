class_name DressingWork
extends RefCounted
## Two sailors who make their ship look otherwise (HullDressing), after ship_workshop_v01.jpg: along the quay with brushes, on a
## stage at the bow or behind the stern, or at the ropes of the mast. Where they are and what they hold; TavernView shows it.

const THINGS: Array[StringName] = [&"paint_crate", &"paint_pot"]


static func thing(m: MeshBuilder, what: StringName) -> void:
	match what:
		&"paint_crate":  # pots of paint, and a roll of cloth on top
			m.box(Vector3(-0.27, 0, -0.18), Vector3(0.27, 0.24, 0.18), Color("#a9743f", 0.0), true)
			for y: float in [0.03, 0.15]:
				m.box(Vector3(-0.285, y, -0.195), Vector3(0.285, y + 0.06, 0.195), Color("#8a5a30", 0.0), true)
			for i: int in 3:
				var x := -0.17 + i * 0.17
				m.box(Vector3(x - 0.065, 0.2, -0.13), Vector3(x + 0.065, 0.33, 0.0), Color("#6b4527", 0.0))
				m.box(Vector3(x - 0.05, 0.33, -0.115), Vector3(x + 0.05, 0.34, -0.015), [Color("#2f5194", 0.0), Color("#d9a83a", 0.0), Color("#e7e6e0", 0.0)][i])
			m.box(Vector3(-0.3, 0.22, 0.03), Vector3(0.3, 0.34, 0.15), Color("#efe5cb", 0.0), true)
		&"paint_pot":
			m.box(Vector3(-0.12, 0, -0.12), Vector3(0.12, 0.22, 0.12), Color("#8a5a30", 0.0))
			m.box(Vector3(-0.135, 0.14, -0.135), Vector3(0.135, 0.18, 0.135), Color("#5d6268", 0.0), true)
			m.box(Vector3(-0.1, 0.22, -0.1), Vector3(0.1, 0.23, 0.1), Color("#d9a83a", 0.0))
			m.beam(Vector3(0.05, 0.2, 0.0), Vector3(0.17, 0.42, 0.06), 0.03, Color("#c9ad78", 0.0))


## Their places in the ship's space for a thing that is put up: [[place of each], [stage] or [], [upper ends of its ropes]].
static func at_ship(look: ShipLook, slot: StringName) -> Array[Array]:
	match slot:
		&"figure":
			# beside the bow, face to face with it
			var size := look.figure_size
			var from := Vector3(0.42 * size + 0.75, maxf(look.figure.y - 0.75, 0.3), look.figure.z + 0.1)
			var stage := Transform3D(Basis(Vector3.UP, -PI * 0.5), from)
			return [[stage], [stage * Transform3D(Basis.from_scale(Vector3(0.62, 1, 1)), Vector3.ZERO)],
				[Vector3(0.12, look.figure.y + 1.9 * size, look.figure.z - 0.5), Vector3(0.12, look.figure.y + 1.9 * size, look.figure.z + 0.9)]]
		&"carving", &"lantern":
			if slot == &"lantern" and look.lamps[0].z > look.board.y + 2.0:
				# a lantern that stands on deck
				var lamp := look.lamps[0]
				var deck := (look as HullLook).deck(lamp.z) if look is HullLook else CutterMesh.DECK
				var s := 1.0 if lamp.x < 0.8 else -1.0
				var z := lamp.z if look is HullLook else -1.75
				return [[Transform3D(Basis(Vector3.UP, atan2(-s, lamp.z - z)), Vector3(lamp.x + s * 0.62, deck, z))], [], []]
			var behind := look.lamps[0].z if slot == &"lantern" else look.board.y
			var high := look.lamps[0].y - 1.15 if slot == &"lantern" else maxf(look.board.x - 0.75, 0.3)
			var stage := Transform3D(Basis.IDENTITY, Vector3(0, high, minf(behind, look.board.y) - 0.5))
			var rail := maxf(HarbourWork.rail(look, look.board.y + 0.5), high + 0.7)
			return [[stage * Transform3D(Basis.IDENTITY, Vector3(-0.6, 0, 0)), stage * Transform3D(Basis.IDENTITY, Vector3(0.6, 0, 0))], [stage],
				[Vector3(-1.12, rail, look.board.y - 0.05), Vector3(1.12, rail, look.board.y - 0.05)]]
	return [[HarbourWork.haul_place(look, 0), HarbourWork.haul_place(look, 1)], [], []]


## A rope of one metre stretched between two places.
static func rope(from: Vector3, to: Vector3) -> Transform3D:
	var up := to - from
	var x := up.cross(Vector3.BACK).normalized()
	return Transform3D(Basis(x, up, x.cross(up).normalized()), from)
