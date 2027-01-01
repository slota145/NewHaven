class_name RavenPrize
extends RefCounted
## Whoever wins one of the king's hard commissions may keep the ship of the Brotherhood (ShipDef.prize): nobody can order one. It
## comes in from the sea by day, in good weather and as soon as there is room for it at a high deck, and people go to the
## quay and wave. There is only ever the one.

const KIND := &"raven"
const LOOK_EVERY := 30
## Who goes to have a look: so many at the most, and as long as it comes in and so many ticks after that.
const CROWD := 18
const LINGER := 180

## The one that gave up first: the ship keeps its name ("" = somebody won before there were prizes).
var name := ""
var boat_id := 0
## When it was moored for the first time (-1 = not yet).
var moored := -1
## It waits outside: there is no room.
var no_room := false
var _stands := PackedInt32Array()
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## It is ours, and not in the harbour yet.
func owed() -> bool:
	return boat_id == 0 and _sim.commissions.wins[Commissions.LEVELS - 1] > 0 and _sim.ship_defs.has(KIND)


## The next hard one brings it.
func to_win() -> bool:
	return boat_id == 0 and not owed() and _sim.ship_defs.has(KIND)


## While there is something to wave at (null = not now).
func arriving() -> Boat:
	if boat_id == 0 or moored >= 0 and _sim.tick >= moored + LINGER:
		return null
	return _sim.fleet.boats.get(boat_id)


func step() -> void:
	if boat_id and moored < 0:
		var b: Boat = _sim.fleet.boats.get(boat_id)
		if b and b.phase == Boat.Phase.MOORED:
			moored = _sim.tick
			_sim.chronicle.add(&"prize_home", [b.name])
			_sim.events.fleet_changed.emit()
	if _sim.tick % LOOK_EVERY != 11 or not owed() or _sim.governor.helm.aboard or not _sim.fleet.voyage.may_sail():
		return
	var names := _sim.fleet.def_of(KIND).names
	var boat := _sim.fleet.appear(KIND, name if name else names[absi(_sim.world_seed) % names.size()])
	no_room = boat == null
	if boat == null:
		return
	boat_id = boat.id
	boat.guns = _sim.gunnery.guns_of(boat)
	boat.powder = 1
	_sim.chronicle.add(&"prize_comes", [boat.name])
	_sim.events.fleet_changed.emit()


## A free place on the quay with a view of it (-1 = none, or enough people are there).
func stand_for(c: Citizen) -> int:
	var boat := arriving()
	if boat == null or boat.out == Vector2i.ZERO:
		return -1
	if _stands.is_empty():
		_find_stands(boat)
	var taken: Dictionary[int, bool] = {}
	for other: Citizen in _sim.population.citizens.values():
		if other != c and other.act == Citizen.Act.WATCH and other.building_id == 0:
			taken[other.walk.cells[-1] if other.walk else other.cell] = true
	var there := 0
	for cell: int in _stands:
		there += 1 if taken.has(cell) else 0
	if there >= CROWD:
		return -1
	if c.cell in _stands and c.walk == null and not taken.has(c.cell):
		return c.cell
	for cell: int in _stands:
		if not taken.has(cell):
			return cell
	return -1


## Decks along its side, one step back from the edge, for the porters need their way.
func _find_stands(boat: Boat) -> void:
	var size := _sim.region.size
	var foot := Vector2i((Vector2(boat.place.x, boat.place.y) / 100.0 - Vector2(boat.out) * (0.5 + _sim.fleet.half_width(boat))).floor())
	var along := Vector2i(absi(boat.out.y), absi(boat.out.x))
	var found: Array[Array] = []
	for k: int in range(-16, 17):
		for back: int in range(1, 5):
			var p := foot + along * k - boat.out * back
			if not _sim.region.in_bounds(p.x, p.y) or not _sim.paths.can_stand(p.x, p.y) or not _sim.roads.has_deck(p.y * size + p.x):
				continue
			var cell := p.y * size + p.x
			found.append([absf(k) * 0.6 + back + (absi(hash(cell)) % 100) * 0.05, cell])
	found.sort()
	for f: Array in found.slice(0, CROWD * 2):
		_stands.append(f[1])


func stands() -> PackedInt32Array:
	return _stands


func to_dict() -> Dictionary:
	return {"name": name, "boat": boat_id, "moored": moored}


func from_dict(d: Dictionary) -> void:
	name = str(d.get("name", ""))
	boat_id = int(d.get("boat", 0))
	moored = int(d.get("moored", -1))
