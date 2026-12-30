class_name HomeYard
extends RefCounted
## The small things by a house and the washing day (after assets/concepts/buildings/house_details_v01.jpg): where each stands
## (in the building before turning, as in BuildingModels), and who hangs the washing out when. Only looks: the line takes
## free ground beside the house and goes away as soon as something is built there.

## The washing: hung out in the early morning, taken in before going to bed (minutes of the day).
const HANG_FROM := 5 * 60 + 4
const TAKE_FROM := 20 * 60 + 45
const HANG_TICKS := 4.0
const TAKE_TICKS := 2.0
const PACE := 0.6
## When the lamp by the door is lit.
const LAMP_FROM := 18 * 60 + 20
## Evenings on the bench.
const SIT_FROM := 20 * 60 + 10
const SIT_TO := 21 * 60 + 20
## The line: length, how far from the house it and the one who hangs things up are.
const LINE := 2.8
const LINE_OUT := 1.35
const STAND_OUT := 0.72
const HIGH := 1.85
## How many steps the ground may be higher or lower than the house.
const LEVEL := 3
const SEAT := 0.5

const SHIRTS: Array[Color] = [Color(0.62, 0.24, 0.19), Color(0.33, 0.47, 0.62), Color(0.74, 0.58, 0.26), Color(0.90, 0.86, 0.76),
	Color(0.40, 0.50, 0.30), Color(0.60, 0.44, 0.30), Color(0.24, 0.34, 0.48), Color(0.74, 0.42, 0.28)]
const TROUSERS: Array[Color] = [Color(0.36, 0.26, 0.17), Color(0.38, 0.37, 0.36), Color(0.23, 0.34, 0.50), Color(0.50, 0.36, 0.24),
	Color(0.50, 0.23, 0.18), Color(0.34, 0.44, 0.24)]
const CLAY := Color("#b5653f", 0.0)
const SPRUCE := Color("#33513a", 0.0)
const GARMENTS: Array[StringName] = [&"shirt", &"trousers", &"dress", &"sheet", &"sock"]


## A washing line: where it is in the world, and the way to it from the door.
class Line:
	var from: Vector3
	var to: Vector3
	## From the door around the house; the last one is the middle of the line.
	var way := PackedVector2Array()
	var cells := PackedInt32Array()
	var length := 0.0

	func along(d: float) -> Vector2:
		for i: int in range(1, way.size()):
			var part := way[i - 1].distance_to(way[i])
			if d <= part:
				return way[i - 1].lerp(way[i], d / maxf(part, 0.001))
			d -= part
		return way[-1]


## What somebody of the family does with the washing at a moment of the day.
class Washing:
	## Pieces on the line.
	var hung := 0
	## How far on the way (m, -1 = nobody is there), whether they come back, and whether they are at the line.
	var on_way := -1.0
	var back := false
	var busy := false
	## 0..1 along the line.
	var at := 0.5


# --- time ---------------------------------------------------------------------------------------------------

## Every other day; in winter seldom.
static func wash_day(id: int, day: int, winter: bool) -> bool:
	return HomeComforts.wash_day(id, day, winter)


## rain: the minute at which it begins to rain that day (-1 = it stays dry): then it is taken in at once, and before a rainy
## morning nothing is hung out.
static func washing(id: int, minute: float, pieces: int, length: float, rain := -1) -> Washing:
	var w := Washing.new()
	var walk := length / PACE
	var start := HANG_FROM + absi(hash(Vector2i(id, 12))) % 8
	var evening := TAKE_FROM + absi(hash(Vector2i(id, 13))) % 10
	if rain >= 0:
		if rain < start + walk * 2.0 + pieces * HANG_TICKS + 20.0:
			return w
		evening = mini(evening, rain + absi(hash(Vector2i(id, 14))) % 6)
	var takes := minute >= evening
	var t := minute - (evening if takes else start)
	var each := TAKE_TICKS if takes else HANG_TICKS
	if t < 0.0:
		return w
	var done := clampi(floori((t - walk) / each), 0, pieces)
	w.hung = pieces - done if takes else done
	if t < walk:
		w.on_way = t * PACE
	elif t < walk + pieces * each:
		w.on_way = length
		w.busy = true
		w.at = (done + 0.5) / pieces
	elif t < walk * 2.0 + pieces * each:
		w.on_way = length - (t - walk - pieces * each) * PACE
		w.back = true
	return w


