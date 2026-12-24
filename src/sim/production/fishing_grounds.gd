class_name FishingGrounds
extends RefCounted
## Where the people of a fisher's hut fish: places at the edge of the water that can be reached from its door without
## getting wet, the landing where its rowing boats lie, and the waters those row to. It follows from the ground, the
## buildings and the roads alone, so it is not saved; trees and ships are looked at only when somebody sets out.

## Places for rods: how many, how far from each other, and how high above the water at most (m).
const MOST_PLACES := 8
const PLACE_GAP := 3
const HIGHEST := 1.3
const FEWEST_PLACES := 2
## How far from the landing boats go (cells), and the nearest water worth rowing to.
const ROW_REACH := 24
const ROW_LEAST := 6
const MOST_WATERS := 10
## A boat lies with its bow at the bank: cells along the bank and out for each.
const BOAT_WIDE := 2
const BOAT_LONG := 4
## Boats go straight out this far before they turn, so that they pass the others at the landing.
const STRAIGHT := 6

## [x, z, dx, dz]: the cell and the direction of the water.
var places: Array[Vector4i] = []
## The same for the landing (only when boats > 0).
var landing := Vector4i.ZERO
var boats := 0
## The boats lie at the landing stage of the hut (LandingStage); the way there from its door, both ends included.
var stage := false
var walkway := PackedInt32Array()
## Cells of water where boats stop to fish.
var waters: Array[int] = []


## quick: only whether there are enough places for rods.
static func find(sim: Simulation, b: Building, radius: int, quick := false) -> FishingGrounds:
	var g := FishingGrounds.new()
	var map := sim.region
	var rect := b.rect()
	var door := b.door()
	var own: Dictionary[int, bool] = {}
	for cell: int in b.shape:
		own[cell] = true
	var start := sim.paths.nearest_free(door.x, door.y, 3)
	if start < 0 or not _water_near(sim, rect.get_center(), radius):
		return g
	var middle := rect.get_center()
	var taken := _boats_of_the_port(sim)
	var banks: Array[Vector4i] = []
	var seen: Dictionary[int, bool] = {start: true}
	var queue: Array[int] = [start]
	var i := 0
	while i < queue.size():
		var cell := queue[i]
		i += 1
		@warning_ignore("integer_division")
		var p := Vector2i(cell % map.size, cell / map.size)
		var dry := sim.roads.height_m(p.x, p.y) - map.water_level_m()
		for d: Vector2i in PathGrid.NEIGHBOURS:
			var q := p + d
			if not map.in_bounds(q.x, q.y):
				continue
			if _open(sim, q) and not own.has(map.index(q.x, q.y)):
				if dry <= HIGHEST and dry > 0.0 and _open(sim, q + d) and not taken.has(q):
					var bank := Vector4i(p.x, p.y, d.x, d.y)
					banks.append(bank)
					if quick and g._apart(bank):
						g.places.append(bank)
						if g.enough():
							return g
				continue
			var next := map.index(q.x, q.y)
			if not seen.has(next) and (q - middle).length_squared() <= radius * radius and not rect.has_point(q) and sim.paths.can_stand(q.x, q.y):
				seen[next] = true
				queue.append(next)
	if not quick:
		var def: BuildingDef = sim.building_defs[b.def_id]
		if not b.stage.is_empty() and not b.adding and _room_for_boats(sim, LandingStage.bank(def, b, map.size), 2, taken):
			g.landing = LandingStage.bank(def, b, map.size)
			g._find_waters(sim)
			g.stage = not g.waters.is_empty()
			g.boats = 2 if g.stage else 0
			g.walkway = LandingStage.walkway(sim, def, b)
		if g.boats == 0:
			g._find_landing(sim, banks, taken)
	g._find_places(banks)
	if g.boats and not g.stage and not g.enough():
		# the boats would leave no room for rods
		g.boats = 0
		g.waters.clear()
		g._find_places(banks)
	return g


func _find_places(banks: Array[Vector4i]) -> void:
	places.clear()
	for bank: Vector4i in banks:
		if places.size() == MOST_PLACES:
			return
		if boats == 0 or maxi(absi(bank.x - landing.x), absi(bank.y - landing.y)) > BOAT_WIDE + 2:
			if _apart(bank):
				places.append(bank)


