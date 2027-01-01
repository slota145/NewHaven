class_name RoadSystem
extends RefCounted
## Roads and bridges the player draws (2 m wide, on the 1 m grid). People walk faster on them and carts can
## go nowhere else. A road drawn across water becomes a bridge there, with an arched deck between the banks.
## Piers and quays are harbour roads: they stand on the sea bed with a level deck above the water, slope down
## to the land by themselves and get stairs where a low one meets a high one. Drawn one cell away from another
## deck they fill that cell and stand flush against it, without stairs.
## Building is immediate; removing gives half of the goods back, and a bridge always goes as a whole.

enum Kind { NONE, DIRT, PLANKS, BRIDGE, PIER_LOW, PIER_HIGH, QUAY_LOW, QUAY_HIGH }
## Where a low deck meets a high one. AUTO: stairs when drawn touching it, none with one free cell between.
enum Stairs { AUTO, YES, NO }
enum Problem { NONE, NOTHING, NO_BANK, TOO_WIDE, COST, TOO_DEEP, NO_SHORE, DRY, SHIP, PRIVILEGE, ALONG, NO_WALL, NO_ROOM, NO_STRAIGHT, NO_STRAIT, WET_GATE, STEEP_GATE, STEEP_BRIDGE, NO_DIGGING }
const PROBLEM_TEXT := {
	Problem.NOTHING: "Nic tu nie trzeba zmieniać",
	Problem.NO_BANK: "Most musi sięgać od brzegu do brzegu",
	Problem.TOO_WIDE: "Za szeroko na most",
	Problem.COST: "Brakuje towarów",
	Problem.TOO_DEEP: "Tu jest za głęboko",
	Problem.NO_SHORE: "Musi się stykać z brzegiem albo z innym nabrzeżem",
	Problem.DRY: "To buduje się nad wodą",
	Problem.SHIP: "To miejsce zajmuje statek",
	Problem.PRIVILEGE: "Najpierw przywilej z Księgi: „Zamek”",
	Problem.ALONG: "Mur może przeciąć drogę, ale nie biec wzdłuż niej",
	Problem.NO_ROOM: "Nie zmieści się tu (przeszkadza droga, budynek, skała albo inna wieża)",
	Problem.NO_STRAIGHT: "Dotknij prostego kawałka kamiennego muru z płaską ziemią po obu stronach",
	Problem.NO_STRAIT: "Brama wodna stoi w wodzie: między wieżami potrzeba 14 m wody bez pomostów",
	Problem.WET_GATE: "Przejazd pod bramą musi być suchy; dla okrętów jest brama wodna",
	Problem.STEEP_GATE: "Za stromo na przejazd, wóz by tu nie wjechał",
	Problem.STEEP_BRIDGE: "Most nie ma się gdzie położyć: ziemia przed bramą jest za wysoka",
	Problem.NO_DIGGING: "Tu nie można kopać (dom, skała, namiot, ogródek albo nabrzeże za blisko)",
	Problem.NO_WALL: "Dotknij ziemi przy kamiennym murze, gdzie jest dość miejsca na schody",
}
## Time to cross a cell, against a meadow.
const TIME: Dictionary[int, float] = {Kind.DIRT: 0.6, Kind.PLANKS: 0.5, Kind.BRIDGE: 0.5, Kind.PIER_LOW: 0.5,
	Kind.PIER_HIGH: 0.5, Kind.QUAY_LOW: 0.5, Kind.QUAY_HIGH: 0.5}
## Height of the harbour decks above the water (cm).
const DECK: Dictionary[int, int] = {Kind.PIER_LOW: 75, Kind.PIER_HIGH: 200, Kind.QUAY_LOW: 75, Kind.QUAY_HIGH: 225}
## The narrowest pier or quay (cells); piers are always this wide.
const HARBOUR_WIDTH := 3
## Fall of the ramps to the land and of the stairs between decks (cm per metre).
const RAMP := 25
const STAIRS := 50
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
## Low decks right by a high one that get no stairs up to it: bits of the directions (PathGrid.NEIGHBOURS).
var flush: Dictionary[int, int] = {}

