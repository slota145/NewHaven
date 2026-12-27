class_name Privileges
extends RefCounted
## The Book of Privileges: for goods and gold sent to the Old Continent the king grants new possibilities. The player
## chooses one privilege at a time; porters and sailors treat it like an accepted letter (Letters.orders), in as many
## voyages as it takes. What has sailed stays counted when the player turns to another page. Nothing that a settlement
## could do without the book is ever closed.

const FIELD_CELLS := &"field_cells"
const HARBOUR_DEPTH := &"harbour_depth"
const CRANE_LOADS := &"crane_loads"
## Stands for the book where a load has the number of its letter.
const ORDER_ID := 0

var granted: Array[StringName] = []
## The privilege goods are sent for now (empty = none).
var chosen: StringName
## Started privileges -> what has sailed and what is still wanted.
var orders: Dictionary[StringName, Letter] = {}

var _sim: Simulation
var _effects: Dictionary[StringName, float] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


func def(id: StringName) -> PrivilegeDef:
	return _sim.privilege_defs.get(id)


## A limit of the settlement: the best one granted, never less than what everybody has.
func value(effect: StringName, base: float) -> float:
	return maxf(base, _effects.get(effect, base))


## It can be sent for (or is being sent for).
func available(id: StringName) -> bool:
	var d := def(id)
	if d == null or d.planned or id in granted:
		return false
	for other: StringName in d.needs:
		if other not in granted:
			return false
	return true


## What people carry to the quay for the book now, or null.
func order() -> Letter:
	return orders.get(chosen) if chosen != &"" else null


func choose(id: StringName) -> void:
	if not available(id):
		return
	if _sim.setup.free_building:
		grant(id)
		return
	if not orders.has(id):
		orders[id] = _order(id)
	chosen = id


## Nothing more is sent; what lies on the quay goes back to the stores.
func stop() -> void:
	chosen = &""


func grant(id: StringName) -> void:
	if id in granted or def(id) == null:
		return
	granted.append(id)
	orders.erase(id)
	if chosen == id:
		chosen = &""
	_count()
	_sim.chronicle.add(&"privilege", [def(id).title])


## Granted to another settlement of ours: it holds here as well.
func share(id: StringName) -> void:
	if id in granted or def(id) == null:
		return
	granted.append(id)
	orders.erase(id)
	if chosen == id:
		chosen = &""
	_count()


## How much of the price has sailed (0..1), all goods counted by their worth.
func progress(id: StringName) -> float:
	if id in granted:
		return 1.0
	var l: Letter = orders.get(id)
	if l == null:
		return 0.0
	var all := 0.0
	var sent := 0.0
	for good: StringName in l.wants:
		var worth: int = _sim.balance.trade_values.get(good, 1)
		all += l.wants[good] * worth
		sent += l.sent.get(good, 0) * worth
	return sent / maxf(all, 1.0)


func _order(id: StringName) -> Letter:
	var l := Letter.new()
	l.id = ORDER_ID
	l.def_id = id
	l.state = Letter.State.ACCEPTED
	l.wants = def(id).cost.duplicate()
	return l


func _count() -> void:
	_effects.clear()
	for id: StringName in granted:
		var d := def(id)
		for effect: StringName in d.effects:
			_effects[effect] = maxf(_effects.get(effect, d.effects[effect]), d.effects[effect])


func to_dict() -> Dictionary:
	var sent := {}
	for id: StringName in orders:
		sent[id] = orders[id].sent.duplicate()
	return {"granted": granted.duplicate(), "chosen": chosen, "sent": sent}


func from_dict(d: Dictionary) -> void:
	granted.clear()
	orders.clear()
	for id: Variant in d.get("granted", []):
		if def(StringName(id)):
			granted.append(StringName(id))
	var sent: Dictionary = d.get("sent", {})
	for id: Variant in sent:
		if not available(StringName(id)):
			continue
		var l := _order(StringName(id))
		for good: Variant in sent[id]:
			l.sent[StringName(good)] = int(sent[id][good])
		orders[StringName(id)] = l
	chosen = StringName(d.get("chosen", ""))
	if not orders.has(chosen):
		chosen = &""
	_count()