func _apart(bank: Vector4i) -> bool:
	for other: Vector4i in places:
		if maxi(absi(bank.x - other.x), absi(bank.y - other.y)) < PLACE_GAP:
			return false
	return true


func _find_landing(sim: Simulation, banks: Array[Vector4i], taken: Dictionary[Vector2i, bool]) -> void:
	for count: int in [2, 1]:
		for bank: Vector4i in banks:
			if boats == 0 and _room_for_boats(sim, bank, count, taken):
				landing = bank
				boats = count
	if boats:
		_find_waters(sim)
		if waters.is_empty():
			boats = 0


## Whether boats from a landing there get to waters worth it.
static func reaches_waters(sim: Simulation, bank: Vector4i) -> bool:
	var g := FishingGrounds.new()
	g.landing = bank
	g._find_waters(sim)
	return not g.waters.is_empty()


func enough() -> bool:
	return places.size() >= FEWEST_PLACES


## Where a boat lies at the landing: x, z (m) and the direction of its bow.
func berth(boat: int) -> Vector3:
	var out := Vector2(landing.z, landing.w)
	var along := Vector2(absf(out.y), absf(out.x))
	var at := Vector2(landing.x + 0.5, landing.y + 0.5) + along * ((-0.5 if boat == 0 else 1.5) + (0.0 if boats == 2 else 1.0)) + out * 2.6
	return Vector3(at.x, at.y, atan2(-out.x, -out.y))


## The way of a boat over the water, both ends included: from the landing, or back to it. Empty when there is none
## (something was built there, or a ship needs the water).
func way(sim: Simulation, from: int, to: int) -> PackedInt32Array:
	var size := sim.region.size
	var shore := landing.y * size + landing.x
	var out := PackedInt32Array()
	var start := to if from == shore else from
	# from the water towards the landing, then turned round if needed
	var ahead := landing.w * size + landing.z
	var first := shore + ahead * STRAIGHT
	var before := _spread(sim, first, _taken(sim), start)
	if not before.has(start):
		return out
	for i: int in range(1, STRAIGHT):
		if sim.harbour.reserved.has(shore + ahead * i) or sim.fleet.occupied.has(shore + ahead * i):
			return out
	var cell := start
	while cell != first:
		out.append(cell)
		cell = before[cell]
	for i: int in range(STRAIGHT, -1, -1):
		out.append(shore + ahead * i)
	if from == shore:
		out.reverse()
	return out


## Water that ships need now.
static func _taken(sim: Simulation) -> Dictionary[int, bool]:
	if sim.harbour.reserved.is_empty():
		return sim.fleet.occupied
	return sim.harbour.reserved.merged(sim.fleet.occupied)


func _find_waters(sim: Simulation) -> void:
	var map := sim.region
	var first := map.index(landing.x + landing.z * STRAIGHT, landing.y + landing.w * STRAIGHT)
	var before := _spread(sim, first, sim.fleet.occupied)
	var good: Array[int] = []
	for cell: int in before:
		@warning_ignore("integer_division")
		var p := Vector2i(cell % map.size, cell / map.size)
		if maxi(absi(p.x - landing.x), absi(p.y - landing.y)) >= ROW_LEAST and map.water_level_m() - map.height_m(p.x, p.y) >= 0.5:
			good.append(cell)
	# spread over all of them, the far ones as well
	for i: int in mini(MOST_WATERS, good.size()):
		var pick := floori((i + RegionGenerator.hash01(map.world_seed + 83, first, i)) * good.size() / float(MOST_WATERS))
		var cell := good[clampi(pick, 0, good.size() - 1)]
		if cell not in waters:
			waters.append(cell)