## Goes up when roads or decks change.
var version := 0

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func has(cell: int) -> bool:
	return kinds.has(cell)


func is_bridge(cell: int) -> bool:
	return kinds.get(cell, Kind.NONE) == Kind.BRIDGE


## A pier or a quay.
static func is_harbour(kind: int) -> bool:
	return kind >= Kind.PIER_LOW and kind <= Kind.QUAY_HIGH


## There is a pier or a quay somewhere.
func has_harbour() -> bool:
	for cell: int in decks:
		if is_harbour(kinds[cell]):
			return true
	return false


static func is_quay(kind: int) -> bool:
	return kind == Kind.QUAY_LOW or kind == Kind.QUAY_HIGH


## Something to walk on that may stand over water: a bridge, a pier or a quay.
func has_deck(cell: int) -> bool:
	return decks.has(cell)


static func is_low(kind: int) -> bool:
	return kind == Kind.PIER_LOW or kind == Kind.QUAY_LOW


static func is_high(kind: int) -> bool:
	return kind == Kind.PIER_HIGH or kind == Kind.QUAY_HIGH


## A deck with a wall up to a higher one beside it: people climb a ladder there, carts cannot pass.
func is_wall_foot(cell: int) -> bool:
	if not is_low(kinds.get(cell, Kind.NONE)):
		return false
	var size := _sim.region.size
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var n := Vector2i(cell % size, _row(cell)) + d
		if _sim.region.in_bounds(n.x, n.y):
			var next := _sim.region.index(n.x, n.y)
			if is_high(kinds.get(next, Kind.NONE)) and decks[next] - decks[cell] > 70:
				return true
	return false


## Level of the deck of a kind (cm above zero, like `decks`).
func level_of(kind: int) -> int:
	return roundi(_sim.region.water_level_m() * 100.0) + DECK[kind]


## Stairs up to a higher deck: for feet only.
func is_stairs(cell: int) -> bool:
	var kind: int = kinds.get(cell, Kind.NONE)
	return is_low(kind) and decks[cell] > level_of(kind)


## Height people walk at: the ground, the bridge over it or the walkway of a wall (metres).
func height_m(x: int, z: int) -> float:
	var map := _sim.region
	if not decks.is_empty() and map.in_bounds(x, z):
		var cell := map.index(x, z)
		if decks.has(cell):
			return decks[cell] / 100.0
	if not _sim.walls.cells.is_empty() and map.in_bounds(x, z):
		var cell := map.index(x, z)
		if _sim.walls.has(cell) and not kinds.has(cell):
			return _sim.walls.tops[cell] / 100.0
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
func plan(from: Vector2i, to: Vector2i, kind: int, stairs := Stairs.AUTO) -> RoadPlan:
	var p := _plan(from, to, kind, stairs)
	if not (_sim.harbour.reserved.is_empty() and _sim.fleet.occupied.is_empty()) and p.problem in [Problem.NONE, Problem.COST]:
		for cell: int in p.cells:
			if _sim.harbour.reserved.has(cell) or _sim.fleet.occupied.has(cell):
				p.problem = Problem.SHIP
				break
	return p


func _plan(from: Vector2i, to: Vector2i, kind: int, stairs: int) -> RoadPlan:
	if is_harbour(kind):
		return _plan_harbour(from, to, kind, stairs)
	var map := _sim.region
	var top := Vector2i.ONE * (map.size - WIDTH)
	from = from.clamp(Vector2i.ZERO, top)
	to = to.clamp(Vector2i.ZERO, top)
	var d := (to - from).abs()
	var on_harbour := is_harbour(kinds.get(map.index(from.x, from.y), Kind.NONE))
	if mini(d.x, d.y) > 0 and not (kind == Kind.NONE and on_harbour) and (mini(d.x, d.y) <= STRAIGHTEN or (kind != Kind.NONE and _crosses_water(from, to))):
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
	var through := _through_walls(line)
	for at: Vector2i in line:
		for cell: int in _brush(at):
			if p.cells.has(cell) or p.blocked.has(cell):
				continue
			if _sim.buildings.occupancy[cell] != 0 and not (through and _sim.walls.may_pass(cell)) or cell == _sim.routine.campfire or map.is_crag(cell):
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


