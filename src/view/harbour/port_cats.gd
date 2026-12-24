class_name PortCats
extends RefCounted
## Cats of the harbour: some walk along the edges and watch the gulls, and one waits for the fishermen at the door of
## every fisher's hut. By night they sleep. Drawn by CitizensView; nothing here is saved or known to the simulation.

const MOST := 3
const CELLS_PER_CAT := 30
const LINE := 4
## A gull nearer than this is worth a look (m).
const SEES := 9.0
const HOMES: Array[StringName] = [&"fisher_hut", &"net_house"]

var _sim: Simulation
var _layout: PortLayout
## For each cat of the edges the places it goes to, as GranaryWork._going wants them.
var _walks: Array[Array] = []
## Which way each of them looks now (radians); a cat turns slowly, so that the gull does not notice.
var _looks: Dictionary[int, float] = {}
var _last := 0.0


func _init(sim: Simulation) -> void:
	_sim = sim


## All cats: [number (below 0), name of CitizenMeshes.load_of, place]. gulls: where the gulls are now.
func now(time: float, seconds: float, gulls: Array[Vector3] = []) -> Array[Array]:
	var out := _places(time, seconds)
	var turn := clampf(seconds - _last, 0.0, 0.1) * 2.2
	_last = seconds
	for cat: Array in out:
		if not String(cat[1]).begins_with("cat_sit"):
			_looks.erase(cat[0])
			continue
		var place: Transform3D = cat[2]
		var to := place.basis.get_euler().y
		var near := SEES
		for g: Vector3 in gulls:
			var away := g - place.origin
			if away.length() < near and Vector2(away.x, away.z).length() > 0.3:
				near = away.length()
				to = atan2(away.x, away.z)
		var look := rotate_toward(_looks.get(cat[0], to), to, turn)
		_looks[cat[0]] = look
		cat[2] = Transform3D(Basis(Vector3.UP, look), place.origin)
	return out


func _places(time: float, seconds: float) -> Array[Array]:
	if _layout != _sim.harbour.layout:
		_layout = _sim.harbour.layout
		_find_walks()
	var out: Array[Array] = []
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var night := minute < 5 * 60 or minute >= 21 * 60
	for i: int in _walks.size():
		var places := _walks[i]
		var cat: Array
		if night:
			cat = GranaryWork.resting(places[0][0], places[0][1], true, i % 3, seconds + i)
		else:
			cat = GranaryWork._going(places, time + i * 47.0, i % 3, seconds + i * 0.7)
		out.append([-1000000 - i, cat[0], cat[1]])
	for id: int in _sim.buildings.buildings:
		var b := _sim.buildings.buildings[id]
		if not b.done or b.def_id not in HOMES:
			continue
		var door := b.door()
		var map := _sim.region
		if not map.in_bounds(door.x, door.y) or map.is_water(door.x, door.y) and not _sim.roads.has(map.index(door.x, door.y)):
			continue
		var out_way := Vector2(sin(b.rotation * PI * 0.5), cos(b.rotation * PI * 0.5))
		var at := Vector2(door) + Vector2(0.5, 0.5) + Vector2(out_way.y, -out_way.x) * 0.4 - out_way * 0.15
		# looks out for the boats; when there is fish inside, at the door
		var look := rad_to_deg(b.rotation * PI * 0.5) + (180.0 if b.output.get(&"fish", 0) > 0 else 0.0)
		var cat := GranaryWork.resting(Vector3(at.x, _sim.roads.height_m(door.x, door.y), at.y), look, night, id % 3, seconds + id)
		out.append([number(id, 0), cat[0], cat[1]])
	return out


## Numbers of cats that belong to a building.
static func number(building: int, which: int) -> int:
	return -(building * 2 + 1 + which)


## Straight, level and empty stretches of the edge.
func _find_walks() -> void:
	_walks.clear()
	var size := _sim.region.size
	var cells: Array = _layout.views.keys()
	cells.sort()
	var lines: Array[Array] = []
	for cell: int in cells:
		var way := _layout.views[cell]
		var step := absi(way.y) + absi(way.x) * size
		if _fits(cell - step, way, cell):
			continue
		var line: Array[int] = [cell]
		while _fits(line[-1] + step, way, cell):
			line.append(line[-1] + step)
		if line.size() >= LINE and not _layout.blocked.has(cell):
			lines.append(line)
	lines.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size() or a.size() == b.size() and a[0] < b[0])
	@warning_ignore("integer_division")
	for i: int in mini(clampi(1 + cells.size() / CELLS_PER_CAT, 1, MOST), lines.size()):
		var line := lines[i]
		var way := _layout.views[line[0]]
		var look := rad_to_deg(atan2(way.x, way.y))
		var places: Array[Array] = []
		for part: Array in [[0.0, false, 0.0], [0.6, false, 35.0], [1.0, true, -60.0], [0.3, false, -25.0]]:
			var on: int = line[roundi((line.size() - 1) * minf(part[0], 9.0 / line.size() if part[0] > 0.0 else 0.0))]
			var p := Walk.centre(on, size) + Vector2(way) * 0.12
			@warning_ignore("integer_division")
			places.append([Vector3(p.x, _sim.roads.height_m(on % size, on / size), p.y), look + (part[2] as float), part[1]])
		_walks.append(places)


func _fits(cell: int, way: Vector2i, like: int) -> bool:
	var size := _sim.region.size
	@warning_ignore("integer_division")
	return _layout.views.get(cell, Vector2i.ZERO) == way and not _layout.blocked.has(cell) and not _layout.blocked.has(like) \
		and is_equal_approx(_sim.roads.height_m(cell % size, cell / size), _sim.roads.height_m(like % size, like / size))
