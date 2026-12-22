class_name RoadSystem
extends RefCounted
## Roads and bridges the player draws (2 m wide, on the 1 m grid). People walk faster on them and carts can
## go nowhere else. A road drawn across water becomes a bridge there, with an arched deck between the banks.
## Building is immediate; removing gives half of the goods back, and a bridge always goes as a whole.

enum Kind { NONE, DIRT, PLANKS, BRIDGE }
enum Problem { NONE, NOTHING, NO_BANK, TOO_WIDE, COST }
const PROBLEM_TEXT := {
	Problem.NOTHING: "Nic tu nie trzeba zmieniać",
	Problem.NO_BANK: "Most musi sięgać od brzegu do brzegu",
	Problem.TOO_WIDE: "Za szeroko na most",
	Problem.COST: "Brakuje towarów",
}
## Time to cross a cell, against a meadow.
const TIME: Dictionary[int, float] = {Kind.DIRT: 0.6, Kind.PLANKS: 0.5, Kind.BRIDGE: 0.5}
const WIDTH := 2
const MAX_BRIDGE := 40
## A line this close to straight (cells) becomes straight.
const STRAIGHTEN := 2

## Kind per cell (only cells with a road).
var kinds: Dictionary[int, int] = {}
## Cells whose road runs along x.
var along_x: Dictionary[int, bool] = {}
## Height of the deck of bridge cells, in centimetres.
var decks: Dictionary[int, int] = {}

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func has(cell: int) -> bool:
	return kinds.has(cell)


func is_bridge(cell: int) -> bool:
	return kinds.get(cell, Kind.NONE) == Kind.BRIDGE


## Height people walk at: the ground, or the bridge over it (metres).
func height_m(x: int, z: int) -> float:
	var map := _sim.region
	if not decks.is_empty() and map.in_bounds(x, z):
		var cell := map.index(x, z)
		if decks.has(cell):
			return decks[cell] / 100.0
	return map.height_m(x, z)


## Goods a stretch of road takes.
static func cost_of(planks: int, bridge: int) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	@warning_ignore("integer_division")
	var boards := (planks + 1) / 2 + bridge
	@warning_ignore("integer_division")
	var wood := (bridge + 1) / 2
	if boards:
		out[&"planks"] = boards
	if wood:
		out[&"wood"] = wood
	return out


## What a road of this kind from one cell to another would be. NONE removes the road along the line.
func plan(from: Vector2i, to: Vector2i, kind: int) -> RoadPlan:
	var map := _sim.region
	var top := Vector2i.ONE * (map.size - WIDTH)
	from = from.clamp(Vector2i.ZERO, top)
	to = to.clamp(Vector2i.ZERO, top)
	var d := (to - from).abs()
	if mini(d.x, d.y) > 0 and (mini(d.x, d.y) <= STRAIGHTEN or (kind != Kind.NONE and _crosses_water(from, to))):
		to = Vector2i(to.x, from.y) if d.x >= d.y else Vector2i(from.x, to.y)
		d = (to - from).abs()
	var p := RoadPlan.new()
	p.from = from
	p.to = to
	p.along_x = d.x >= d.y
	p.length = maxi(d.x, d.y) + 1
	var line := _line(from, to)
	if kind == Kind.NONE:
		_plan_removal(p, line)
		return p
	_plan_bridges(p, line)
	var planks := 0
	for at: Vector2i in line:
		for cell: int in _brush(at):
			if p.cells.has(cell) or p.blocked.has(cell):
				continue
			if _sim.buildings.occupancy[cell] != 0 or cell == _sim.routine.campfire:
				p.blocked.append(cell)
			elif not map.is_water(cell % map.size, _row(cell)) and kinds.get(cell, Kind.NONE) < kind:
				p.cells[cell] = kind
				planks += 1 if kind == Kind.PLANKS else 0
	p.cost = cost_of(planks, p.decks.size())
	if p.problem == Problem.NONE:
		if p.cells.is_empty():
			p.problem = Problem.NOTHING
		elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
			p.problem = Problem.COST
	return p


## Builds (or removes) the road. False when it cannot be done (the player is told why).
func build(from: Vector2i, to: Vector2i, kind: int) -> bool:
	var p := plan(from, to, kind)
	if p.problem != Problem.NONE:
		_sim.events.command_failed.emit(PROBLEM_TEXT[p.problem])
		return false
	if not _sim.setup.free_building:
		if kind == Kind.NONE:
			_sim.stockpile.add_all(p.cost)
		else:
			_sim.stockpile.take_all(p.cost)
	var trees := PackedInt32Array()
	for cell: int in p.cells:
		var x := cell % _sim.region.size
		if p.cells[cell] == Kind.NONE:
			kinds.erase(cell)
			along_x.erase(cell)
			decks.erase(cell)
			continue
		# also right beside it, so that no branches hang over the road
		trees.append_array(_sim.region.remove_trees_in(Rect2i(x - 1, _row(cell) - 1, 3, 3)))
		kinds[cell] = p.cells[cell]
		if p.along_x:
			along_x[cell] = true
		else:
			along_x.erase(cell)
		if p.decks.has(cell):
			decks[cell] = p.decks[cell]
	var changed := PackedInt32Array(p.cells.keys())
	if not trees.is_empty():
		_sim.events.trees_removed.emit(trees)
	_sim.paths.on_roads_changed(changed, trees)
	_sim.routine.on_roads_changed(p.cells)
	_sim.events.roads_changed.emit(changed)
	return true


