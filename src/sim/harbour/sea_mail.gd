class_name SeaMail
extends RefCounted
## Mail caravels: whenever there is room on the board they fetch a letter from the Old Continent, without waiting for the
## big ship. Their captains tell over there what the settlement has, so the letters ask for that rather than for
## anything else, and they bring the news what will be wanted next season (SeaTrade).

const AWAY_DAYS := 1
## The crew rests so long between two voyages.
const REST := 10 * 60

var _sim: Simulation
var _fleet: FleetSystem


func _init(sim: Simulation, fleet: FleetSystem) -> void:
	_sim = sim
	_fleet = fleet


func carries(boat: Boat) -> bool:
	return _fleet.def_of(boat.kind).mails


func ships() -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in _fleet.boats.values():
		if carries(boat):
			out.append(boat)
	return out


## Places on the board for which nobody has gone yet.
func room() -> int:
	var n := Letters.MOST - _sim.letters.list.size()
	for boat: Boat in ships():
		n -= maxi(boat.mail, 1 if boat.phase in [Boat.Phase.VOYAGE, Boat.Phase.AWAY] else 0)
	return n


func step() -> void:
	if _sim.letter_defs.is_empty():
		return
	for boat: Boat in _fleet.boats.values():
		if not carries(boat) or _sim.explorers.of_ship(boat.id):
			continue
		if boat.phase == Boat.Phase.VOYAGE and _sim.tick >= boat.end_tick():
			_fleet.voyage.vanish(boat, AWAY_DAYS)
		if _sim.tick % 10 != boat.id % 10:
			continue
		if boat.phase == Boat.Phase.MOORED:
			_at_pier(boat)
		elif boat.phase == Boat.Phase.AWAY and _fleet.voyage.come_back(boat):
			boat.mail = 2 if _sim.letters.list.is_empty() else 1
			_sim.chronicle.add(&"mail_back", [boat.name])


func _at_pier(boat: Boat) -> void:
	if not _fleet.voyage.at_pier(boat):
		return
	if boat.mail:
		var n := _sim.letters.bring(boat.name, boat.mail)
		if n == 0 and _sim.letters.list.size() < Letters.MOST:
			n = boat.mail  # nobody over there has a wish we could fulfil
		if n:
			boat.mail = 0
			boat.load_tick = _sim.tick
			_fleet.trade.hear(_fleet.trade.season() + 1)
		return
	if _sim.tick - boat.load_tick < REST and boat.load_tick > 0 or not _fleet.voyage.may_sail():
		return
	if not boat.cargo.is_empty():
		return  # what it found far away is still on board
	if room() > 0 and _sim.harbour.berth() != null and _sim.letters.somebody_writes() and _fleet.voyage.sail(boat):
		_sim.chronicle.add(&"mail_left", [boat.name])
