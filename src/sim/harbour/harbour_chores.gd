class_name HarbourChores
extends RefCounted
## Small jobs that keep a harbour alive. In the evening somebody of the settlement goes from lantern to lantern with a long pole
## and lights them (without anybody free the lanterns burn by themselves, so nobody ever has to do without light). By day sailors
## of the ships at the piers come ashore, two at a time, to patch a sail, and sea fishers with nothing to carry mend their nets
## beside them. None of it is needed for anything and none of it costs anything.
## The places are the frames for nets and sails that PortLayout puts on wide quays.

## The lamplighter: when the round is planned, when it may begin, when the last lantern should burn, and when those still dark
## light up by themselves (minutes of the day).
const PLAN := 16 * 60 + 30
const FIRST := 16 * 60 + 45
const LATEST := 18 * 60
const READY := 19 * 60 + 15
const ALL_LIT := 20 * 60
## Lanterns of one round, ticks at each of them, and how far away the lamplighter lives at most (m).
const MOST_LAMPS := 30
const LIGHTING := 5
const NEAR := 160.0
## Mending: hours, seats at a frame, how long somebody stays (and up to as much longer), and how far they come (cells).
const MEND_FROM := 8 * 60
const MEND_TO := 17 * 60
const SEATS := 2
const STAY := 110
const FAR := 160
## Fishers mend for so long, at a quay not further than this from their house (m).
const FISHERS_STAY := 70
const FISHERS_NEAR := 90.0
## Pause between two visits of the same ship.
const REST := 5 * 60

enum Phase { COMING, SITTING, GOING }


## A sailor who has come ashore to mend. ship: number of the ship, 0 = the king's.
class Hand:
	extends RefCounted
	var ship := 0
	var number := 0
	## The frame (as in PortLayout.props) and the seat at it.
	var spot := Vector4i.ZERO
	var seat := 0
	var phase := Phase.COMING
	var walk: Walk
	var cell := -1
	## When they sat down, and until when they stay.
	var since := 0
	var until := 0

	func to_dict() -> Dictionary:
		return {"ship": ship, "n": number, "spot": [spot.x, spot.y, spot.z, spot.w], "seat": seat, "phase": phase,
			"walk": walk.to_dict() if walk else {}, "cell": cell, "since": since, "until": until}

	static func from_dict(d: Dictionary) -> Hand:
		var h := Hand.new()
		h.ship = int(d["ship"])
		h.number = int(d["n"])
		h.spot = HarbourChores._four(d["spot"])
		h.seat = int(d["seat"])
		h.phase = int(d["phase"]) as Phase
		var way: Dictionary = d["walk"]
		h.walk = Walk.from_dict(way) if not way.is_empty() else null
		h.cell = int(d["cell"])
		h.since = int(d["since"])
		h.until = int(d["until"])
		return h


## The lamplighter (0 = nobody), the lanterns of this evening in the order of the round, how many of them burn, and when it begins.
var keeper := 0
var tour: Array[Vector4i] = []
var lit := 0
var start := 0
var hands: Array[Hand] = []
## Fishers at a net: citizen -> the cell they sit at.
var menders: Dictionary[int, int] = {}
var _next: Dictionary[int, int] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func step() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute == PLAN:
		_plan()
	elif minute == ALL_LIT:
		lit = tour.size()
	if minute == start and lit < tour.size():
		var c: Citizen = _sim.population.citizens.get(keeper)
		if c:
			_sim.routine.replan(c)
	for i: int in range(hands.size() - 1, -1, -1):
		if not _go_on(hands[i]):
			hands.remove_at(i)
	for id: int in menders.keys():
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null or c.act != Citizen.Act.MEND:
			menders.erase(id)
	if _sim.tick % 10 == 5 and minute >= MEND_FROM and minute < MEND_TO and outdoors():
		_call_hands()


## Nobody sits on a quay in the rain or in the snow.
func outdoors() -> bool:
	return not _sim.weather.raining() and _sim.calendar.season(_sim.tick) != 3


# --- the lamplighter ----------------------------------------------------------------------------------------

## Who goes, and past which lanterns: always on to the nearest one.
func _plan() -> void:
	tour.clear()
	lit = 0
	start = 0
	var left := _sim.harbour.layout.lanterns.duplicate()
	if left.is_empty() or _sim.feast.soon():
		return
	var who := _choose(left)
	if who == null:
		return
	var at := _sim.routine.home_cell(who)
	var ticks := 0
	while not left.is_empty() and tour.size() < MOST_LAMPS:
		var here := _pos(at)
		left.sort_custom(func(a: Vector4i, b: Vector4i) -> bool:
			return absi(a.x - here.x) + absi(a.y - here.y) < absi(b.x - here.x) + absi(b.y - here.y))
		var lamp: Vector4i = left.pop_front()
		var cell := foot(lamp)
		if cell < 0:
			continue
		var way := _sim.paths.route(at, cell)
		if way.is_empty() and cell != at or not _sim.routine.dry_way(at, cell):
			continue
		tour.append(lamp)
		if tour.size() > 1:
			ticks += _sim.paths.walk_ticks(way) + LIGHTING
		at = cell
	if tour.is_empty():
		return
	start = clampi(READY - ticks, FIRST, LATEST)
	if keeper != who.id:
		if keeper == 0:
			_sim.chronicle.add(&"first_lamplighter", [who.full_name()])
		keeper = who.id