## Who hangs it out: one of the grown-ups at home, by turns.
static func washes(sim: Simulation, h: Household, day: int) -> int:
	var home: Array[int] = []
	for id: int in h.members():
		if _at_home(sim, id):
			home.append(id)
	return home[posmod(day, home.size())] if not home.is_empty() else 0


static func _at_home(sim: Simulation, id: int) -> bool:
	var c: Citizen = sim.population.citizens[id]
	return c.stage != Citizen.Stage.CHILD and c.act == Citizen.Act.HOME and c.walk == null


## Who sits on the bench in the evening.
static func sitters(sim: Simulation, h: Household, but := 0) -> Array[int]:
	var out: Array[int] = []
	for id: int in h.members():
		if id != but and out.size() < HomeLife.SEATS and _at_home(sim, id):
			out.append(id)
	return out


## The washing of a family: [kind, colour, size, width]. Their own clothes, a sheet, and one sock (nobody knows where the other is).
static func clothes(sim: Simulation, h: Household) -> Array[Array]:
	var out: Array[Array] = []
	var room := LINE - 0.35
	var turn := 0
	var all: Array[Array] = [[&"sheet", Color(0.95, 0.92, 0.84), 1.0, 0.86], [&"sock", Color(0.72, 0.27, 0.2), 1.0, 0.16]]
	for id: int in h.members():
		var c: Citizen = sim.population.citizens[id]
		var size := 1.0 if c.stage != Citizen.Stage.CHILD else 0.62
		var shirt := SHIRTS[(c.appearance_seed >> 16) % 8]
		if c.female:
			all.append([&"dress", shirt, size, 0.56 * size])
		elif turn % 2 == 0:
			all.append([&"shirt", shirt, size, 0.6 * size])
		else:
			all.append([&"trousers", TROUSERS[(c.appearance_seed >> 20) % 6], size, 0.42 * size])
		turn += 1
	for piece: Array in all:
		if room - (piece[3] as float) >= 0.0:
			room -= piece[3] as float
			out.append(piece)
	# the sheet hangs in the middle, the sock at the end
	if out.size() > 3:
		var sheet: Array = out.pop_front()
		var sock: Array = out.pop_front()
		@warning_ignore("integer_division")
		out.insert(out.size() / 2, sheet)
		out.append(sock)
	return out


# --- places -------------------------------------------------------------------------------------------------

## Something against a wall: its middle, looking away from the house.
static func _against(def: BuildingDef, wall: int, u: float, y: float, d: float) -> Transform3D:
	var f := HouseModels.Face.new(BuildingModels.covered(def), wall)
	return Transform3D(Basis(f.u, Vector3.UP, f.n), f.at(u, y, d))


## The middle of the bench. A house with a floor along its front has it at the side.
static func bench(def: BuildingDef, b: Building) -> Transform3D:
	var s := HouseModels.look(def, HouseModels.look_of(b))
	if TownModels.has(def):
		return _against(def, 2, TownModels.BENCH_U, HouseModels.SLAB, 0.26)
	if s.porch == 2:
		return _against(def, 0, 0.0, HouseModels.SLAB, 0.26)
	return _against(def, 2, -1.24 if s.bench else [-0.86, -1.1, -1.5][s.size] as float, HouseModels.SLAB, 0.26)


static func seat(def: BuildingDef, b: Building, place: int) -> Transform3D:
	return bench(def, b) * Transform3D(Basis.IDENTITY, Vector3(-0.29 + 0.58 * place, 0, 0.16))


static func door(def: BuildingDef) -> Vector3:
	return Vector3(door_u(def, HouseModels.look(def, 0)), 0, BuildingModels.covered(def).end.y + 0.75)