## The line crosses walls, and does not run along inside one.
func _through_walls(line: Array[Vector2i]) -> bool:
	var run := 0
	for at: Vector2i in line:
		run = run + 1 if _sim.walls.has(_sim.region.index(at.x, at.y)) else 0
		if run > WallSystem.ARCH:
			return false
	return true


## Builds (or removes) the road. False when it cannot be done (the player is told why).
func build(from: Vector2i, to: Vector2i, kind: int, stairs := Stairs.AUTO) -> bool:
	var p := plan(from, to, kind, stairs)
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
			flush.erase(cell)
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
		else:
			decks.erase(cell)
	var changed := PackedInt32Array(p.cells.keys())
	for cell: int in p.flush:
		if p.flush[cell]:
			flush[cell] = p.flush[cell]
		else:
			flush.erase(cell)
	changed.append_array(_settle_stairs())
	for cell: int in p.cells:
		if _sim.walls.has(cell):
			_sim.walls.mark(cell)
			_sim.walls.version += 1
	_sim.routine.on_roads_changed(p.cells)
	ground_taken(changed, trees)
	return true


## A single cell under a gate changes; whoever calls it tells the others (ground_taken).
func put(cell: int, kind: int, along := false, deck := 0) -> void:
	decks.erase(cell)
	flush.erase(cell)
	along_x.erase(cell)
	if kind == Kind.NONE:
		kinds.erase(cell)
		return
	kinds[cell] = kind
	if along:
		along_x[cell] = true
	if kind == Kind.BRIDGE:
		decks[cell] = deck


## Roads or walls changed there, and these trees are gone: everybody who cares is told.
func ground_taken(changed: PackedInt32Array, trees: PackedInt32Array) -> void:
	if not trees.is_empty():
		_sim.events.trees_removed.emit(trees)
	version += 1
	_sim.paths.on_roads_changed(changed, trees)
	_sim.moats.on_ground_taken(changed)
	_sim.gardens.on_ground_taken()
	_sim.feast.on_ground_taken()
	_sim.harbour.on_roads_changed()
	_sim.fleet.on_roads_changed()
	_sim.events.roads_changed.emit(changed)


## A pier (a straight line) or a quay (a rectangle between the two corners): a level deck over the water and
## over lower ground, with a ramp down to the land.
func _plan_harbour(from: Vector2i, to: Vector2i, kind: int, stairs: int) -> RoadPlan:
	var map := _sim.region
	var whole := Rect2i(0, 0, map.size, map.size)
	from = from.clamp(Vector2i.ZERO, whole.end - Vector2i.ONE)
	to = to.clamp(Vector2i.ZERO, whole.end - Vector2i.ONE)
	var d := (to - from).abs()
	var p := RoadPlan.new()
	p.along_x = d.x >= d.y
	if not is_quay(kind):
		to = Vector2i(to.x, from.y) if p.along_x else Vector2i(from.x, to.y)
		# a pier ends where its posts no longer reach the bed
		var across := Vector2i(0, 1) if p.along_x else Vector2i(1, 0)
		var line := _line(from, to)
		for i: int in range(1, line.size()):
			if _too_deep(line[i]) or _too_deep(line[i] - across) or _too_deep(line[i] + across):
				to = line[i - 1]
				p.shortened = true
				break
	p.from = from
	p.to = to
	var area := Rect2i(from.min(to), (to - from).abs() + Vector2i.ONE)
	for axis: int in 2:
		if area.size[axis] < HARBOUR_WIDTH and (is_quay(kind) or axis == (1 if p.along_x else 0)):
			area.position[axis] -= (HARBOUR_WIDTH - area.size[axis]) >> 1
			area.size[axis] = HARBOUR_WIDTH
	area.position = area.position.clamp(Vector2i.ZERO, whole.end - area.size.min(whole.size))
	area = area.intersection(whole)
	p.area = area
	p.length = area.size.x if p.along_x else area.size.y
	var level := level_of(kind)
	var deep := false
	var wet := false
	for z: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var cell := map.index(x, z)
			var old: int = kinds.get(cell, Kind.NONE)
			if _sim.buildings.occupancy[cell] != 0 or cell == _sim.routine.campfire or old == Kind.BRIDGE:
				p.blocked.append(cell)
			elif _too_deep(Vector2i(x, z)):
				p.blocked.append(cell)
				deep = true
			elif is_harbour(old) and level_of(old) > level:
				continue  # a lower deck does not take the place of a higher one
			elif level > _ground_cm(cell) and (old != kind or decks[cell] < level):
				p.cells[cell] = kind
				p.decks[cell] = level
				wet = wet or map.is_water(x, z)
				p.depth = maxf(p.depth, map.water_level_m() - map.height_m(x, z))
	_plan_joins(p, kind, stairs)
	_plan_ramps(p, kind)
	var metres := 0.0
	for cell: int in p.cells:
		metres += (p.decks[cell] - _ground_cm(cell)) / 100.0
	p.cost = harbour_cost(kind, p.cells.size(), metres)
	if deep:
		p.problem = Problem.TOO_DEEP
	elif p.cells.is_empty():
		p.problem = Problem.NOTHING if p.flush.is_empty() else Problem.NONE
	elif not wet:
		p.problem = Problem.DRY
	elif not _reachable(p):
		p.problem = Problem.NO_SHORE
	elif not _sim.setup.free_building and not _sim.stockpile.has_all(p.cost):
		p.problem = Problem.COST
	return p


