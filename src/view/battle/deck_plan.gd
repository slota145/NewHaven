class_name DeckPlan
extends RefCounted
## Where one can walk on the main deck of a ship: everything that stands on it was measured once from the meshes of its hull
## and its masts, so nobody runs through a mast, a boat or the hatch. Across and along (x, z) in the ship's space.

const CELL := 0.3
## People are so wide (half, m), and bump into what is between these heights above the deck.
const WIDE := 0.3
const LOW := 0.28
const HIGH := 1.55
## A little step does not count.
const STEP := 0.08
const TALL := 1.25
## The capstan with its bars (half, m).
const CAPSTAN := 1.0

static var _made: Dictionary[String, DeckPlan] = {}

## The height of this deck.
var deck := 0.0
var grid := AStarGrid2D.new()
## Cells with something as high as the eyes of people in them (TALL): masts, and sails that hang low.
var _tall: Dictionary[Vector2i, bool] = {}
## Ends of the deck along the ship.
var from := 0.0
var to := 0.0
var _look: ShipLook
var _low := Vector2i.ZERO


## key: what the ship was built as; one plan for all of that kind.
static func of(key: String, look: ShipLook, meshes: Array[ArrayMesh]) -> DeckPlan:
	if not _made.has(key):
		_made[key] = DeckPlan.new(look, meshes)
	return _made[key]


func _init(look: ShipLook, meshes: Array[ArrayMesh]) -> void:
	_look = look
	deck = look.deck(0.0)
	from = 0.0
	to = 0.0
	while from > look.tie_ends.y - 1.0 and absf(look.deck(from - CELL) - deck) < STEP and look.side(deck + 0.3, from - CELL) > 1.0:
		from -= CELL
	while to < look.tie_ends.x + 1.0 and absf(look.deck(to + CELL) - deck) < STEP and look.side(deck + 0.3, to + CELL) > 1.0:
		to += CELL
	var half := 0.0
	for z: float in [from, 0.0, to]:
		half = maxf(half, look.side(deck + 0.3, z))
	_low = Vector2i(-ceili(half / CELL), floori(from / CELL))
	grid.region = Rect2i(_low, Vector2i(ceili(half / CELL), ceili(to / CELL)) - _low + Vector2i.ONE)
	grid.cell_size = Vector2(CELL, CELL)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x: int in range(grid.region.position.x, grid.region.end.x):
		for z: int in range(grid.region.position.y, grid.region.end.y):
			var p := Vector2(x, z) * CELL
			if p.y < from + WIDE or p.y > to - WIDE or absf(p.x) > look.side(deck + 0.3, p.y) - 0.2 - WIDE:
				grid.set_point_solid(Vector2i(x, z))
	if look is HullLook and (look as HullLook).hatch.has_area():
		block((look as HullLook).hatch)  # an open hold is nothing to stand on
	if look.capstan != Vector3.INF:
		block(Rect2(look.capstan.x, look.capstan.z, 0, 0).grow(CAPSTAN))  # it turns, so it is a mesh of its own
	for mesh: ArrayMesh in meshes:
		_measure(mesh)


## Everything whose triangles are in the way of a body. What goes round the rail is there anyway.
func _measure(mesh: ArrayMesh) -> void:
	if mesh == null:
		return
	for s: int in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var n := index.size() if index.size() else points.size()
		for i: int in range(0, n - 2, 3):
			var a := points[index[i] if index.size() else i]
			var b := points[index[i + 1] if index.size() else i + 1]
			var c := points[index[i + 2] if index.size() else i + 2]
			var low := a.min(b).min(c)
			var high := a.max(b).max(c)
			if high.y < deck + LOW or low.y > deck + HIGH or high.z < from or low.z > to:
				continue
			if high.x - low.x < 0.6 and high.z - low.z < 0.6:
				block(Rect2(low.x, low.z, high.x - low.x, high.z - low.z))
				if high.y > deck + TALL:
					_see_not(Rect2(low.x, low.z, high.x - low.x, high.z - low.z))
				continue
			# a big one, perhaps a rope that runs up aslant: only where it is as low as people are
			var n_ab := ceili(maxf(a.distance_to(b), a.distance_to(c)) / 0.25)
			for u: int in n_ab + 1:
				var p := a.lerp(b, u / float(n_ab))
				var q := a.lerp(c, u / float(n_ab))
				var n_pq := maxi(ceili(p.distance_to(q) / 0.25), 1)
				for v: int in n_pq + 1:
					var at := p.lerp(q, v / float(n_pq))
					if at.y >= deck + LOW and at.y <= deck + HIGH:
						_spot(Vector2(at.x, at.z))
						if at.y > deck + TALL:
							_see_not(Rect2(at.x, at.z, 0, 0))


func _spot(p: Vector2) -> void:
	block(Rect2(p, Vector2.ZERO))


## Nobody steps there.
func block(room: Rect2) -> void:
	var big := room.grow(WIDE)
	for x: int in range(maxi(ceili(big.position.x / CELL), grid.region.position.x), mini(floori(big.end.x / CELL) + 1, grid.region.end.x)):
		for z: int in range(maxi(ceili(big.position.y / CELL), grid.region.position.y), mini(floori(big.end.y / CELL) + 1, grid.region.end.y)):
			grid.set_point_solid(Vector2i(x, z))


func _see_not(room: Rect2) -> void:
	var a := _cell(room.position - Vector2.ONE * 0.2)
	var b := _cell(room.end + Vector2.ONE * 0.2)
	for x: int in range(a.x, b.x + 1):
		for z: int in range(a.y, b.y + 1):
			_tall[Vector2i(x, z)] = true


static func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / CELL).round())


## One cannot look over it.
func is_tall(p: Vector2) -> bool:
	return _tall.has(_cell(p))


func is_free(p: Vector2) -> bool:
	var c := Vector2i((p / CELL).round())
	return grid.is_in_boundsv(c) and not grid.is_point_solid(c)


## The nearest place where one can stand (INF = there is none within `far`).
func near(p: Vector2, far := 2.0) -> Vector2:
	var best := Vector2.INF
	var least := far
	var c := Vector2i((p / CELL).round())
	var r := ceili(far / CELL)
	for x: int in range(-r, r + 1):
		for z: int in range(-r, r + 1):
			var q := c + Vector2i(x, z)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
				var d := (Vector2(q) * CELL).distance_to(p)
				if d < least:
					least = d
					best = Vector2(q) * CELL
	return best


## From one place to another (empty = there is no way).
func way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var start := near(a)
	var end := near(b)
	if start == Vector2.INF or end == Vector2.INF:
		return PackedVector2Array()
	return grid.get_point_path(Vector2i((start / CELL).round()), Vector2i((end / CELL).round()))


## Places at the rail of a side from which one looks out, at least `apart` from each other, all within reach of `hub`.
func rail(side: int, apart: float, hub: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var z := from + 0.5
	while z < to - 0.3:
		var edge := _look.side(deck + 0.3, z) - 0.2 - WIDE
		var p := near(Vector2(side * edge, z), 0.5)
		if p != Vector2.INF and absf(p.x) > edge - 0.5 and (out.is_empty() or out[-1].distance_to(p) >= apart) and not way(hub, p).is_empty():
			out.append(p)
		z += CELL
	return out