static func door_u(def: BuildingDef, s: HouseModels.Look) -> float:
	return TownModels.DOOR_U if TownModels.has(def) else HouseModels._door_u(s)


## What stands by the house: [name, place in the building].
static func things(sim: Simulation, b: Building, def: BuildingDef, h: Household) -> Array[Array]:
	var out: Array[Array] = []
	var s := HouseModels.look(def, HouseModels.look_of(b))
	var days := HomeLife.days(sim, h)
	var season := sim.calendar.season(sim.tick)
	var town := TownModels.has(def)
	var mark := door_u(def, s)
	var step := 0.7 if s.size == 2 else 0.58
	var half := BuildingModels.covered(def).size.x * 0.5
	var pot: StringName = [&"pot_spring", &"pot_summer", &"pot_autumn", &"pot_winter"][season]
	out.append([pot, _against(def, 2, mark + step + 0.2, HouseModels.SLAB, 0.21)])
	if days >= HomeLife.BENCH and not s.bench:
		out.append([&"bench", bench(def, b)])
	if days >= HomeLife.MORE_FLOWERS:
		var floor_y := 0.2 if s.porch == 2 else HouseModels.SLAB
		out.append([pot, _against(def, 2, mark - step - 0.17, floor_y, 0.2)])
		if season == 2:
			out.append([&"pumpkin", _against(def, 2, half - 0.14, HouseModels.SLAB, 0.24)])
	if sim.comforts.dishes.has(b.id):
		# jugs and a bowl by the wall, washed and drying
		out.append([&"dishes", _against(def, 3, -1.3, HouseModels.SLAB, 0.22) if town else _against(def, 0, BuildingModels.covered(def).size.y * 0.5 - 0.75, HouseModels.SLAB, 0.22)])
	if sim.comforts.oils.has(b.id):
		# a little lamp by the door, lit from dusk until everybody sleeps
		var minute := sim.calendar.minute_of_day(sim.tick)
		out.append([&"home_lamp_lit" if minute >= LAMP_FROM or minute < 6 * 60 else &"home_lamp", _against(def, 2, mark - step - 0.02, HouseModels.SLAB + 1.32, 0.1)])
	if sim.comforts.soaps.has(b.id) and wash_day(b.id, sim.calendar.day(sim.tick), season == 3):
		var side := _against(def, 0, BuildingModels.covered(def).size.y * 0.5 - 1.75, HouseModels.SLAB, 0.36)
		out.append([&"wash_tub", _against(def, 3, 0.4, HouseModels.SLAB, 0.36) if town else side])
	if sim.comforts.sachets.has(b.id):
		# on a nail beside the door, so that the moths can read the sign
		out.append([&"moth_bag", _against(def, 2, mark - step - 0.36, HouseModels.SLAB + 1.62, 0.07)])
	for i: int in ceili(sim.comforts.brought.get(b.id, 0) / 4.0):
		out.append([&"tiles", _against(def, 2, TownModels.TILES_U - i * 0.62, HouseModels.SLAB, 0.3) if town else _against(def, 1, BuildingModels.covered(def).size.y * 0.5 - 0.5 - i * 0.62, HouseModels.SLAB, 0.24)])
	if days >= HomeLife.BARREL:
		out.append([&"rain_barrel", _against(def, 3, -3.15, HouseModels.SLAB, 0.24) if town else _against(def, 0, -BuildingModels.covered(def).size.y * 0.5 + 0.3, HouseModels.SLAB, 0.23)])
	for id: int in h.children:
		if (sim.population.citizens[id] as Citizen).stage == Citizen.Stage.CHILD and season != 2:
			out.append([&"toy_horse", _against(def, 2, half - 0.12, HouseModels.SLAB, 0.24) * Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO)])
			break
	return out