## Where the new decks meet others: one free cell between them is filled, and a deck of the other height gets
## stairs or a wall (Stairs).
func _plan_joins(p: RoadPlan, kind: int, stairs: int) -> void:
	var map := _sim.region
	var level := level_of(kind)
	for i: int in 4:
		var side := PathGrid.NEIGHBOURS[i]
		for at: Vector2i in _edge(p.area, side):
			var gap := at + side
			var far := gap + side
			if not map.in_bounds(far.x, far.y) or p.cells.get(map.index(at.x, at.y), kinds.get(map.index(at.x, at.y), 0)) != kind:
				continue
			var gap_cell := map.index(gap.x, gap.y)
			var other: int = kinds.get(map.index(far.x, far.y), Kind.NONE)
			var there: int = kinds.get(gap_cell, Kind.NONE)
			if not is_harbour(other) or (there != Kind.NONE and there != kind):
				continue
			if there == Kind.NONE:
				if _sim.buildings.occupancy[gap_cell] != 0 or gap_cell == _sim.routine.campfire or _too_deep(gap) \
						or level <= _ground_cm(gap_cell):
					continue
				p.cells[gap_cell] = kind
				p.decks[gap_cell] = level
				p.depth = maxf(p.depth, map.water_level_m() - map.height_m(gap.x, gap.y))
			if is_low(kind) and is_high(other):
				_join(p, gap, i, stairs != Stairs.YES)
			elif is_high(kind) and is_low(other):
				_join(p, far, i ^ 1, stairs != Stairs.YES)
	for z: int in range(p.area.position.y, p.area.end.y):
		for x: int in range(p.area.position.x, p.area.end.x):
			var cell := map.index(x, z)
			if p.cells.get(cell, kinds.get(cell, Kind.NONE)) != kind:
				continue
			for i: int in 4:
				var n := Vector2i(x, z) + PathGrid.NEIGHBOURS[i]
				if not map.in_bounds(n.x, n.y):
					continue
				var next := map.index(n.x, n.y)
				var other: int = p.cells.get(next, kinds.get(next, Kind.NONE))
				if is_low(kind) and is_high(other):
					_join(p, Vector2i(x, z), i, stairs == Stairs.NO)
				elif is_high(kind) and is_low(other):
					_join(p, n, i ^ 1, stairs == Stairs.NO)


