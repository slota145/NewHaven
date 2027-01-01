class_name FleetSystem
extends RefCounted
## Shipyards and the settlement's own ships. The player orders a ship and names it; the shipwrights build it in stages
## (ProductionSystem), and once it is ready it is launched in daylight, with some people looking on. Then it sails to a
## free place at a pier or a quay, or drops its anchor not far away.

const NAMES: Array[String] = ["Foka", "Morświn", "Srebrny Śledź", "Bryza", "Iskierka", "Stara Zośka", "Kormoran", "Wydra",
	"Bursztyn", "Pędziwiatr", "Rybitwa", "Złota Łuska", "Mewa", "Ciotka Hela", "Bałwanek", "Szczęściara"]
## Launches happen between these minutes of the day.
const LAUNCH_FROM := 9 * 60
const LAUNCH_TO := 17 * 60
## People gather so long before a launch and stay so long after it; never more than CROWD of them, whatever the town.
const GATHER := 140
const LINGER := 45
const CROWD := 15
## From coming to rest to sailing away (ticks).
const REST_TICKS := 25
## Metres per tick, and per tick² down the slipway.
const SPEED := 1.0
const SLIDE := 0.055
## Half of a cutter's width with the fenders (m).
const HALF_WIDTH := 2.1
## Straight wall on both sides of the middle of a mooring (cells), and how far from the yard anchors are dropped.
const WALL := 3
## Metres of a longer way a place at a crane is worth to a merchant.
const CRANE_WORTH := 40.0
const BIG_WALL := 6
const ANCHOR_FROM := 12
const ANCHOR_TO := 60

var boats: Dictionary[int, Boat] = {}
## Water kept free: in front of the slipways and where ships lie.
var occupied: Dictionary[int, bool] = {}

## Trips of the sea fishers.
var fishing: SeaFishing
## Voyages of the merchant ships.
var trade: SeaTrade
## The mail ships, and the way to the Old Continent for both.
var mail: SeaMail
var voyage: SeaVoyage
## Merchants from far away.
var guests: SeaGuests
## Ships between our own settlements.
var ferries: Ferries

var _sim: Simulation
var _next_id := 1
var _plain_cutter: ShipDef
## Charts for small and for big ships, and for which state of the harbour they are.
var _charts: Array[SeaChart] = [null, null]
var _chart_taken: Dictionary[int, bool] = {}
var _chart_of := -1
## Where people stand at a launch, by yard.
var _stands: Dictionary[int, PackedInt32Array] = {}


func _init(sim: Simulation) -> void:
	_sim = sim
	fishing = SeaFishing.new(sim, self)
	voyage = SeaVoyage.new(sim, self)
	trade = SeaTrade.new(sim, self)
	mail = SeaMail.new(sim, self)
	guests = SeaGuests.new(sim, self)
	ferries = Ferries.new(sim, self)


## What such a ship is like; a cutter, when nobody has said.
func def_of(kind: StringName) -> ShipDef:
	var def: ShipDef = _sim.ship_defs.get(kind)
	if def == null:
		if _plain_cutter == null:
			_plain_cutter = ShipDef.new()
			_plain_cutter.id = &"cutter"
			_plain_cutter.fishes = true
			_plain_cutter.half_width = HALF_WIDTH
		def = _plain_cutter
	return def


func half_width(boat: Boat) -> float:
	return def_of(boat.kind).half_width


## Its sailors live on board; the others are sailed by fishers of a net house.
func has_sailors(boat: Boat) -> bool:
	return not def_of(boat.kind).fishes


## Where those who come to the ship set out from: its net house, or for one with its own sailors the nearest store (-1 = nobody comes).
func base_of(boat: Boat) -> int:
	var home: Building = _sim.buildings.buildings.get(boat.home)
	if home:
		return _sim.routine.door_cell(home)
	if not has_sailors(boat):
		return -1
	var at := boat.pose(_sim.tick)
	var size := _sim.region.size
	return _sim.logistics.store_near(_sim.region.index(clampi(floori(at.x), 0, size - 1), clampi(floori(at.y), 0, size - 1)))


# --- orders -------------------------------------------------------------------------------------------------