## Free ground for a washing line beside or behind the house (null = none). taken: cells of other lines and before doors.
static func find_line(sim: Simulation, b: Building, def: BuildingDef, taken: Dictionary[int, bool]) -> Line:
	var frame := _frame(b)
	var origin: Vector2 = frame[0]
	var right: Vector2 = frame[1]
	var back: Vector2 = frame[2]
	var wide := roundi(b.size.x if b.rotation % 2 == 0 else b.size.y)
	var deep := roundi(b.size.y if b.rotation % 2 == 0 else b.size.x)
	var at := BuildingModels.place(b) * BuildingModels.at(b, door(def))
	var door_x := (Vector2(at.x, at.z) - origin).dot(right)
	var first := 1 if absi(hash(Vector2i(b.id, 14))) % 2 else -1
	# beside the house, near its front
	for side: int in [first, -first]:
		var near := wide + 0.5 if side > 0 else -0.5
		var stand := wide + STAND_OUT if side > 0 else -STAND_OUT
		var line := wide + LINE_OUT if side > 0 else -LINE_OUT
		if not _walkable(sim, b, origin, right, back, door_x, -0.5, near, -0.5):
			continue
		for y: int in maxi(deep - 2, 0):
			if not _walkable(sim, b, origin, right, back, near, -0.5, near, y + 2.5):
				break
			var l := _try(sim, b, origin, right, back, Vector2(near, y + 0.5), Vector2(0, 1), Vector2(side, 0), taken)
			if l:
				_strung(sim, l, [Vector2(door_x, -0.6), Vector2(stand, -0.6), Vector2(stand, y + 1.5)], Vector2(line, y + 1.5), Vector2(0, 1), origin, right, back)
				return l
	# behind it
	for side: int in [first, -first]:
		var near := wide + 0.5 if side > 0 else -0.5
		var stand := wide + STAND_OUT if side > 0 else -STAND_OUT
		if not _walkable(sim, b, origin, right, back, door_x, -0.5, near, -0.5) or not _walkable(sim, b, origin, right, back, near, -0.5, near, deep + 0.5):
			continue
		for i: int in maxi(wide - 2, 0):
			var x := wide - 3 - i if side > 0 else i
			if not _walkable(sim, b, origin, right, back, near, deep + 0.5, x + 0.5, deep + 0.5):
				break
			var l := _try(sim, b, origin, right, back, Vector2(x + 0.5, deep + 0.5), Vector2(1, 0), Vector2(0, 1), taken)
			if l:
				_strung(sim, l, [Vector2(door_x, -0.6), Vector2(stand, -0.6), Vector2(stand, deep + STAND_OUT), Vector2(x + 1.5, deep + STAND_OUT)],
					Vector2(x + 1.5, deep + LINE_OUT), Vector2(1, 0), origin, right, back)
				return l
	return null


## Whether nothing has come to stand where the line is.
static func still_free(sim: Simulation, b: Building, l: Line, taken: Dictionary[int, bool]) -> bool:
	for cell: int in l.cells:
		if taken.has(cell) or not _free(sim, b, cell):
			return false
	return true


## The corner of the footprint to the left of its front, and the directions to the right and to the back.
static func _frame(b: Building) -> Array[Vector2]:
	var front := Vector2(0, 1).rotated(-b.rotation * PI * 0.5).round()
	var right := Vector2(front.y, -front.x)
	var middle := Vector2(b.origin) + Vector2(b.size) * 0.5
	var half := Vector2(b.size) * 0.5
	return [middle + front * absf(front.dot(half)) - right * absf(right.dot(half)), right, -front]


static func _strung(sim: Simulation, l: Line, way: Array[Vector2], middle: Vector2, along: Vector2, origin: Vector2, right: Vector2, back: Vector2) -> void:
	for p: Vector2 in way:
		l.way.append(origin + right * p.x + back * p.y)
	for i: int in range(1, l.way.size()):
		l.length += l.way[i - 1].distance_to(l.way[i])
	var ends: Array[Vector3] = []
	var high := -1000.0
	for side: float in [-0.5, 0.5]:
		var p := middle + along * LINE * side
		var at := origin + right * p.x + back * p.y
		var y := sim.region.surface_m(floori(at.x), floori(at.y))
		ends.append(Vector3(at.x, y, at.y))
		high = maxf(high, y)
	for i: int in 2:
		ends[i].y = high + HIGH
	l.from = ends[0]
	l.to = ends[1]