## A low deck's cell beside a high one: a wall or stairs there, also for the preview.
func _join(p: RoadPlan, low: Vector2i, side: int, wall: bool) -> void:
	var map := _sim.region
	_set_flush(p, map.index(low.x, low.y), side, wall)
	if wall:
		p.walls[map.index(low.x, low.y)] = true
		return
	for k: int in 3:
		var step := low - PathGrid.NEIGHBOURS[side] * k
		if not map.in_bounds(step.x, step.y):
			break
		var cell := map.index(step.x, step.y)
		if not is_low(p.cells.get(cell, kinds.get(cell, Kind.NONE))):
			break
		p.stairs[cell] = true


## Notes a change of `flush` in the plan.
func _set_flush(p: RoadPlan, cell: int, side: int, on: bool) -> void:
	var now: int = flush.get(cell, 0)
	var bits: int = p.flush.get(cell, now)
	bits = bits | (1 << side) if on else bits & ~(1 << side)
	if bits != now:
		p.flush[cell] = bits
	else:
		p.flush.erase(cell)


## Boards and posts, or stone; more of it the deeper the bed is.
static func harbour_cost(kind: int, cells: int, metres: float) -> Dictionary[StringName, int]:
	var out: Dictionary[StringName, int] = {}
	if cells == 0:
		return out
	if is_quay(kind):
		out[&"stone"] = ceili(metres / 12.0)
	else:
		out[&"planks"] = ceili(cells / 2.0)
		out[&"wood"] = ceili(metres / 12.0)
	return out


## The deck goes down to the land where it meets it: a pier at its ends, a quay along the side with most land.
func _plan_ramps(p: RoadPlan, kind: int) -> void:
	var map := _sim.region
	var sides: Array[Vector2i] = []
	if is_quay(kind):
		var most := 0
		for side: Vector2i in PathGrid.NEIGHBOURS:
			var land := 0
			for at: Vector2i in _edge(p.area, side):
				var next := at + side
				if p.cells.has(map.index(at.x, at.y)) and map.in_bounds(next.x, next.y) and not map.is_water(next.x, next.y):
					land += 1
			if land > most:
				most = land
				sides = [side]
	else:
		var along := Vector2i(1, 0) if p.along_x else Vector2i(0, 1)
		sides = [along, -along]
	for side: Vector2i in sides:
		for at: Vector2i in _edge(p.area, side):
			if not p.cells.has(map.index(at.x, at.y)):
				continue
			var deck := level_of(kind)
			while true:
				at += side
				deck -= RAMP
				if not map.in_bounds(at.x, at.y) or map.is_water(at.x, at.y):
					break
				var cell := map.index(at.x, at.y)
				if deck <= _ground_cm(cell) or _sim.buildings.occupancy[cell] != 0 or cell == _sim.routine.campfire \
						or decks.has(cell):
					break
				p.cells[cell] = kind
				p.decks[cell] = deck