## The player orders a ship; an empty name is chosen for them.
func order(building_id: int, name: String, kind: StringName = &"cutter") -> bool:
	var b: Building = _sim.buildings.buildings.get(building_id)
	if b == null or not b.done or not _def(b).slip:
		_sim.events.command_failed.emit("Statek można zamówić tylko w gotowej stoczni")
		return false
	if b.order:
		_sim.events.command_failed.emit("Na pochylni stoi już statek „%s”" % b.order.name)
		return false
	var def := def_of(kind)
	if not ShoreFace.builds(_def(b), def):
		_sim.events.command_failed.emit("Taki statek powstaje w dużej stoczni" if def.big else "Mniejsze statki powstają w małej stoczni")
		return false
	if def.prize:
		_sim.events.command_failed.emit("Takiego okrętu nie da się zamówić. Da się go wygrać")
		return false
	if not may_order(def.id):
		_sim.events.command_failed.emit("Najpierw przywilej „%s” z Księgi Przywilejów" % _sim.privileges.def(def.privilege).title)
		return false
	if ShoreFace.float_place(_sim, b.rect(), b.rotation, def.half_long) == 0:
		_sim.events.command_failed.emit("Przed tą stocznią jest za mało miejsca na głębokiej wodzie na tak długi statek")
		return false
	b.order = ShipOrder.new()
	b.order.kind = def.id
	b.order.cost = def.stage_cost.duplicate()
	b.order.last_cost = def.last_cost.duplicate()
	b.order.name = name.strip_edges().left(ShipOrder.LONGEST_NAME)
	if b.order.name == "":
		b.order.name = free_name(def.id)
	b.cycle_active = false
	b.work = 0
	_sim.chronicle.add(&"ship_ordered", [b.order.name])
	_wake(b)
	refresh()
	return true


## The king has given the plans, or none are needed.
func may_order(kind: StringName) -> bool:
	var privilege := def_of(kind).privilege
	return privilege == &"" or privilege in _sim.privileges.granted or _sim.privileges.def(privilege) == null


## The ship is taken apart: half of what went into it comes back.
func cancel(building_id: int) -> void:
	var b: Building = _sim.buildings.buildings.get(building_id)
	if b == null or b.order == null:
		return
	if b.order.refits():
		_sim.gunnery.call_off(b)
		_wake(b)
		refresh()
		return
	_give_back(b)
	b.order = null
	b.cycle_active = false
	b.work = 0
	_wake(b)
	refresh()


func _give_back(b: Building) -> void:
	var stages := b.order.stage + (1 if b.cycle_active else 0)
	# no gun is lost
	for good: StringName in b.order.last_cost:
		_sim.stockpile.add(good, (b.order.last_cost[good] if stages >= ShipOrder.STAGES else 0) + b.input.get(good, 0))
		b.input.erase(good)
	if _sim.setup.free_building:
		return
	var cost := _def(b).recipe_inputs if b.order.cost.is_empty() else b.order.cost
	for good: StringName in cost:
		@warning_ignore("integer_division")
		_sim.stockpile.add(good, cost[good] * stages / 2)


## A name no ship of the settlement has, another one every day.
func free_name(kind: StringName = &"cutter") -> String:
	var list := NAMES if def_of(kind).names.is_empty() else def_of(kind).names
	var used: Dictionary[String, bool] = {}
	for boat: Boat in boats.values():
		used[boat.name] = true
	for b: Building in yards():
		if b.order:
			used[b.order.name] = true
	@warning_ignore("integer_division")
	var from := absi(hash(_sim.world_seed)) + _sim.tick / GameCalendar.MINUTES_PER_DAY + used.size()
	for i: int in list.size():
		var name := list[(from + i) % list.size()]
		if not used.has(name):
			return name
	return "%s %d" % [list[from % list.size()], used.size() + 1]


func yards() -> Array[Building]:
	var out: Array[Building] = []
	for b: Building in _sim.buildings.buildings.values():
		if _def(b).slip:
			out.append(b)
	return out


func _def(b: Building) -> BuildingDef:
	return _sim.building_defs[b.def_id]


## Its people look at once what there is to do now.
func _wake(b: Building) -> void:
	for c: Citizen in _sim.workforce.workers_of(b.id):
		if c.act == Citizen.Act.WORK:
			_sim.routine.replan(c)