## Water boats can reach from a cell: each cell -> the next one on the way back. Stops at `until` when it gets there.
func _spread(sim: Simulation, first: int, keep: Dictionary[int, bool], until := -1) -> Dictionary[int, int]:
	var map := sim.region
	# what is water around the landing, with an edge that is not
	var side := ROW_REACH * 2 + 3
	var from := Vector2i(landing.x - ROW_REACH - 1, landing.y - ROW_REACH - 1)
	var water := PackedByteArray()
	water.resize(side * side)
	for z: int in range(maxi(1, -from.y), mini(side - 1, map.size - from.y)):
		for x: int in range(maxi(1, -from.x), mini(side - 1, map.size - from.x)):
			var there := (z + from.y) * map.size + x + from.x
			if map.terrain[there] == RegionMap.WATER and not sim.roads.has(there) and sim.buildings.occupancy[there] == 0:
				water[z * side + x] = 1
	# not through the boats lying at the landing
	for k: int in range(-1, BOAT_WIDE * 2 - 1):
		for j: int in range(1, BOAT_LONG + 1):
			var x := ROW_REACH + 1 + k * absi(landing.w) + j * landing.z
			var z := ROW_REACH + 1 + k * absi(landing.z) + j * landing.w
			water[z * side + x] = 0
	var steps := PackedInt32Array([1, -1, side, -side, side + 1, side - 1, -side + 1, -side - 1])
	var before: Dictionary[int, int] = {first: first}
	@warning_ignore("integer_division")
	var start := (first / map.size - from.y) * side + first % map.size - from.x
	water[start] = 2
	var queue := PackedInt32Array([start])
	var i := 0
	while i < queue.size():
		var at := queue[i]
		i += 1
		@warning_ignore("integer_division")
		var cell := (at / side + from.y) * map.size + at % side + from.x
		if cell == until:
			break
		for k: int in 8:
			var q := at + steps[k]
			if water[q] != 1:
				continue
			# not across a corner of the land
			if k >= 4 and (not water[at + (1 if k % 2 == 0 else -1)] or not water[at + (side if k < 6 else -side)]):
				continue
			@warning_ignore("integer_division")
			var x := q % side
			@warning_ignore("integer_division")
			var z := q / side
			# room to pass: water on all four sides, but for the landing itself
			if maxi(absi(x - ROW_REACH - 1), absi(z - ROW_REACH - 1)) > BOAT_LONG \
					and not (water[q + 1] and water[q - 1] and water[q + side] and water[q - side]):
				continue
			var next := (z + from.y) * map.size + x + from.x
			if keep.has(next):
				continue
			water[q] = 2  # been here
			before[next] = cell
			queue.append(q)
	return before


## A quick look at every third cell, so that places far from water cost nothing.
static func _water_near(sim: Simulation, middle: Vector2i, radius: int) -> bool:
	for z: int in range(-radius, radius + 1, 3):
		for x: int in range(-radius, radius + 1, 3):
			if sim.region.in_bounds(middle.x + x, middle.y + z) and sim.region.is_water(middle.x + x, middle.y + z):
				return true
	return false


static func _room_for_boats(sim: Simulation, bank: Vector4i, count: int, taken: Dictionary[Vector2i, bool]) -> bool:
	var out := Vector2i(bank.z, bank.w)
	var along := Vector2i(absi(out.y), absi(out.x))
	for k: int in range(-1 if count == 2 else 0, BOAT_WIDE * count - (1 if count == 2 else 0)):
		for j: int in range(1, STRAIGHT + 2):
			var at := Vector2i(bank.x, bank.y) + along * k + out * j
			if not _open(sim, at) or taken.has(at):
				return false
	return true


## Water with nothing built over it.
static func _open(sim: Simulation, at: Vector2i) -> bool:
	return sim.region.in_bounds(at.x, at.y) and sim.region.is_water(at.x, at.y) and not sim.roads.has(sim.region.index(at.x, at.y)) \
		and sim.buildings.occupancy[sim.region.index(at.x, at.y)] == 0


## Water where the harbour's own rowing boats lie, and what our ships need.
static func _boats_of_the_port(sim: Simulation) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}
	for cell: int in sim.fleet.occupied:
		@warning_ignore("integer_division")
		out[Vector2i(cell % sim.region.size, cell / sim.region.size)] = true
	for boat: Vector4i in sim.harbour.layout.boats:
		var d := Vector2i(boat.z, boat.w)
		var side := Vector2i(absi(d.y), absi(d.x))
		for k: int in PortLayout.BOAT_LENGTH:
			for j: int in [1, 2]:
				out[Vector2i(boat.x, boat.y) + side * k + d * j] = true
	return out