## Three cells along the house and two away from it.
static func _try(sim: Simulation, b: Building, origin: Vector2, right: Vector2, back: Vector2, near: Vector2, along: Vector2, away: Vector2,
		taken: Dictionary[int, bool]) -> Line:
	var l := Line.new()
	for i: int in 3:
		for k: int in 2:
			var p := near + along * i + away * k
			var cell := _cell(sim, origin + right * p.x + back * p.y)
			if cell < 0 or taken.has(cell) or not _free(sim, b, cell):
				return null
			l.cells.append(cell)
	return l


static func _cell(sim: Simulation, at: Vector2) -> int:
	var x := floori(at.x)
	var z := floori(at.y)
	return sim.region.index(x, z) if sim.region.in_bounds(x, z) else -1


static func _walkable(sim: Simulation, b: Building, origin: Vector2, right: Vector2, back: Vector2, x0: float, y0: float, x1: float, y1: float) -> bool:
	var a := origin + right * x0 + back * y0
	var e := origin + right * x1 + back * y1
	var n := ceili(a.distance_to(e) * 2.0)
	for i: int in n + 1:
		var cell := _cell(sim, a.lerp(e, float(i) / maxi(n, 1)))
		if cell < 0 or sim.buildings.occupancy[cell] != 0 or sim.gardens.cells.has(cell) or sim.region.is_water(cell % sim.region.size, floori(float(cell) / sim.region.size)) \
				or absi(sim.region.heights[cell] - b.base_height) > LEVEL:
			return false
	return true


static func _free(sim: Simulation, b: Building, cell: int) -> bool:
	var size := sim.region.size
	var x := cell % size
	var z := floori(float(cell) / size)
	if sim.buildings.occupancy[cell] != 0 or sim.region.is_water(x, z) or sim.roads.has(cell) or sim.region.has_tree(cell) or sim.region.is_crag(cell):
		return false
	if sim.gardens.cells.has(cell):
		return false
	if absi(sim.region.heights[cell] - b.base_height) > LEVEL or sim.paths.levels.has(cell) or sim.forage.plants.has(cell):
		return false
	var fire := sim.routine.campfire
	if fire >= 0 and Vector2(x - fire % size, z - floori(float(fire) / size)).length() < 5.0:
		return false
	for tent: int in sim.routine.tents.values():
		if absi(tent % size - x) < 3 and absi(floori(float(tent) / size) - z) < 3:
			return false
	return true


# --- models -------------------------------------------------------------------------------------------------

static func put_bench(to: MeshBuilder, at: Transform3D) -> void:
	var m := MeshBuilder.new()
	for x: float in [-0.5, 0.42]:
		m.box(Vector3(x, 0, -0.15), Vector3(x + 0.08, SEAT - 0.05, 0.15), HouseModels.WOOD)
	for z: float in [-0.17, 0.01]:
		m.box(Vector3(-0.6, SEAT - 0.06, z), Vector3(0.6, SEAT, z + 0.16), HouseModels.WOOD_LIGHT, true)
	to.append(m, at)