## The same one as long as they are there; otherwise somebody old without work, then anybody free, then somebody from the port.
func _choose(lamps: Array[Vector4i]) -> Citizen:
	var middle := Vector2.ZERO
	for l: Vector4i in lamps:
		middle += Vector2(l.x + 0.5, l.y + 0.5) / lamps.size()
	var best: Citizen = null
	var least := INF
	for id: int in _sim.population.citizens:
		var c: Citizen = _sim.population.citizens[id]
		var rank := _rank(c)
		if rank < 0:
			continue
		var away := Walk.centre(_sim.routine.home_cell(c), _sim.region.size).distance_to(middle)
		if away > NEAR:
			continue
		var cost := away + rank * 1000.0 - (10000.0 if id == keeper else 0.0)
		if cost < least:
			least = cost
			best = c
	return best


func _rank(c: Citizen) -> int:
	if c.stage == Citizen.Stage.CHILD or c.act == Citizen.Act.ABOARD:
		return -1
	var work: Building = _sim.buildings.buildings.get(c.workplace_id)
	if work == null:
		return 0 if c.stage == Citizen.Stage.ELDER else 1
	var def: BuildingDef = _sim.building_defs[work.def_id]
	if def.tavern or def.bath or def.market or def.office or def.watch or def.battery or def.carts or SeaFishing.fishes(def) or Hunting.hunts_here(def) or def.crane:
		return -1  # they are away then, or needed until late
	return 2 if def.id == &"harbour_store" or def.slip else 3


## Where one stands to light a lantern: before it, or beside it (-1 = nowhere).
func foot(lamp: Vector4i) -> int:
	var at := Vector2i(lamp.x, lamp.y)
	var out := Vector2i(lamp.z, lamp.w)
	for d: Vector2i in [-out, Vector2i(out.y, out.x), Vector2i(-out.y, -out.x)] as Array[Vector2i]:
		var p := at + d
		if _sim.paths.can_stand(p.x, p.y) and not _sim.harbour.layout.blocked.has(_sim.region.index(p.x, p.y)):
			return _sim.region.index(p.x, p.y)
	return -1


## Whether it is time for somebody to go round with the pole.
func calls(c: Citizen) -> bool:
	if c.id != keeper or lit >= tour.size():
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute >= start and minute < ALL_LIT


## On to the next lantern; the one where they stood burns now.
func light_next(c: Citizen) -> bool:
	if c.act == Citizen.Act.LAMPS and c.walk == null and lit < tour.size() and c.cell == foot(tour[lit]):
		lit += 1
	while lit < tour.size():
		var cell := foot(tour[lit]) if tour[lit] in _sim.harbour.layout.lanterns else -1
		if cell >= 0:
			_sim.routine.stay(c, Citizen.Act.LAMPS, cell, LIGHTING, 0)
			return true
		lit += 1
	return false


## Number of a lantern in the round (-1 = it lights up by itself, as all do when nobody goes).
func number_of(lamp: Vector4i) -> int:
	return tour.find(lamp)


# --- mending ------------------------------------------------------------------------------------------------

## The frames of a kind that stand on the quays.
func spots(what: PortLayout.Prop) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	for p: Vector4i in _sim.harbour.layout.props:
		if p.z == what:
			out.append(p)
	return out


## The free cell before a seat, from where one sits down (-1 = something stands there).
func seat_cell(spot: Vector4i, seat: int) -> int:
	var size := Vector2(3, 2) if spot.w % 2 == 0 else Vector2(2, 3)
	var at := Vector2(spot.x, spot.y) + size * 0.5 + Vector2(-1.0 if seat == 0 else 1.0, 1.5).rotated(-spot.w * PI * 0.5)
	var cell := Vector2i(floori(at.x), floori(at.y))
	if not _sim.paths.can_stand(cell.x, cell.y) or _sim.harbour.layout.blocked.has(_sim.region.index(cell.x, cell.y)):
		return -1
	return _sim.region.index(cell.x, cell.y)


func _taken(spot: Vector4i, seat: int) -> bool:
	for h: Hand in hands:
		if h.spot == spot and h.seat == seat and h.phase != Phase.GOING:
			return true
	return menders.values().has(seat_cell(spot, seat))


## A free seat: [spot, seat, cell], or nothing.
func _free_seat(what: PortLayout.Prop) -> Array:
	for spot: Vector4i in spots(what):
		for seat: int in SEATS:
			var cell := seat_cell(spot, seat)
			if cell >= 0 and not _taken(spot, seat):
				return [spot, seat, cell]
	return []


