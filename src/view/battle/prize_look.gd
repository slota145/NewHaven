class_name PrizeLook
extends RavenLook
## The captured raven (assets/concepts/ships/raven_prize_v01.jpg): a brig of the Brotherhood as it was, and our people are not
## done with it yet. Deep blue with a golden edge goes along two thirds of the gun deck, the pots still hang there; light new
## planks among the dark ones, one golden lantern beside the green one, flowers under the windows, washing between the
## masts. The raven at the bow wears a sailor's scarf and will not talk about it.

const SHIPS_BLUE: Array[Color] = [Color("#27427c", 0.0), Color("#223b70", 0.0), Color("#2c4988", 0.0)]
const GILT := Color("#d9a83a", 0.0)
const GILT_LIGHT := Color("#efc65a", 0.0)
const NEW_WOOD: Array[Color] = [Color("#c4935a", 0.0), Color("#b98850", 0.0), Color("#cf9f66", 0.0)]
## So far they have come with the paint, from the bow.
const PAINTED_TO := -3.2
## New planks: side, height, from, how long.
const PLANKS: Array[Array] = [[1, 1.95, -7.4, 1.5], [1, 2.25, -6.6, 1.05], [1, 0.45, -1.2, 1.35], [1, 2.1, 2.0, 1.2], [1, 0.3, 4.4, 1.05], [1, 1.1, -6.3, 1.2],
	[-1, 2.1, -6.8, 1.2], [-1, 0.45, -5.0, 1.5], [-1, 2.25, 0.8, 1.35], [-1, 0.3, 3.0, 1.2], [-1, 1.95, 5.4, 1.05], [-1, 1.25, -7.6, 1.05], [-1, 2.4, -7.5, 0.9]]


func _init() -> void:
	super()
	streamer = Vector3(0, 15.0, ShipMesh.FORE_MAST)


func hull(built: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	_belt(m)
	for p: Array in PLANKS:
		var s: int = p[0]
		for i: int in roundi((p[3] as float) / V):
			var z := (floorf((p[2] as float) / V) + i) * V
			var y := ShipMesh.KEEL + roundf(((p[1] as float) - ShipMesh.KEEL) / V) * V
			var w := half_width(y + V * 0.5, z + V * 0.5)
			m.box(Vector3(s * w - 0.05, y, z), Vector3(s * w + 0.05, y + V, z + V), NEW_WOOD[absi(hash(p[1])) % 3], true)
	_pots(m)
	_windows(m)
	_scarf(m)
	var st := SurfaceTool.new()
	st.append_from(_gilded(super(built)), 0, Transform3D.IDENTITY)
	st.append_from(m.build(), 0, Transform3D.IDENTITY)
	return st.commit()


func rig() -> ShipRig:
	return PrizeRig.new()


## Row by row, every one of them a little farther than the other: that is how painters stop for lunch.
func _belt(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		for r: int in range(roundi((0.75 - ShipMesh.KEEL) / V), roundi((1.8 - ShipMesh.KEEL) / V)):
			var y := ShipMesh.KEEL + r * V
			var trim := absf(y + V * 0.5 - 0.8) < 0.12 or absf(y + V * 0.5 - 1.6) < 0.12
			if y < 0.7 or y > 1.66:
				continue
			var end := PAINTED_TO + RegionGenerator.hash01(83, r, s + 2) * 1.5
			var from := ceilf(end / V) * V
			var z := from
			var w := half_width(y + V * 0.5, z + V * 0.5)
			while w > 0.0:
				var next := half_width(y + V * 0.5, z + V * 1.5)
				if next != w:
					m.box(Vector3(s * w - 0.06, y, from), Vector3(s * w + 0.03 + (0.03 if trim else 0.0), y + V, z + V), (GILT if r % 2 else GILT_LIGHT) if trim else SHIPS_BLUE[r % 3], true)
					from = z + V
				z += V
				w = next


## A pot of blue on a rope with its brush, and a board for the painter on the other side.
func _pots(m: MeshBuilder) -> void:
	for s: int in [-1, 1]:
		var z := PAINTED_TO - 0.25
		var w := half_width(2.4, z) + 0.26
		var y := 0.95 if s > 0 else 1.15
		for e: float in [0.0] if s > 0 else [-0.55, 0.55]:
			m.beam(Vector3(s * w, y + 0.35, z + e), Vector3(s * (w - 0.1), top(z) + 0.1, z + e), 0.045, ROPE)
		if s < 0:
			m.box(Vector3(s * w - 0.17, y + 0.24, z - 0.75), Vector3(s * w + 0.17, y + 0.32, z + 0.75), NEW_WOOD[1], true)
			y += 0.32
			z += 0.3
		var at := Vector3(s * w, y, z)
		m.box(at + Vector3(-0.17, 0, -0.17), at + Vector3(0.17, 0.34, 0.17), NEW_WOOD[0].darkened(0.3), true)
		for band: float in [0.05, 0.24]:
			m.box(at + Vector3(-0.19, band, -0.19), at + Vector3(0.19, band + 0.05, 0.19), ShipMesh.IRON, true)
		m.box(at + Vector3(-0.14, 0.3, -0.14), at + Vector3(0.14, 0.36, 0.14), SHIPS_BLUE[2])
		m.beam(at + Vector3(0.05, 0.3, 0.05), at + Vector3(0.12, 0.62, 0.16), 0.06, NEW_WOOD[2])
		m.box(at + Vector3(s * 0.18 - 0.02, 0.06, -0.05), at + Vector3(s * 0.18 + 0.02, 0.34, 0.04), SHIPS_BLUE[2], true)


func _windows(m: MeshBuilder) -> void:
	for i: int in 3:
		FluytLook.flower_box(m, Vector3((i - 1) * 1.25, 2.67, -10.14), Vector3.FORWARD, 0.8, 1.0)
	for s: int in [-1, 1]:
		for z: float in [-8.7, -7.4]:
			FluytLook.flower_box(m, Vector3(s * (half_width(2.6, z) + 0.08), 2.62, z), Vector3(s, 0, 0), 0.8, 0.82)


## Tied by the boatswain while it was looking the other way.
func _scarf(m: MeshBuilder) -> void:
	var at := Vector3(0, 2.1, 10.1)
	m.box(at + Vector3(-0.37, 0.3, -0.16), at + Vector3(0.37, 0.56, 0.62), SHIPS_BLUE[2], true)
	m.box(at + Vector3(-0.4, 0.26, -0.12), at + Vector3(0.4, 0.34, 0.66), SHIPS_BLUE[0], true)
	m.box(at + Vector3(-0.13, 0.24, 0.6), at + Vector3(0.13, 0.5, 0.8), SHIPS_BLUE[2].lightened(0.1), true)
	for s: int in [-1, 1]:
		m.beam(at + Vector3(s * 0.05, 0.34, 0.74), at + Vector3(s * 0.26, -0.22, 0.8), 0.17, SHIPS_BLUE[2])
		# brows that say everything
		m.beam(at + Vector3(s * 0.42, 1.24, 0.42), at + Vector3(s * 0.42, 1.06, 0.86), 0.1, WOOD[1])


## The lantern on its left is ours.
func _gilded(mesh: ArrayMesh) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in points.size():
		var p := points[i]
		if p.z < -9.6 and p.y > 4.75 and p.x > 1.2:
			var c := colors[i]
			colors[i] = ShipMesh.LIGHT if c.a > 0.1 else GILT_LIGHT if c.r > 0.5 else GILT
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