static func _edge(area: Rect2i, side: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if side.x != 0:
		for z: int in range(area.position.y, area.end.y):
			out.append(Vector2i(area.end.x - 1 if side.x > 0 else area.position.x, z))
	else:
		for x: int in range(area.position.x, area.end.x):
			out.append(Vector2i(x, area.end.y - 1 if side.y > 0 else area.position.y))
	return out


## One can step onto it from the land, a bridge or another part of the harbour.
func _reachable(p: RoadPlan) -> bool:
	var map := _sim.region
	for cell: int in p.cells:
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var n := Vector2i(cell % map.size, _row(cell)) + d
			if not map.in_bounds(n.x, n.y):
				continue
			var next := map.index(n.x, n.y)
			if p.cells.has(next):
				continue
			if decks.has(next) or (not map.is_water(n.x, n.y) and absi(_ground_cm(next) - p.decks[cell]) <= 100):
				return true
	return false


func _too_deep(at: Vector2i) -> bool:
	var map := _sim.region
	return map.in_bounds(at.x, at.y) and map.is_water(at.x, at.y) \
		and map.water_level_m() - map.height_m(at.x, at.y) > harbour_depth()


func _ground_cm(cell: int) -> int:
	return roundi(_sim.region.heights[cell] * RegionMap.HEIGHT_STEP * 100.0)


## Rows of stairs on low decks along high ones. Returns the cells that changed.
func _settle_stairs() -> PackedInt32Array:
	var out := PackedInt32Array()
	var map := _sim.region
	for cell: int in kinds:
		var kind := kinds[cell]
		if not is_low(kind) or decks[cell] < level_of(kind):
			continue
		var deck := level_of(kind)
		var p := Vector2i(cell % map.size, _row(cell))
		for i: int in 4:
			var d := PathGrid.NEIGHBOURS[i]
			var last := cell
			for far: int in range(1, 4):
				var n := p + d * far
				if not map.in_bounds(n.x, n.y):
					break
				var next := map.index(n.x, n.y)
				var other: int = kinds.get(next, Kind.NONE)
				if is_high(other):
					if decks[next] == level_of(other) and not flush.get(last, 0) & (1 << i):
						deck = maxi(deck, decks[next] - STAIRS * far)
					break
				if not is_low(other):
					break
				last = next
		if deck != decks[cell]:
			decks[cell] = deck
			out.append(cell)
	return out


func _plan_removal(p: RoadPlan, line: Array[Vector2i]) -> void:
	# started on a pier or a quay: everything of the harbour in the rectangle goes
	var harbour: Dictionary[int, Vector2] = {}
	var map := _sim.region
	if is_harbour(kinds.get(map.index(p.from.x, p.from.y), Kind.NONE)):
		var area := Rect2i(p.from.min(p.to), (p.to - p.from).abs() + Vector2i.ONE * WIDTH).intersection(Rect2i(0, 0, map.size, map.size))
		line = []
		for z: int in range(area.position.y, area.end.y):
			for x: int in range(area.position.x, area.end.x):
				var cell := map.index(x, z)
				var kind: int = kinds.get(cell, Kind.NONE)
				if is_harbour(kind) and _sim.buildings.occupancy[cell] == 0:
					p.cells[cell] = Kind.NONE
					harbour[kind] = harbour.get(kind, Vector2.ZERO) + Vector2(1.0, (decks[cell] - _ground_cm(cell)) / 100.0)
	var planks := 0
	var bridge := 0
	var queue: Array[int] = []
	for at: Vector2i in line:
		for cell: int in _brush(at):
			if kinds.has(cell) and not is_harbour(kinds[cell]) and not p.cells.has(cell) and not _sim.walls.towers.owned.has(cell):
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
				if is_bridge(next) and not p.cells.has(next) and not _sim.walls.towers.owned.has(next):
					p.cells[next] = Kind.NONE
					queue.append(next)
	var full := cost_of(planks, bridge)
	for kind: int in harbour:
		var part := harbour_cost(kind, int(harbour[kind].x), harbour[kind].y)
		for good: StringName in part:
			full[good] = full.get(good, 0) + part[good]
	for good: StringName in full:
		@warning_ignore("integer_division")
		p.cost[good] = full[good] / 2
	if p.cells.is_empty():
		p.problem = Problem.NOTHING


## How deep the water under piers and quays may be (m).
func harbour_depth() -> float:
	return _sim.privileges.value(Privileges.HARBOUR_DEPTH, _sim.balance.harbour_depth)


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
				if has_deck(cell) or _sim.buildings.occupancy[cell] != 0:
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
		if (_sim.region.terrain[cell] == RegionMap.WATER or _sim.moats.has(cell)) and not has_deck(cell):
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


## [cell, kind, along x + 2 × flush, deck, cell, ...]
func to_dict() -> Array:
	var out: Array = []
	for cell: int in kinds:
		out.append_array([cell, kinds[cell], (1 if along_x.has(cell) else 0) + 2 * flush.get(cell, 0), decks.get(cell, 0)])
	return out


func from_dict(list: Array) -> void:
	version += 1
	kinds.clear()
	along_x.clear()
	decks.clear()
	flush.clear()
	for i: int in range(0, list.size() - 3, 4):
		var cell := int(list[i])
		kinds[cell] = int(list[i + 1])
		if int(list[i + 2]) & 1:
			along_x[cell] = true
		if int(list[i + 2]) > 1:
			flush[cell] = int(list[i + 2]) >> 1
		if kinds[cell] >= Kind.BRIDGE:
			decks[cell] = int(list[i + 3])