# --- water --------------------------------------------------------------------------------------------------

func chart(big := false) -> SeaChart:
	var version := _sim.buildings.version * 100003 + _sim.roads.version
	if _chart_of != version:
		_chart_of = version
		var taken := SeaChart.taken_water(_sim)
		if taken != _chart_taken:  # most of what is built stands on land
			_charts = [null, null]
			_chart_taken = taken
	if _charts[int(big)] == null:
		_charts[int(big)] = SeaChart.new(_sim, big)
	return _charts[int(big)]


## Another region: nothing of the old sea counts.
func forget_charts() -> void:
	_charts = [null, null]
	_chart_of = -1


func chart_for(boat: Boat) -> SeaChart:
	return chart(def_of(boat.kind).big)


## Something was built or a ship found its place: works out again which water is taken.
func refresh() -> void:
	_stands.clear()
	var before := occupied
	_note_occupied()
	if occupied != before:
		_sim.harbour.on_fleet_changed()
		_sim.routine.on_fleet_changed()
	_sim.events.fleet_changed.emit()


func on_roads_changed() -> void:
	_stands.clear()


func _note_occupied() -> void:
	occupied = {}
	for b: Building in yards():
		for cell: int in ShoreFace.lane(b, afloat(b), _sim.region, _long(b)):
			occupied[cell] = true
	for boat: Boat in boats.values():
		if boat.has_place:
			for cell: int in _cells_at(boat, Vector2(boat.place.x, boat.place.y) / 100.0, boat.place.z):
				occupied[cell] = true


## Where the ship on the stocks (or any other of the yard) comes to rest (z).
func afloat(b: Building) -> int:
	return maxi(ShoreFace.float_place(_sim, b.rect(), b.rotation, _long(b)), ShoreFace.yard(b).float_from + maxi(_long(b) - ShoreFace.yard(b).half_long, 0))


## Half the length of the ship on the stocks (0 = none).
func _long(b: Building) -> int:
	return def_of(b.order.kind).half_long if b.order else 0