func _plan_removal(p: RoadPlan, line: Array[Vector2i]) -> void:
	var planks := 0
	var bridge := 0
	var queue: Array[int] = []
	for at: Vector2i in line:
		for cell: int in _brush(at):
			if kinds.has(cell) and not p.cells.has(cell):
				p.cells[cell] = Kind.NONE
				queue.append(cell)
	while not queue.is_empty():
		var cell: int = queue.pop_back()
		if kinds[cell] == Kind.PLANKS:
			planks += 1
		if kinds[cell] != Kind.BRIDGE:
			continue
		bridge += 1
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var n := Vector2i(cell % _sim.region.size, _row(cell)) + d
			if _sim.region.in_bounds(n.x, n.y):
				var next := _sim.region.index(n.x, n.y)
				if is_bridge(next) and not p.cells.has(next):
					p.cells[next] = Kind.NONE
					queue.append(next)
	var full := cost_of(planks, bridge)
	for good: StringName in full:
		@warning_ignore("integer_division")
		p.cost[good] = full[good] / 2
	if p.cells.is_empty():
		p.problem = Problem.NOTHING


## Finds where the line runs over water and spans it with an arch from bank to bank.
func _plan_bridges(p: RoadPlan, line: Array[Vector2i]) -> void:
	var map := _sim.region
	var i := 0
	while i < line.size():
		if not _wet(line[i]):
			i += 1
			continue
		var first := i
		while i < line.size() and _wet(line[i]):
			i += 1
		var last := i - 1
		p.bridge_length += last - first + 1
		if first == 0 or last == line.size() - 1:
			p.problem = Problem.NO_BANK
		elif last - first + 1 > MAX_BRIDGE:
			p.problem = Problem.TOO_WIDE
		var bank_a := _bank(line, first - 1 if first > 0 else last + 1)
		var bank_b := _bank(line, last + 1 if last < line.size() - 1 else first - 1)
		var span := last - first + 2.0
		var rise := clampf(span * 0.06, 0.25, 0.9)
		for k: int in range(first, last + 1):
			var t := (k - first + 1) / span
			var deck := lerpf(bank_a, bank_b, t) + rise * 4.0 * t * (1.0 - t)
			for cell: int in _brush(line[k]):
				if is_bridge(cell) or _sim.buildings.occupancy[cell] != 0:
					continue
				p.cells[cell] = Kind.BRIDGE
				p.decks[cell] = roundi(maxf(deck, map.height_m(cell % map.size, _row(cell)) + 0.05) * 100.0)


func _bank(line: Array[Vector2i], i: int) -> float:
	if i < 0 or i >= line.size():
		return _sim.region.water_level_m()
	return maxf(height_m(line[i].x, line[i].y), _sim.region.water_level_m())


## Some of the road's width there is over water without a bridge.
func _wet(at: Vector2i) -> bool:
	for cell: int in _brush(at):
		if _sim.region.terrain[cell] == RegionMap.WATER and not is_bridge(cell):
			return true
	return false


func _crosses_water(from: Vector2i, to: Vector2i) -> bool:
	for at: Vector2i in _line(from, to):
		if _wet(at):
			return true
	return false


## The road's width at a point of the line: 2 × 2 cells.
func _brush(at: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for dz: int in WIDTH:
		for dx: int in WIDTH:
			if _sim.region.in_bounds(at.x + dx, at.y + dz):
				out.append(_sim.region.index(at.x + dx, at.y + dz))
	return out


static func _line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for i: int in steps + 1:
		var t := float(i) / maxi(steps, 1)
		out.append(Vector2i(roundi(lerpf(from.x, to.x, t)), roundi(lerpf(from.y, to.y, t))))
	return out


@warning_ignore("integer_division")
func _row(cell: int) -> int:
	return cell / _sim.region.size


## [cell, kind, along x, deck, cell, ...]
func to_dict() -> Array:
	var out: Array = []
	for cell: int in kinds:
		out.append_array([cell, kinds[cell], 1 if along_x.has(cell) else 0, decks.get(cell, 0)])
	return out


func from_dict(list: Array) -> void:
	kinds.clear()
	along_x.clear()
	decks.clear()
	for i: int in range(0, list.size() - 3, 4):
		var cell := int(list[i])
		kinds[cell] = int(list[i + 1])
		if int(list[i + 2]):
			along_x[cell] = true
		if kinds[cell] == Kind.BRIDGE:
			decks[cell] = int(list[i + 3])