## Two sailors of a ship at a pier come to the sails, one ship after the other.
func _call_hands() -> void:
	if spots(PortLayout.Prop.SAIL).is_empty():
		return
	var ships := _sim.tavern.ships_in()
	for ship: int in ships:
		if _sim.tick < _next.get(ship, 0):
			continue
		var from: int = ships[ship][0]
		var came := 0
		for i: int in SEATS:
			var place := _free_seat(PortLayout.Prop.SAIL)
			if place.is_empty():
				break
			var way := _sim.paths.route(from, place[2])
			if way.is_empty() or way.size() > FAR:
				continue
			var h := Hand.new()
			h.ship = ship
			h.number = i
			h.spot = place[0]
			h.seat = place[1]
			h.walk = _sim.paths.walk(way, _sim.tick + i * 6, 1.0)
			hands.append(h)
			came += 1
		if came:
			_next[ship] = _sim.tick + REST
			return


## False = back on board.
func _go_on(h: Hand) -> bool:
	match h.phase:
		Phase.COMING:
			if h.spot not in _sim.harbour.layout.props:
				_send_back(h)
			elif _sim.tick >= h.walk.arrive_tick:
				_sim.paths.tread(h.walk.cells)
				h.cell = h.walk.cells[-1]
				h.walk = null
				h.phase = Phase.SITTING
				h.since = _sim.tick
				h.until = _sim.tick + STAY + absi(hash(Vector3i(_sim.tick, h.ship, 5))) % STAY
		Phase.SITTING:
			if _sim.tick >= h.until or not outdoors() or h.spot not in _sim.harbour.layout.props:
				_send_back(h)
		Phase.GOING:
			if h.walk and _sim.tick >= h.walk.arrive_tick:
				_sim.paths.tread(h.walk.cells)
				h.walk = null
	return h.phase != Phase.GOING or h.walk != null


func _send_back(h: Hand) -> void:
	var from := h.cell
	if h.walk:
		from = h.walk.cells[clampi(roundi(h.walk.progress(_sim.tick)), 0, h.walk.cells.size() - 1)]
	var foot_ := _sim.tavern.gangway(h.ship)
	var way := _sim.paths.route(from, foot_) if foot_ >= 0 else PackedInt32Array()
	h.walk = _sim.paths.walk(way, _sim.tick, 1.0) if not way.is_empty() else null
	h.phase = Phase.GOING


## The ship wants to sail: True while it has to wait for somebody.
func recall(ship: int) -> bool:
	var out := false
	for h: Hand in hands:
		if h.ship != ship:
			continue
		if h.phase != Phase.GOING:
			_send_back(h)
		out = out or h.walk != null
	return out


## A sea fisher with nothing to do at the boat sits down at a net on the quay. False = no place there.
func mends(c: Citizen, work: Building, left: int) -> bool:
	if not outdoors() or left < FISHERS_STAY or _sim.calendar.minute_of_day(_sim.tick) >= MEND_TO:
		return false
	if menders.has(c.id) and c.cell == menders[c.id]:
		return false  # it is time for something else
	for spot: Vector4i in spots(PortLayout.Prop.NETS):
		if Vector2(spot.x, spot.y).distance_to(work.middle()) > FISHERS_NEAR:
			continue
		for seat: int in SEATS:
			var cell := seat_cell(spot, seat)
			if cell < 0 or _taken(spot, seat) or not _sim.routine.dry_way(c.cell, cell):
				continue
			menders[c.id] = cell
			_sim.routine.stay(c, Citizen.Act.MEND, cell, FISHERS_STAY, work.id)
			return true
	return false


## The seat of a fisher who is at a net: [spot, seat] (or nothing).
func seat_of(c: Citizen) -> Array:
	if c.act != Citizen.Act.MEND or c.walk or not menders.has(c.id):
		return []
	for spot: Vector4i in spots(PortLayout.Prop.NETS):
		for seat: int in SEATS:
			if seat_cell(spot, seat) == c.cell:
				return [spot, seat]
	return []


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var lamps: Array = []
	for l: Vector4i in tour:
		lamps.append([l.x, l.y, l.z, l.w])
	var list: Array = []
	for h: Hand in hands:
		list.append(h.to_dict())
	return {"keeper": keeper, "round": lamps, "lit": lit, "start": start, "hands": list, "menders": menders.duplicate(), "next": _next.duplicate()}


func from_dict(d: Dictionary) -> void:
	keeper = int(d.get("keeper", 0))
	lit = int(d.get("lit", 0))
	start = int(d.get("start", 0))
	tour.clear()
	for l: Array in d.get("round", []):
		tour.append(_four(l))
	hands.clear()
	for h: Dictionary in d.get("hands", []):
		hands.append(Hand.from_dict(h))
	menders = TavernLife._numbers(d.get("menders", {}))
	_next = TavernLife._numbers(d.get("next", {}))


static func _four(a: Array) -> Vector4i:
	return Vector4i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))