func _cells_at(boat: Boat, at: Vector2, degrees: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var def := def_of(boat.kind)
	var wide := roundi(def.half_width)
	var ahead := Berth.direction(degrees)
	var side := Vector2(ahead.y, -ahead.x)
	for k: int in range(-def.half_long - 1, def.half_long + 2):
		for j: int in range(-wide, wide + 1):
			var p := Vector2i((at + ahead * k + side * j).floor())
			if _sim.region.in_bounds(p.x, p.y):
				var cell := _sim.region.index(p.x, p.y)
				if cell not in out:
					out.append(cell)
	return out


## Nothing lies before the slipway and no ship is coming that way.
func _lane_clear(b: Building) -> bool:
	var rest := ShoreFace.at(b, 0.0, afloat(b))
	for boat: Boat in boats.values():
		var at := boat.pose(_sim.tick)
		if Vector2(at.x, at.y).distance_to(rest) < ((21.0 if ShoreFace.yard(b).big else 16.0) + maxi(_long(b), ShoreFace.yard(b).half_long)):
			return false
	if not _sim.harbour.reserved.is_empty():
		for cell: int in ShoreFace.lane(b, afloat(b), _sim.region, _long(b)):
			if _sim.harbour.reserved.has(cell):
				return false
	return true


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	var tick := _sim.tick
	if tick % 10 == 0:
		for b: Building in yards():
			if b.order and b.order.ready() and b.order.launch_tick < 0:
				_plan_launch(b)
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.order and b.order.launch_tick >= 0 and tick >= b.order.launch_tick:
			if _lane_clear(b):
				_launch(b)
			else:
				b.order.launch_tick = tick + 30
	for boat: Boat in boats.values():
		match boat.phase:
			Boat.Phase.SLIDE:
				if tick >= boat.end_tick():
					boat.phase = Boat.Phase.REST
			Boat.Phase.REST:
				if tick >= boat.end_tick() + REST_TICKS and tick % 5 == 0:
					sail_to_place(boat)
			Boat.Phase.SAIL:
				if tick >= boat.end_tick():
					boat.phase = Boat.Phase.MOORED
					fishing.go_ashore(boat)
					_sim.events.fleet_changed.emit()
			Boat.Phase.MOORED:
				if boat.crew.is_empty() and tick % 60 == boat.id % 60 and _in_the_way(boat):
					sail_to_place(boat)
	_sim.governor.helm.step()
	fishing.step()
	trade.step()
	mail.step()
	guests.step()
	ferries.step()


## People want to see it, so not at night and not without a word.
func _plan_launch(b: Building) -> void:
	var at := _sim.tick + GATHER
	var minute := _sim.calendar.minute_of_day(at)
	if minute < LAUNCH_FROM:
		at += LAUNCH_FROM - minute
	elif minute > LAUNCH_TO:
		at += GameCalendar.MINUTES_PER_DAY - minute + LAUNCH_FROM
	b.order.launch_tick = at
	if not b.order.called_off:
		_sim.chronicle.add(&"ship_ready", [b.order.name])
	_wake(b)
	_sim.events.fleet_changed.emit()


func _launch(b: Building) -> void:
	var again := b.order.refits()
	var boat := _sim.gunnery.released(b.order) if again else Boat.new()
	if not again:
		boat.id = _next_id
		_next_id += 1
		boat.name = b.order.name
		boat.kind = b.order.kind
		boat.guns = 1 if def_of(boat.kind).bow_gun else 0
	boat.phase = Boat.Phase.SLIDE
	boat.yard = b.id
	# faster and faster down the slipway, then the water stops it. The stern goes first.
	var angle := b.rotation * 90.0 + 180.0
	var end := float(afloat(b))
	var z := ShoreFace.stocks(b, def_of(boat.kind))
	b.order = null
	var speed := 0.0
	var time := float(_sim.tick)
	boat.add_key(time, ShoreFace.at(b, 0.0, z), angle)
	while end - z > 0.05:
		time += 1.0
		speed = minf(speed + SLIDE, maxf((end - z) * 0.16, 0.05))
		z = minf(z + speed, end)
		boat.add_key(time, ShoreFace.at(b, 0.0, z), angle)
	boats[boat.id] = boat
	if not again:
		_sim.chronicle.add(&"ship_launched", [boat.name])
	_wake(b)
	_sim.events.fleet_changed.emit()


# --- people looking on ---------------------------------------------------------------------------------------

## The yard with a launch to look at now (null = none).
func festive() -> Building:
	for id: int in _sim.buildings.buildings:
		var b: Building = _sim.buildings.buildings[id]
		if b.order and b.order.launch_tick >= 0 and _sim.tick >= b.order.launch_tick - GATHER:
			return b
	for boat: Boat in boats.values():
		if boat.phase <= Boat.Phase.REST and _sim.tick < boat.track[0] / 100.0 + LINGER:
			return _sim.buildings.buildings.get(boat.yard)
	return null


## A free place to look at the launch from (-1 = none, or enough people are there already).
func stand_for(c: Citizen, b: Building) -> int:
	if not _stands.has(b.id):
		_stands[b.id] = _find_stands(b)
	var taken: Dictionary[int, bool] = {}
	for other: Citizen in _sim.population.citizens.values():
		if other != c and other.act == Citizen.Act.WATCH and other.building_id == b.id:
			taken[other.walk.cells[-1] if other.walk else other.cell] = true
	if taken.size() >= CROWD:
		return -1
	if c.act == Citizen.Act.WATCH and c.building_id == b.id and c.cell in _stands[b.id] and not taken.has(c.cell):
		return c.cell
	for cell: int in _stands[b.id]:
		if not taken.has(cell):
			return cell
	return -1


## Dry places beside the yard, those with the best view first.
func _find_stands(b: Building) -> PackedInt32Array:
	var map := _sim.region
	var found: Array[Array] = []
	var around := b.rect().grow(7)
	var view := ShoreFace.at(b, 0.0, 4.0)
	for z: int in range(around.position.y, around.end.y):
		for x: int in range(around.position.x, around.end.x):
			if b.rect().grow(1).has_point(Vector2i(x, z)) or not _sim.paths.can_stand(x, z) and not (map.in_bounds(x, z) and _sim.roads.has_deck(map.index(x, z))):
				continue
			var cell := map.index(x, z)
			if map.has_tree(cell) or _sim.paths.is_blocked(cell):
				continue
			# not in rows like soldiers
			found.append([Vector2(x + 0.5, z + 0.5).distance_to(view) + (absi(hash(cell)) % 100) * 0.03, cell])
	found.sort()
	var out := PackedInt32Array()
	for f: Array in found:
		out.append(f[1])
		if out.size() >= CROWD * 2:
			break
	return out


# --- places to lie ------------------------------------------------------------------------------------------

func _in_the_way(boat: Boat) -> bool:
	var keep := _sim.harbour.lane()
	if keep.is_empty():
		return false
	for cell: int in _cells_at(boat, Vector2(boat.place.x, boat.place.y) / 100.0, boat.place.z):
		if keep.has(cell):
			return true
	return false


## Plans the way to a free place. When there is none now it stays and looks again later.
func sail_to_place(boat: Boat) -> void:
	var visitor := _sim.harbour.ship
	if visitor and visitor.phase != Ship.Phase.MOORED:
		return
	var here := boat.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	var at_sea := boat.phase == Boat.Phase.OUT
	var far := boat.phase == Boat.Phase.AWAY
	var start := Vector2(from.x, _sim.region.size + SeaVoyage.OFFING) if far else from if at_sea else clear_of(boat, from, boat.out)
	boat.has_place = false
	_note_occupied()
	var avoid := others(boat)
	for spot: Array in _places(start, avoid, boat):
		var at: Vector2 = spot[1]
		var out: Vector2i = spot[2]
		if at_sea:
			# turns towards home in a bow over the water where its net was
			var bow := _bow_home(boat, from, clear_of(boat, at, out), avoid)
			if bow.size() >= 2:
				_plan(boat, from, bow, at, out, true)
				break
		var way := chart_for(boat).way(start, clear_of(boat, at, out), avoid)
		if way.size() < 2:
			continue
		if far:
			# from the horizon, its bow towards us
			way.insert(0, from)
			boat.track[-1] = 18000
			_plan(boat, from, SeaChart.rounded(way), at, out, true)
		else:
			_plan(boat, from, way, at, out)
		break
	refresh()


## The place off a wall where a ship turns before it is hauled in and after it is hauled out. A big one needs water for its whole
## length there, or its bow would go through the quay; in a narrow basin it has to do with less.
func clear_of(boat: Boat, at: Vector2, out: Vector2i) -> Vector2:
	var def := def_of(boat.kind)
	var far := at + Vector2(out) * maxf(def.half_long + 1.5 - def.half_width, 4.0)
	if not def.big or out == Vector2i.ZERO:
		return at + Vector2(out) * 4.0
	for other: Vector2 in others(boat):
		if other.distance_to(far) < def.half_long + 4.0:
			return at + Vector2(out) * 4.0
	return far if chart_for(boat).point_near(far, 1).x >= 0 else at + Vector2(out) * 4.0


## Where the others are and where they will lie.
func others(boat: Boat) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for other: Boat in boats.values():
		if other != boat:
			var at := other.pose(_sim.tick)
			out.append(Vector2(at.x, at.y))
			if def_of(other.kind).big:
				for along: float in [5.0 - def_of(other.kind).half_long, def_of(other.kind).half_long - 5.0]:
					out.append(Vector2(at.x, at.y) + Vector2(sin(at.z), cos(at.z)) * along)
			if other.has_place:
				out.append(Vector2(other.place.x, other.place.y) / 100.0)
			if other.phase == Boat.Phase.OUT:
				out.append(Vector2(other.track[-3], other.track[-2]) / 100.0)
	var visitor := _sim.harbour.ship
	if visitor and visitor.phase == Ship.Phase.MOORED:
		var at := visitor.pose(_sim.tick)
		for along: float in [-7.0, 0.0, 7.0]:
			out.append(Vector2(at.x, at.y) + Vector2(sin(at.z), cos(at.z)) * along)
	return out


## There is a free place at a deck its crew can walk to.
func has_pier(boat: Boat) -> bool:
	return not _piers(Vector2.ZERO, boat).is_empty()


## How many ships such as this one still find a place beside each other at decks people can walk to, counted up to `most`.
func free_piers(boat: Boat, most: int) -> int:
	_note_occupied()
	var n := 0
	while n < most:
		var places := _piers(Vector2.ZERO, boat)
		if places.is_empty():
			break
		n += 1
		var out: Vector2i = places[0][2]
		for cell: int in _cells_at(boat, places[0][1], 90.0 if out.y else 0.0):
			occupied[cell] = true
	_note_occupied()
	return n


## A ship from far away appears on the horizon, straight out from the place where it could lie (null = there is none, or
## it would take the last one from ours).
func appear(kind: StringName, name: String) -> Boat:
	var boat := Boat.new()
	boat.id = _next_id
	boat.kind = kind
	boat.name = name
	boat.phase = Boat.Phase.AWAY
	var size := _sim.region.size
	boat.add_key(_sim.tick, Vector2(size * 0.5, size - 1), 180.0)
	if not _spares_a_pier(boat):
		return null
	var x := clampf((_piers(Vector2.ZERO, boat)[0][1] as Vector2).x, 30.0, size - 30.0)
	boat.track.clear()
	boat.add_key(_sim.tick, Vector2(x, size + SeaVoyage.HORIZON), 180.0)
	boats[boat.id] = boat
	sail_to_place(boat)
	if boat.phase == Boat.Phase.AWAY or boat.out == Vector2i.ZERO:
		boats.erase(boat.id)  # no way in
		refresh()
		return null
	_next_id += 1
	return boat


## There is a pier for such a ship from elsewhere, besides those our own ships will want.
func has_room_for(kind: StringName) -> bool:
	var boat := Boat.new()
	boat.kind = kind
	boat.add_key(_sim.tick, Vector2(_sim.region.size * 0.5, _sim.region.size - 1), 180.0)
	return _spares_a_pier(boat)


func _spares_a_pier(boat: Boat) -> bool:
	var ours := 0
	for other: Boat in boats.values():
		ours += 1 if other.out == Vector2i.ZERO or not other.has_place or other.phase in [Boat.Phase.AWAY, Boat.Phase.VOYAGE, Boat.Phase.OUT] else 0
	return free_piers(boat, ours + 1) > ours


## It has sailed away for good.
func forget(boat: Boat) -> void:
	boats.erase(boat.id)
	refresh()


## The way home from the open sea: round the circle until the bow points there, then straight on.
func _bow_home(boat: Boat, from: Vector2, to: Vector2, avoid: Array[Vector2]) -> PackedVector2Array:
	var degrees := boat.track[-1] / 100.0
	var heading := Berth.direction(degrees)
	var path := PackedVector2Array([from])
	for k: int in 32:
		var a := TAU * k / 32.0
		var p := SeaFishing.ring_point(from, heading, boat.side, a)
		if k:
			path.append(p)
		var way := chart_for(boat).way(p, to, avoid) if k % 2 == 0 else PackedVector2Array()
		if way.size() < 2:
			continue
		var ahead := way[1] - way[0]
		if absf(wrapf(rad_to_deg(atan2(ahead.x, ahead.y)) - degrees - rad_to_deg(a) * boat.side, -180.0, 180.0)) < 14.0:
			var rest := SeaChart.rounded(way)
			path.append_array(rest.slice(1))
			return path
	return PackedVector2Array()


## [how good (less is better), middle, direction to the water]: decks first, then anchorages.
func _places(from: Vector2, avoid: Array[Vector2], boat: Boat) -> Array[Array]:
	var out := _piers(from, boat)
	var keep := _sim.harbour.lane()
	var def := def_of(boat.kind)
	var anchor: Array[Array] = []
	for z: int in range(-ANCHOR_TO, ANCHOR_TO + 1, 4):
		for x: int in range(-ANCHOR_TO, ANCHOR_TO + 1, 4):
			var far := Vector2(x, z).length()
			var at := from + Vector2(x, z)
			if far < ANCHOR_FROM or far > ANCHOR_TO or at.y > _sim.region.size - 4 or not chart_for(boat).is_free(Vector2i((at / SeaChart.STEP).round())):
				continue
			var good := true
			for angle: int in 8:
				var p := Vector2i((at + Berth.direction(angle * 45.0) * (def.half_long + 1.0)).floor())
				good = good and SeaChart.free_water(_sim, p, def.depth)
				if good and _sim.region.in_bounds(p.x, p.y):
					good = not occupied.has(_sim.region.index(p.x, p.y)) and not keep.has(_sim.region.index(p.x, p.y))
			for other: Vector2 in avoid:
				good = good and other.distance_to(at) > def.half_long + 9.0
			if good:
				anchor.append([far, at, Vector2i.ZERO])
	anchor.sort()
	if anchor.size() > 4:
		anchor.resize(4)
	out.append_array(anchor)
	return out


## The same for decks alone: for a boat with a crew, those near its net house (or a store) that can be reached on foot.
func _piers(from: Vector2, boat: Boat) -> Array[Array]:
	var out: Array[Array] = []
	var keep := _sim.harbour.lane()
	var def := def_of(boat.kind)
	var home: Building = _sim.buildings.buildings.get(boat.home)
	var base := base_of(boat)
	var near := ProductionSystem.centre(home) if home else Walk.centre(base, _sim.region.size) if base >= 0 else from
	for cell: int in _sim.roads.decks:
		var kind: int = _sim.roads.kinds[cell]
		if not RoadSystem.is_harbour(kind) or _sim.roads.decks[cell] != _sim.roads.level_of(kind) or def.big and RoadSystem.is_low(kind):
			continue
		var at := Vector2i(cell % _sim.region.size, floori(cell / float(_sim.region.size)))
		for d: Vector2i in PathGrid.NEIGHBOURS:
			if _alongside(def, at, d, kind, keep):
				var middle := Vector2(at) + Vector2(0.5, 0.5) + Vector2(d) * (0.5 + half_width(boat))
				out.append([middle.distance_to(near) + (0.0 if RoadSystem.is_low(kind) else 40.0) - 1000.0 \
					- (CRANE_WORTH if (def.trades or def.foreign) and _sim.cranes.is_near(middle, Vector2(d.y, d.x).abs(), def.half_long) else 0.0) + (Battery.IN_THE_WAY if _sim.battery.before(middle) else 0.0), middle, d])
	out.sort()
	if base >= 0:
		# only those its crew can walk to, unless there are none
		var good: Array[Array] = []
		for i: int in range(0, mini(out.size(), 160), 4):
			if good.size() < 8 and not fishing.beside(out[i][1], out[i][2], base, half_width(boat), home == null, maxi(def.half_long - 4, 3)).is_empty():
				good.append(out[i])
		return good
	if out.size() > 8:
		out.resize(8)  # the others are much like these
	return out


## A straight wall with free deep water, long enough for the ship.
func _alongside(def: ShipDef, at: Vector2i, out: Vector2i, kind: int, keep: Dictionary[int, bool]) -> bool:
	if not SeaChart.free_water(_sim, at + out, def.depth):
		return false
	var map := _sim.region
	var along := Vector2i(absi(out.y), absi(out.x))
	for k: int in range(-BIG_WALL, BIG_WALL + 1) if def.big else range(-WALL, WALL + 1):
		var p := at + along * k
		if not map.in_bounds(p.x, p.y) or not _sim.roads.has_deck(map.index(p.x, p.y)) or _sim.roads.decks[map.index(p.x, p.y)] != _sim.roads.level_of(kind):
			return false
	for k: int in range(-def.half_long - 1, def.half_long + 2):
		for far: int in range(1, ceili(def.half_width * 2.0) + 2):
			var p := at + along * k + out * far
			if not SeaChart.free_water(_sim, p, def.depth):
				return false
			if map.in_bounds(p.x, p.y) and (occupied.has(map.index(p.x, p.y)) or keep.has(map.index(p.x, p.y))):
				return false
	return true


func _plan(boat: Boat, from: Vector2, way: PackedVector2Array, place: Vector2, out: Vector2i, under_way := false) -> void:
	var time := float(_sim.tick)
	var path := way
	if under_way:
		var angle := boat.track[-1] / 100.0
		boat.track.clear()
		boat.add_key(time, from, angle)
		boat.set_tick = roundi(time) - 4
	else:
		path = SeaChart.rounded(way)
		time = leave(boat, from, path)
	time = follow(boat, time, path)
	boat.phase = Boat.Phase.SAIL
	var angle := boat.track[-1] / 100.0
	boat.furl_tick = maxi(roundi(time) - 26, boat.set_tick + 12)
	if out != Vector2i.ZERO:
		# lies along the wall, whichever way round is nearer
		var along := 90.0 if out.y else 0.0
		if absf(wrapf(along - angle, -180.0, 180.0)) > 90.0:
			along += 180.0
		time = _turn(boat, time, path[path.size() - 1], angle, along)
		angle = boat.track[-1] / 100.0
		_pull(boat, time, path[path.size() - 1], place, angle)
	boat.place = Vector3i(roundi(place.x * 100.0), roundi(place.y * 100.0), roundi(fposmod(angle, 360.0)))
	boat.out = out
	boat.has_place = true


## A new track: away from where it lies, and the bow turned along the path. Returns the time when it is done.
func leave(boat: Boat, from: Vector2, path: PackedVector2Array) -> float:
	var angle := boat.track[-1] / 100.0
	boat.track.clear()
	var time := float(_sim.tick)
	boat.add_key(time, from, angle)
	if from.distance_to(path[0]) > 0.5:
		time = _pull(boat, time, from, path[0], angle)
	var first := path[1] - path[0]
	time = _turn(boat, time, path[0], angle, rad_to_deg(atan2(first.x, first.y)))
	boat.set_tick = roundi(time) - 6
	return time


## Sails along the path, slowly at both ends. Returns the time when it is at its end.
func follow(boat: Boat, time: float, path: PackedVector2Array) -> float:
	var angle := boat.track[-1] / 100.0
	var all := 0.0
	for i: int in path.size() - 1:
		all += path[i].distance_to(path[i + 1])
	var gone := 0.0
	var fast := SPEED * _sim.tarring.speed_of(boat)
	for i: int in path.size() - 1:
		var length := path[i].distance_to(path[i + 1])
		var parts := ceili(length / 2.0)
		var way_angle := rad_to_deg(atan2(path[i + 1].x - path[i].x, path[i + 1].y - path[i].y))
		for k: int in range(1, parts + 1):
			gone += length / parts
			time += length / parts / clampf(0.3 + minf(gone, all - gone) * 0.05, 0.3, fast)
			angle += clampf(wrapf(way_angle - angle, -180.0, 180.0), -14.0, 14.0)
			boat.add_key(time, path[i].lerp(path[i + 1], k / float(parts)), angle)
	return time


static func _turn(boat: Boat, time: float, at: Vector2, from: float, to: float) -> float:
	var by := wrapf(to - from, -180.0, 180.0)
	var ticks := absf(by) / 4.0
	for i: int in range(1, 9):
		boat.add_key(time + ticks * i / 8.0 + i * 0.05, at, from + by * smoothstep(0.0, 1.0, i / 8.0))
	return time + ticks + 0.4


static func _pull(boat: Boat, time: float, from: Vector2, to: Vector2, angle: float) -> float:
	var ticks := 4.0 + from.distance_to(to) / 0.35
	for i: int in range(1, 9):
		boat.add_key(time + ticks * i / 8.0, from.lerp(to, smoothstep(0.0, 1.0, i / 8.0)), angle)
	return time + ticks


# --- save ---------------------------------------------------------------------------------------------------

func on_building_removed(b: Building) -> void:
	if b.order and b.order.refits():
		_sim.gunnery.on_yard_removed(b)
	elif b.order:
		_give_back(b)


func to_dict() -> Dictionary:
	var list: Array = []
	for boat: Boat in boats.values():
		list.append(boat.to_dict())
	return {"next": _next_id, "boats": list, "fishing": fishing.to_dict(), "trade": trade.to_dict(), "guests": guests.to_dict(), "ferries": ferries.to_dict()}


func from_dict(d: Dictionary) -> void:
	boats.clear()
	_stands.clear()
	_charts = [null, null]
	_next_id = int(d.get("next", 1))
	fishing.from_dict(d.get("fishing", {}))
	trade.from_dict(d.get("trade", {}))
	voyage.forget()
	for e: Dictionary in d.get("boats", []):
		var boat := Boat.from_dict(e)
		boats[boat.id] = boat
	guests.from_dict(d.get("guests", {}))
	ferries.from_dict(d.get("ferries", {}))
	_note_occupied()
