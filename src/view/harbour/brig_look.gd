class_name BrigLook
extends HullLook
## Our own merchant brig (assets/concepts/ships/brig_sheet_v01.jpg): the lines of ShipMesh, so it can grow rib by rib in
## the big shipyard. Green stripes tell it from the king's ship, which is blue.

const GREEN := Color("#2f6650", 0.0)
const SAIL_GREEN := Color("#8fae97", 1.0)
## Room for goods on deck: x and z of the middles of the piles.
const PLACES: Array[Vector2] = [Vector2(-1.75, 1.7), Vector2(-1.75, 2.6), Vector2(-1.75, 0.9), Vector2(-0.55, 0.2), Vector2(0.55, 0.2), Vector2(-0.6, 4.0), Vector2(0.6, 4.0), Vector2(1.8, -0.9), Vector2(-1.8, -0.9)]


func _init() -> void:
	foot = ShipMesh.KEEL - 0.25
	keel = ShipMesh.KEEL
	stern_end = -10.0
	bow_end = 10.0
	keel_ends = Vector2(-8.3, 6.9)
	highest = 4.0
	ribs = 26
	helm = Vector3(0, ShipMesh.STERN_DECK, -7.2)
	bow_hand = Vector3(1.3, ShipMesh.DECK, 4.9)
	more_hands = [Vector3(-1.3, ShipMesh.DECK, 5.4), Vector3(1.5, ShipMesh.DECK, -3.4)]
	lantern = Vector3(0, 5.6, -9.0)
	sun = Vector3(0, 2.55, 10.65)
	sun_size = 1.15
	rail = 2.9
	tie_ends = Vector2(7.6, -8.0)
	wake = 1.0
	tall = 6.0
	name_width = 2.6
	streamer = Vector3(0, 15.0, ShipMesh.FORE_MAST)
	mast_breaks = Vector3(11.8, -4.4, -0.4)
	figure = Vector3(0, 2.35, 10.55)
	figure_size = 1.15
	figure_box = AABB(Vector3(-0.8, 1.8, 10.12), Vector3(1.6, 1.6, 0.8))
	lamps = [Vector3(-1.75, 5.0, -10.0), Vector3(1.75, 5.0, -10.0)]
	lamp_size = 1.35
	lamp_boxes = [AABB(Vector3(-2.0, 4.99, -10.3), Vector3(4.0, 0.8, 0.6))]
	board = Vector3(3.55, -10.12, 3.0)


func bow_at(y: float) -> float:
	return lerpf(7.0, 10.0, smoothstep(keel, 2.4, y))


func stern_at(y: float) -> float:
	return lerpf(-8.2, -9.4, clampf((y - keel) / 2.8, 0.0, 1.0)) if y < 0.2 else lerpf(-9.4, -10.0, clampf((y - 0.2) / 3.0, 0.0, 1.0))


func side(y: float, z: float) -> float:
	return ShipMesh.half_width(y, z)


func top(z: float) -> float:
	return ShipMesh.top(z)


func deck(z: float) -> float:
	return ShipMesh.deck(z)


func paint(y: float, z: float, row: int) -> Color:
	if absf(y - 0.8) < 0.08 or absf(y - 1.6) < 0.08:
		return GOLD
	return GREEN if y > 0.85 and y < 1.55 else HULL[row % 3]


## Once the tar is on, the whole hull with its cabin and its gilding.
func hull(built: float) -> ArrayMesh:
	return in_green(ShipMesh.hull()) if built > 5.9 else super(built)


func rigging(k: float) -> ArrayMesh:
	var m := ShipMesh.rigging()
	if k >= 1.0:
		return m
	# it grows upwards
	var arrays := m.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var high := lerpf(ShipMesh.DECK, 18.2, k)
	for i: int in points.size():
		points[i].y = minf(points[i].y, high)
	arrays[Mesh.ARRAY_VERTEX] = points
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func rig() -> ShipRig:
	return BrigRig.new()


func foam() -> ArrayMesh:
	return ShipMesh.foam()


## Where an ordinary brig has round windows in its belt.
func gun_ports() -> Array[Vector3]:
	return _ports(1.2, [-3.4, -1.2, 2.2, 4.4])


func _repainted() -> ArrayMesh:
	return ShipGuns.painted(hull(7.0), GREEN, 2.2)


func name_board(s: int) -> Transform3D:
	return _board_at(s, 2.0, 4.2, 6.8)


func cargo(pieces: Array[StringName]) -> ArrayMesh:
	var piles: Array[Vector3] = []
	for p: Vector2 in PLACES:
		piles.append(Vector3(p.x, ShipMesh.DECK, p.y))
	return stacked(pieces, piles, Vector3(0, ShipMesh.DECK + 0.4, 0.2))


## Goods in piles, each on its place; gold in its chest at a place of its own.
static func stacked(pieces: Array[StringName], piles: Array[Vector3], chest: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	if pieces.size() == 1 and pieces[0] == Letters.GOLD:
		st.append_from(CitizenMeshes.load_of(Letters.GOLD), 0, Transform3D(Basis.from_scale(Vector3.ONE * 2.0), chest))
		return st.commit()
	var high: Array[float] = []
	for p: Vector3 in piles:
		high.append(p.y)
	for i: int in pieces.size():
		var mesh := CitizenMeshes.piece_of(pieces[i])
		var box := mesh.get_aabb()
		var p := i % piles.size()
		var fit := minf(1.0, 0.95 / maxf(box.size.x, box.size.z))
		st.append_from(mesh, 0, Transform3D(Basis.from_scale(Vector3.ONE * fit), Vector3(piles[p].x, high[p] - box.position.y * fit, piles[p].z)))
		high[p] += box.size.y * fit
	return st.commit()


## The same mesh with green where the king's ship is blue.
static func in_green(mesh: ArrayMesh) -> ArrayMesh:
	return _changed(mesh, ShipMesh.BLUE, GREEN)


## Every second strip of the sails is green.
static func striped(mesh: ArrayMesh) -> ArrayMesh:
	return _changed(mesh, ShipMesh.CLOTH[2], SAIL_GREEN)


static func _changed(mesh: ArrayMesh, from: Color, to: Color) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	for i: int in colors.size():
		if absf(colors[i].r - from.r) + absf(colors[i].g - from.g) + absf(colors[i].b - from.b) < 0.02:
			colors[i] = Color(to.r, to.g, to.b, colors[i].a)
	arrays[Mesh.ARRAY_COLOR] = colors
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out
