class_name RavenLook
extends BrigLook
## A brig of the Raven Brotherhood (assets/concepts/military/raven_ships_v01.jpg): very dark planks, trimmed with bone, a white
## raven at the bow, green light in its lanterns and windows, guns of plain iron. The lines are those of our brig.

const WOOD: Array[Color] = [Color("#3a302a", 0.0), Color("#332a25", 0.0), Color("#443830", 0.0)]
const BONE := Color("#ddd1b2", 0.0)
const BONE_DARK := Color("#c3b591", 0.0)
const MOSS := Color("#2f5a3a", 0.0)
const GLOW := Color("#a4f07a", 0.5)

static var _iron: Dictionary[StringName, ArrayMesh] = {}


func _init() -> void:
	super()
	streamer = Vector3.ZERO


func paint(y: float, _z: float, row: int) -> Color:
	return BONE if absf(y - 0.8) < 0.08 or absf(y - 1.6) < 0.08 else WOOD[row % 3]


func hull(_built: float) -> ArrayMesh:
	var m := MeshBuilder.new()
	ShipMesh._shell(m)
	ShipMesh._decks(m)
	ShipMesh._stern(m)
	ShipMesh._bow(m, false)
	ShipMesh._on_deck(m)
	# bone along the rail
	for i: int in range(-49, 47):
		var z := i * ShipMesh.V
		var y := top(z + 0.1)
		if y < 2.5:
			continue
		var w := side(y - 0.1, z + 0.1)
		for s: int in [-1, 1]:
			m.box(Vector3(s * w - 0.16, y - 0.05, z), Vector3(s * w + 0.16, y + 0.09, z + ShipMesh.V), BONE if i % 3 else BONE_DARK, true)
	_raven(m)
	return darkened(m.build())


func rigging(k: float) -> ArrayMesh:
	return darkened(super(k))


func war_hull() -> ArrayMesh:
	return ready_parts()[0]


func rig() -> ShipRig:
	return RavenRig.new()


## The figurehead: neck, head and beak looking ahead, wings laid back along the bow.
func _raven(m: MeshBuilder) -> void:
	var at := Vector3(0, 2.1, 10.1)
	for part: Array in [
			[Vector3(-0.34, -0.75, -0.5), Vector3(0.34, 0.15, 0.25), BONE_DARK], [Vector3(-0.3, -0.2, -0.1), Vector3(0.3, 0.75, 0.55), BONE],
			[Vector3(-0.36, 0.55, 0.05), Vector3(0.36, 1.25, 0.95), BONE], [Vector3(-0.26, 1.25, 0.15), Vector3(0.26, 1.4, 0.8), BONE_DARK],
			[Vector3(-0.17, 0.72, 0.95), Vector3(0.17, 1.02, 1.5), BONE_DARK], [Vector3(-0.12, 0.66, 1.5), Vector3(0.12, 0.92, 1.8), BONE_DARK],
			[Vector3(-0.14, 0.55, 0.95), Vector3(0.14, 0.66, 1.4), Color("#7a5a3a", 0.0)]]:
		m.box(at + part[0], at + part[1], part[2], true)
	for s: int in [-1, 1]:
		m.box(at + Vector3(s * 0.38 - 0.03, 0.9, 0.55), at + Vector3(s * 0.38 + 0.03, 1.08, 0.73), Color("#16120f", 0.0), true)
		for i: int in 5:
			var z := -0.4 - i * 0.55
			var x := side(1.9, at.z + z - 0.2)
			m.box(at + Vector3(s * x - 0.09, 0.05 - i * 0.05, z - 0.55), at + Vector3(s * x + 0.11, 0.62 - i * 0.1, z + 0.05), BONE if i % 2 == 0 else BONE_DARK, true)
	# a wreath of bone behind the raven, and moss green boards at the stern
	for s: int in [-1, 1]:
		m.box(Vector3(s * 2.62 - 0.1, 3.05, -9.6), Vector3(s * 2.62 + 0.1, 3.5, -6.0), MOSS, true)


## The colours of our brig exchanged for theirs.
static func darkened(mesh: ArrayMesh) -> ArrayMesh:
	var change: Array[Array] = [[ShipMesh.HULL[0], WOOD[0]], [ShipMesh.HULL[1], WOOD[1]], [ShipMesh.HULL[2], WOOD[2]], [ShipMesh.BLUE, WOOD[1]], [ShipMesh.GOLD, BONE],
		[ShipMesh.GOLD_LIGHT, BONE], [ShipMesh.BOTTOM, Color("#1f1a18", 0.0)], [ShipMesh.BOTTOM.lightened(0.05), Color("#241e1b", 0.0)], [ShipMesh.RAIL, Color("#3b2c22", 0.0)],
		[ShipMesh.LIGHT, GLOW], [ShipMesh.MAST, Color("#4d3324", 0.0)], [ShipMesh.YARD, Color("#432c1f", 0.0)], [ShipGuns.NAVY, WOOD[2]], [Color("#c08a3c", 0.0), ShipMesh.IRON]]
	for i: int in 3:
		change.append([ShipMesh.DECK_COLORS[i], ShipMesh.DECK_COLORS[i].darkened(0.28)])
	return exchanged(mesh, change)


static func exchanged(mesh: ArrayMesh, change: Array[Array]) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	# (there are few colours, but tens of thousands of corners)
	var known: Dictionary[int, Color] = {}
	for i: int in colors.size():
		var key := colors[i].to_rgba32()
		if not known.has(key):
			known[key] = _other(colors[i], change)
		colors[i] = known[key]
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func _other(c: Color, change: Array[Array]) -> Color:
	# the sides of a box are a little darker than its top
	for shade: float in [1.0, 0.88]:
		for pair: Array in change:
			var from: Color = pair[0]
			if ShipRig._near(c, Color(from.r * shade, from.g * shade, from.b * shade)):
				var to: Color = pair[1]
				return Color(to.r * shade, to.g * shade, to.b * shade, c.a)
	return c


## Frames, lids and barrels of their gun ports.
static func gun_part(what: StringName) -> ArrayMesh:
	if not _iron.has(what):
		var mesh := ShipGuns.mesh(what)
		if what == &"barrel":
			# iron, whatever the light and the dark of the bronze was
			var arrays := mesh.surface_get_arrays(0)
			var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
			for i: int in colors.size():
				var grey := colors[i].get_luminance()
				colors[i] = Color(grey * 0.62, grey * 0.64, grey * 0.7, colors[i].a)
			arrays[Mesh.ARRAY_COLOR] = colors
			mesh = ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_iron[what] = darkened(mesh)
	return _iron[what]