static func model(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	match what:
		&"bench":
			put_bench(m, Transform3D.IDENTITY)
		&"dishes":
			m.box(Vector3(-0.42, 0.3, -0.14), Vector3(0.42, 0.35, 0.14), HouseModels.WOOD_LIGHT, true)
			for x: float in [-0.38, 0.32]:
				m.box(Vector3(x, 0, -0.1), Vector3(x + 0.06, 0.3, 0.1), HouseModels.WOOD)
			PotteryWork.jug(m, Vector3(-0.26, 0.35, 0), 0.75, PotteryModels.FIRED)
			PotteryWork.bowl(m, Vector3(0.04, 0.35, 0), 0.85, WorkshopModels._tint(PotteryModels.FIRED, 0.93))
			PotteryWork.jug(m, Vector3(0.29, 0.35, 0), 0.6, WorkshopModels._tint(PotteryModels.FIRED, 1.08))
		&"home_lamp", &"home_lamp_lit":
			m.box(Vector3(-0.14, -0.05, -0.1), Vector3(0.14, 0.0, 0.1), HouseModels.WOOD_LIGHT, true)
			m.beam(Vector3(0, -0.24, -0.09), Vector3(0, -0.05, 0.06), 0.04, HouseModels.WOOD)
			var one := MeshBuilder.new()
			OilWork.lamp(one, 1.25, what == &"home_lamp_lit")
			m.append(one, Transform3D(Basis(Vector3.UP, -PI * 0.3), Vector3(-0.02, 0, 0)))
		&"moth_bag":
			m.box(Vector3(-0.02, -0.02, -0.07), Vector3(0.02, 0.02, 0.05), HouseModels.IRON, true)
			for i: int in 2:
				SpiceWork.sachet(m, Vector3(-0.05 + 0.1 * i, -0.01 - 0.05 * i, 0.03), 1.05, i)
		&"wash_tub":
			# suds up to the brim, a bar of soap on the edge
			CowModels._staves(m, Vector3.ZERO, 0.24, 0.32)
			CoopWork._round(m, Vector3(0, 0.27, 0), 0.21, 0.05, Color("#eef6f4", 0.0))
			for i: int in 11:
				var a := i * 2.4
				var r := 0.04 + 0.014 * i
				CoopWork._round(m, Vector3(cos(a) * r, 0.3, sin(a) * r), 0.05 + 0.02 * (i % 3), 0.05 + 0.03 * (i % 2), Color("#f6fbfa", 0.0))
			OilWork.soap_bar(m, Vector3(0.0, 0.33, 0.23), 1.0, 0)
			var bubble := MeshBuilder.new()
			OilWork.thing(bubble, &"soap_bubble")
			for i: int in 4:
				m.append(bubble, Transform3D(Basis.from_scale(Vector3.ONE * (0.6 + 0.3 * (i % 3))), Vector3(-0.16 + 0.11 * i, 0.5 + 0.13 * ((i * 2) % 3), 0.1 - 0.07 * i)))
		&"tiles":
			PotteryWork._bricks(m, Vector3.ZERO, 1.0, 3)
			PotteryWork._tiles(m, Vector3(0, 0.235, 0), 1.1, 5)
		&"rain_barrel":
			WorkshopModels._barrel(m, Vector3.ZERO, 0.2, 0.66)
		&"pumpkin":
			GardenModels.pumpkin(m, Vector3.ZERO, 0.62)
		&"toy_horse":
			for x: float in [-0.13, 0.09]:
				for z: float in [-0.08, 0.05]:
					m.box(Vector3(x, 0, z), Vector3(x + 0.05, 0.05, z + 0.03), HouseModels.TIMBER)
					m.box(Vector3(x + 0.005, 0.04, z), Vector3(x + 0.045, 0.16, z + 0.03), HouseModels.PALE)
			m.box(Vector3(-0.15, 0.15, -0.06), Vector3(0.15, 0.25, 0.06), HouseModels.PALE, true)
			m.box(Vector3(0.09, 0.22, -0.035), Vector3(0.17, 0.38, 0.035), HouseModels.PALE)
			m.box(Vector3(0.11, 0.31, -0.035), Vector3(0.25, 0.39, 0.035), HouseModels.PALE, true)
			m.box(Vector3(0.05, 0.25, -0.02), Vector3(0.1, 0.4, 0.02), HouseModels.TIMBER)
			m.box(Vector3(-0.06, 0.25, -0.065), Vector3(0.05, 0.27, 0.065), HouseModels.PETALS[1])
		&"pole":
			m.box(Vector3(-0.05, -HIGH - 1.0, -0.05), Vector3(0.05, 0.08, 0.05), HouseModels.WOOD)
			m.box(Vector3(-0.07, -0.05, -0.07), Vector3(0.07, -0.01, 0.07), HouseModels.ROPE, true)
		&"rope":
			# one metre along +x
			m.box(Vector3(0, -0.012, -0.012), Vector3(1, 0.012, 0.012), HouseModels.ROPE, true)
		_:
			_pot(m, what)
	return m.build()


static func _pot(m: MeshBuilder, what: StringName) -> void:
	m.box(Vector3(-0.1, 0, -0.1), Vector3(0.1, 0.2, 0.1), CLAY)
	m.box(Vector3(-0.13, 0.17, -0.13), Vector3(0.13, 0.24, 0.13), HouseModels._shade(CLAY, 1.08), true)
	if what == &"pot_winter":
		for i: int in 3:
			var r := 0.14 - i * 0.045
			m.box(Vector3(-r, 0.24 + i * 0.13, -r), Vector3(r, 0.38 + i * 0.13, r), HouseModels._shade(SPRUCE, 1.0 + 0.08 * i), true)
		return
	m.box(Vector3(-0.11, 0.24, -0.11), Vector3(0.11, 0.32, 0.11), HouseModels.GREEN)
	var colours: Array[Color] = [HouseModels.PETALS[0], HouseModels.PETALS[2], HouseModels.PETALS[4]]
	if what == &"pot_summer":
		colours = [HouseModels.PETALS[1], HouseModels.PETALS[3], HouseModels.PETALS[2]]
	elif what == &"pot_autumn":
		colours = [Color("#8a4f8f", 0.0), Color("#c56a2c", 0.0), Color("#a06aa8", 0.0)]
	for i: int in 6:
		var a := i * TAU / 5.0
		var out := 0.0 if i == 5 else 0.1
		var p := Vector3(cos(a) * out, 0.34 + 0.05 * (i % 3), sin(a) * out)
		m.box(p - Vector3(0.012, 0.08, 0.012), p + Vector3(0.012, 0, 0.012), HouseModels.GREEN_DARK)
		m.box(p - Vector3(0.045, 0, 0.045), p + Vector3(0.045, 0.07, 0.045), colours[i % 3], true)


## A piece of washing: hangs down from the line (y = 0), as wide as x says; in rows, so that it can billow (laundry.gdshader).
static func garment(what: StringName) -> ArrayMesh:
	var m := MeshBuilder.new()
	var white := Color.WHITE
	var dark := Color(0.86, 0.86, 0.86)
	match what:
		&"shirt":
			_cloth(m, -0.17, 0.17, 0.0, 0.56, 7, white)
			for side: float in [-1.0, 1.0]:
				_cloth(m, minf(side * 0.17, side * 0.29), maxf(side * 0.17, side * 0.29), 0.02, 0.34, 4, dark)
		&"trousers":
			_cloth(m, -0.16, 0.16, 0.0, 0.2, 3, white)
			_cloth(m, -0.16, -0.02, 0.2, 0.74, 6, white)
			_cloth(m, 0.02, 0.16, 0.2, 0.74, 6, dark)
		&"dress":
			_cloth(m, -0.13, 0.13, 0.0, 0.3, 4, white)
			_cloth(m, -0.19, 0.19, 0.3, 0.58, 3, white)
			_cloth(m, -0.25, 0.25, 0.58, 0.86, 3, dark)
		&"sheet":
			_cloth(m, -0.4, 0.4, 0.0, 0.98, 10, white)
			_cloth(m, -0.4, 0.4, 0.98, 1.05, 1, Color(0.62, 0.74, 0.9))
		&"sock":
			_cloth(m, -0.045, 0.045, 0.0, 0.24, 3, white)
			_cloth(m, -0.045, 0.12, 0.24, 0.33, 1, dark)
	# pegs
	var x := 0.12 if what != &"sheet" else 0.36
	for side: float in ([-x, x] if what != &"sock" else [0.0]) as Array[float]:
		m.box(Vector3(side - 0.015, -0.05, -0.028), Vector3(side + 0.015, 0.05, 0.028), Color(0.78, 0.6, 0.4, 0.0), true)
	return m.build()


static func _cloth(m: MeshBuilder, x0: float, x1: float, y0: float, y1: float, rows: int, c: Color) -> void:
	for i: int in rows:
		m.box(Vector3(x0, -lerpf(y0, y1, (i + 1.0) / rows), -0.016), Vector3(x1, -lerpf(y0, y1, float(i) / rows), 0.016), c, true, 0.96)
