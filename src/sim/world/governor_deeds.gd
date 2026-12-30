class_name GovernorDeeds
extends RefCounted
## What the governor has brought to the settlement with their own hands, for fun: nobody waits for it or counts on it.
## Fish come from the water; wood from the knotty logs that woodcutters leave lying at every hut, a few new ones each day.

## Nobody carries more at once.
const LOAD := 5
const GOODS: Array[StringName] = [&"fish", &"wood"]
const HUT := &"woodcutter"
## Knotty logs at a hut in the morning.
const KNOTS := 5

var helm: GovernorHelm
var brought: Dictionary[StringName, int] = {}
## Split by the governor and not brought to a store yet.
var split_wood := 0
## Logs split today at each hut, and which day that was.
var _used: Dictionary[int, int] = {}
## The crate from a ship in their arms: in nobody's stock until it is put down.
var crate_good := &""
var crate_count := 0
## Crates carried to a store so far.
var crates := 0
var _day := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	helm = GovernorHelm.new(sim)


## Knotty logs that still lie at this hut.
func knots(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	if b == null or not b.done or b.def_id != HUT:
		return 0
	return KNOTS - (_used.get(building, 0) if _day == _sim.calendar.day(_sim.tick) else 0)


func split(building: int) -> void:
	if knots(building) <= 0:
		return
	var today := _sim.calendar.day(_sim.tick)
	if _day != today:
		_day = today
		_used.clear()
	_used[building] = _used.get(building, 0) + 1
	split_wood += 1


func bring(good: StringName, count: int) -> void:
	var n := mini(count, LOAD)
	if good == &"wood":
		n = mini(n, split_wood)
	if not good in GOODS or n <= 0:
		return
	if not brought.has(good):
		_sim.chronicle.add(&"first_deed" if good == &"fish" else &"first_deed_wood", [])
	if good == &"wood":
		split_wood -= n
	brought[good] = brought.get(good, 0) + n
	_sim.stockpile.add(good, n)


## Places where ships' goods wait to be carried to the stores (numbers of Quayside).
func landings() -> Array[int]:
	var out: Array[int] = []
	var ids: Array[int] = [Letters.QUAY]
	for boat: Boat in _sim.fleet.boats.values():
		ids.append(SeaTrade.place_id(boat.id))
	for id: int in ids:
		if waits(id) != &"":
			out.append(id)
	return out


## What the next crate there holds (&"" = there is nothing to carry): gold first, then what there is most of.
func waits(id: int) -> StringName:
	var place := _sim.logistics.quayside(id)
	var best := &""
	if place == null or place.porter_cell() < 0:
		return best
	var most := 0
	for good: StringName in place.goods():
		# a horse does not fit into a crate
		var n := 0 if good == HorseKeeping.HORSE else -place.short(good)
		if n > 0 and good == Letters.GOLD:
			return good
		if n > most:
			most = n
			best = good
	return best


## A load as big as a porter's. Whoever was coming for it finds that the governor was faster.
func lift(id: int) -> void:
	var good := waits(id)
	if crate_count > 0 or good == &"":
		return
	var place := _sim.logistics.quayside(id)
	crate_good = good
	crate_count = mini(-place.short(good), _sim.balance.carry_capacity)
	place.take(good, crate_count)
	_sim.cranes.note(id, good)


## Only a store counts. Put down elsewhere it goes back to the quay, where porters see to it.
func put_down(in_store: bool) -> void:
	if crate_count <= 0:
		return
	if in_store:
		if crates == 0:
			_sim.chronicle.add(&"first_deed_crate", [])
		crates += 1
	if in_store or not _sim.harbour.leave_on_quay(crate_good, crate_count):
		_sim.stockpile.add(crate_good, crate_count)
	crate_good = &""
	crate_count = 0


func to_dict() -> Dictionary:
	var out := {}
	for good: StringName in brought:
		out[String(good)] = brought[good]
	if _day >= 0:
		var used := {}
		for id: int in _used:
			used[str(id)] = _used[id]
		out["_split"] = {"day": _day, "used": used, "ready": split_wood}
	if not helm.to_dict().is_empty():
		out["_helm"] = helm.to_dict()
	if crates or crate_count:
		out["_crates"] = {"n": crates, "good": String(crate_good), "has": crate_count}
	return out


func from_dict(d: Dictionary) -> void:
	brought.clear()
	_used.clear()
	_day = -1
	split_wood = 0
	helm.from_dict(d.get("_helm", {}))
	var c: Dictionary = d.get("_crates", {})
	crates = int(c.get("n", 0))
	crate_good = StringName(c.get("good", ""))
	crate_count = int(c.get("has", 0))
	for key: String in d:
		if key == "_crates" or key == "_helm":
			continue
		if key != "_split":
			brought[StringName(key)] = int(d[key])
			continue
		_day = int(d[key]["day"])
		split_wood = int(d[key]["ready"])
		for id: String in d[key]["used"]:
			_used[int(id)] = int(d[key]["used"][id])
