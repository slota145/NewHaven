class_name GovernorDeeds
extends RefCounted
## What the governor has brought to the settlement with their own hands, for fun: nobody waits for it or counts on it.
## Fish come from the water; wood from the knotty logs that woodcutters leave lying at every hut, a few new ones each day, or
## from trees the governor fells: such a tree gives logs, which can go to a store as they are, or to a hut, where the governor
## splits them and gets twice as much.

## Nobody carries more at once.
const LOAD := 6
const GOODS: Array[StringName] = [&"fish", &"wood"]
const HUT := &"woodcutter"
## Knotty logs at a hut in the morning.
const KNOTS := 5
## Logs of one tree, and what one gives when it is split. So many may lie at a hut, and so many trees in the wood.
const LOGS := 3
const SPLIT_GIVES := 2
const MOST_LAID := 6
const MOST_TRUNKS := 3

var helm: GovernorHelm
var smith: GovernorForge
var potter: GovernorPots
var baker: GovernorLoaves
var brought: Dictionary[StringName, int] = {}
## Split by the governor and not brought to a store yet.
var split_wood := 0
## Logs split today at each hut, and which day that was.
var _used: Dictionary[int, int] = {}
## The tree the governor is at now: woodcutters leave it to them (-1 = none).
var tree := -1
## Logs that lie where a tree of the governor's fell, by its cell; those at the huts; and those in the arms.
var trunks: Dictionary[int, int] = {}
var laid: Dictionary[int, int] = {}
var logs := 0
## Where the logs in the arms come from.
var _logs_from := -1
var felled := 0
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
	smith = GovernorForge.new(sim)
	potter = GovernorPots.new(sim)
	baker = GovernorLoaves.new(sim)


## Knotty logs that still lie at this hut.
func knots(building: int) -> int:
	var b: Building = _sim.buildings.buildings.get(building)
	if b == null or not b.done or b.def_id != HUT:
		return 0
	return KNOTS - (_used.get(building, 0) if _day == _sim.calendar.day(_sim.tick) else 0)


func step() -> void:
	if _sim.tick % 10:
		return
	for cell: int in trunks.keys():
		if _sim.buildings.occupancy[cell] or _sim.roads.has(cell) or _sim.moats.has(cell):
			trunks.erase(cell)  # something was built there: they made good use of it
	for hut: int in laid.keys():
		if not _sim.buildings.buildings.has(hut):
			laid.erase(hut)


## Why the governor cannot fell this tree ("" = they can).
func may_fell(cell: int) -> String:
	if not _sim.region.has_tree(cell):
		return "Tu nie ma drzewa."
	if _sim.park.has(cell):
		return "To drzewo rośnie w parku. Zostaje."
	if _sim.production.is_reserved(cell) or _sim.forestry.at_work(cell):
		return "Tym drzewem zajmuje się już drwal."
	if trunks.size() >= MOST_TRUNKS:
		return "Najpierw zbierz kłody z poprzednich drzew."
	return ""


func choose(cell: int) -> void:
	if may_fell(cell) == "":
		tree = cell


func fell(cell: int) -> void:
	if tree != cell or may_fell(cell) != "":
		return
	tree = -1
	_sim.production.fell(cell)
	trunks[cell] = LOGS
	if felled == 0:
		_sim.chronicle.add(&"first_deed_tree", [])
	felled += 1


func take_logs(cell: int) -> void:
	if logs > 0 or not trunks.has(cell):
		return
	logs = trunks[cell]
	_logs_from = cell
	trunks.erase(cell)


## Room for what is in the arms at this hut.
func room_at(building: int) -> bool:
	var b: Building = _sim.buildings.buildings.get(building)
	return b != null and b.done and b.def_id == HUT and laid.get(building, 0) + maxi(logs, 1) <= MOST_LAID


func lay_logs(building: int) -> void:
	if logs > 0 and room_at(building):
		laid[building] = laid.get(building, 0) + logs
		logs = 0


func store_logs() -> void:
	_sim.stockpile.add(&"wood", logs)
	brought[&"wood"] = brought.get(&"wood", 0) + logs
	logs = 0


func drop_logs() -> void:
	if logs > 0:
		trunks[_logs_from] = logs
	logs = 0


## Logs that can be split at this hut, and what the next one gives: first the governor's own, then the knotty ones.
func to_split(building: int) -> int:
	return laid.get(building, 0) + knots(building)


func gives(building: int) -> int:
	return SPLIT_GIVES if laid.get(building, 0) > 0 else 1


func split(building: int) -> void:
	if laid.get(building, 0) > 0:
		laid[building] -= 1
		if laid[building] == 0:
			laid.erase(building)
		split_wood += SPLIT_GIVES
		return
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
	if felled:
		var lie: Array = []
		for cell: int in trunks:
			lie.append([cell, trunks[cell]])
		var at: Array = []
		for hut: int in laid:
			at.append([hut, laid[hut]])
		out["_trees"] = {"n": felled, "lie": lie, "at": at, "logs": logs, "from": _logs_from, "ready": split_wood}
	if not helm.to_dict().is_empty():
		out["_helm"] = helm.to_dict()
	if smith.made:
		out["_smith"] = smith.to_dict()
	if potter.made:
		out["_potter"] = potter.to_dict()
	if baker.made:
		out["_baker"] = baker.to_dict()
	if crates or crate_count:
		out["_crates"] = {"n": crates, "good": String(crate_good), "has": crate_count}
	return out


func from_dict(d: Dictionary) -> void:
	brought.clear()
	_used.clear()
	_day = -1
	split_wood = 0
	helm.from_dict(d.get("_helm", {}))
	smith.from_dict(d.get("_smith", {}))
	potter.from_dict(d.get("_potter", {}))
	baker.from_dict(d.get("_baker", {}))
	tree = -1
	trunks.clear()
	laid.clear()
	var t: Dictionary = d.get("_trees", {})
	felled = int(t.get("n", 0))
	logs = int(t.get("logs", 0))
	_logs_from = int(t.get("from", -1))
	split_wood = int(t.get("ready", 0))
	for one: Array in t.get("lie", []):
		trunks[int(one[0])] = int(one[1])
	for one: Array in t.get("at", []):
		laid[int(one[0])] = int(one[1])
	var c: Dictionary = d.get("_crates", {})
	crates = int(c.get("n", 0))
	crate_good = StringName(c.get("good", ""))
	crate_count = int(c.get("has", 0))
	for key: String in d:
		if key in ["_crates", "_helm", "_trees", "_smith", "_potter", "_baker"]:
			continue
		if key != "_split":
			brought[StringName(key)] = int(d[key])
			continue
		_day = int(d[key]["day"])
		split_wood = int(d[key]["ready"])
		for id: String in d[key]["used"]:
			_used[int(id)] = int(d[key]["used"][id])
