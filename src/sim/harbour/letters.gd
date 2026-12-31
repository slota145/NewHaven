class_name Letters
extends Quayside
## Letters from the Old Continent: ships bring requests, the player chooses which to accept. Nothing has a time limit
## and nothing is lost by saying no. For accepted letters people carry goods from the stores to the quay
## (LogisticsSystem, building_id = QUAY), and sailors load them when a ship is in. Only what a ship has taken counts;
## what is missing goes with the next one. The reward comes ashore at once, families come with the next ship.

const GOLD := &"gold"
## Stands for the quay where a trip of a porter has the number of a building.
const QUAY := -1
## Letters on the board at the same time, and new ones a ship brings.
const MOST := 3
const NEW_ONES := 2
## Goods the sailors take at a time, and how long that takes.
const LOT := 10
const LOAD_TICKS := 10
## A ship waits at most so long for what already lies on the quay.
const PATIENCE := 3 * 60
## Cargo that is ready calls the next ship sooner, but not before so many days have passed since the last one.
const REST_DAYS := 2
## Food for so many days stays in the settlement, whatever a king would like to eat.
const KEEP_FOOD_DAYS := 3
## The numbers in the definitions are for so many people.
const PEOPLE := 50.0

var list: Array[Letter] = []
## Goods waiting on the quay for a ship.
var quay: Dictionary[StringName, int] = {}
## What the sailors are carrying aboard now: {good, n, at, letter} (empty = nothing).
var loading: Dictionary = {}
## Families that come with the next ship.
var guests := 0
## Letters answered or put aside, the latest last: they come again only when there are no others.
var past: Array[StringName] = []
## The letter answered last (definition), for the view: its thanks.
var thanked: StringName

var _sim: Simulation
var _next_id := 1
## The visit whose captain has already handed over the letters.
var _visit := 0


func _init(sim: Simulation) -> void:
	_sim = sim


func find(id: int) -> Letter:
	for l: Letter in list:
		if l.id == id:
			return l
	return _sim.privileges.order() if id == Privileges.ORDER_ID else null


## Everything goods are sent for: accepted letters, then the chosen privilege.
func orders() -> Array[Letter]:
	var out: Array[Letter] = []
	for l: Letter in list:
		if l.state == Letter.State.ACCEPTED:
			out.append(l)
	var book := _sim.privileges.order()
	if book:
		out.append(book)
	return out


func accepted() -> int:
	var n := 0
	for l: Letter in list:
		n += 1 if l.state == Letter.State.ACCEPTED else 0
	return n


# --- the player ---------------------------------------------------------------------------------------------

func open(id: int) -> void:
	var l := find(id)
	if l and l.state == Letter.State.SEALED:
		l.state = Letter.State.OPEN


func accept(id: int) -> void:
	var l := find(id)
	if l and l.state != Letter.State.ACCEPTED:
		l.state = Letter.State.ACCEPTED


## Puts a letter aside, also an accepted one: what a ship has taken is gone, the rest is carried back.
func drop(id: int) -> void:
	var l := find(id)
	if l:
		_past(l)


func _past(l: Letter) -> void:
	list.erase(l)
	past.erase(l.def_id)
	past.append(l.def_id)


# --- goods --------------------------------------------------------------------------------------------------

## Goods of this kind the accepted letters still wait for (what is being carried aboard counts as sent).
func missing(good: StringName) -> int:
	var n := 0
	for l: Letter in orders():
		n += l.missing(good)
	if loading and loading["good"] == good and find(loading["letter"]):
		n -= loading["n"]
	return n


## How many more should be brought to the quay; less than 0 = so many should go back to the stores.
func short(good: StringName) -> int:
	if quay.has(good) and good in _sim.balance.foods and _sim.food.days_left() < 1.0:
		return -quay[good]  # hungry people come before kings
	return missing(good) - quay.get(good, 0)


## All goods that lie on the quay or are asked for.
func goods() -> Array[StringName]:
	var out: Array[StringName] = []
	for l: Letter in orders():
		for good: StringName in l.wants:
			if good not in out:
				out.append(good)
	for good: StringName in quay:
		if quay[good] > 0 and good not in out:
			out.append(good)
	return out


## How many can be taken from the stock without anybody going hungry.
func spare(good: StringName) -> int:
	var n := _sim.stockpile.amount(good)
	if good in _sim.balance.foods:
		n = mini(n, _sim.food.stock() - ceili(_sim.food.daily_need() * KEEP_FOOD_DAYS))
	return maxi(n, 0)


## Of what this letter lacks, how much already lies on the quay (letters accepted earlier go first).
func waiting(l: Letter, good: StringName) -> int:
	var n: int = quay.get(good, 0)
	for other: Letter in orders():
		if other == l:
			break
		n -= other.missing(good)
	return clampi(n, 0, l.missing(good))


## The goods lie on this cell of the quay (-1 = there is no berth).
func pile_cell() -> int:
	var spot := _spot()
	return -1 if spot.is_empty() else _cell(spot[0])


## Porters put their loads down and pick them up here, beside the pile.
func porter_cell() -> int:
	var spot := _spot()
	return -1 if spot.is_empty() else _cell(spot[1])


## The writing desk of the harbour, if there is room for it (-1 = none).
func desk_cell() -> int:
	var b := _sim.harbour.berth()
	if b == null:
		return -1
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	for side: int in [3, -3]:
		var at := b.foot + along * side - b.out * 3
		if _room(at, along, b.out) and _cell(at) != pile_cell():
			return _cell(at)
	return -1


## Room for one thing more, three metres wide, so many metres along the quay from where a ship lies (-1 = none).
func free_place(sides: Array[int]) -> int:
	var b := _sim.harbour.berth()
	if b == null:
		return -1
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	var taken := [pile_cell(), desk_cell()]
	for inland: int in [3, 4]:
		for side: int in sides:
			var at := b.foot + along * side - b.out * inland
			if _room(at, along, b.out) and not taken.any(func(c: int) -> bool: return c >= 0 and Vector2(_pos(c) - at).length() < 3.0):
				return _cell(at)
	return -1


## Cells people walk around.
func blocked() -> Array[int]:
	var out: Array[int] = []
	var b := _sim.harbour.berth()
	if b == null or _sim.letter_defs.is_empty():
		return out
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	for cell: int in [pile_cell(), desk_cell()]:
		if cell < 0:
			continue
		var at := _pos(cell)
		# on a narrow pier there must be a way past it
		if _room(at, along, b.out):
			out.append_array([cell, _cell(at + along), _cell(at - along)])
	return out


## [where the goods lie, where the porters stand]
func _spot() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var b := _sim.harbour.berth()
	if b == null:
		return out
	var along := Vector2i(absi(b.out.y), absi(b.out.x))
	for inland: int in [3, 2, 1, 0]:
		for side: int in [-3, 3]:
			var at := b.foot + along * side - b.out * inland
			var beside := at - along * signi(side) * 2
			if _deck(at) and _deck(beside) and _deck(at - along * signi(side)):
				out.assign([at, beside])
				return out
	out.assign([b.foot + along * 2, b.foot])
	return out


## Level deck all around, two metres wide on both sides.
func _room(at: Vector2i, along: Vector2i, out: Vector2i) -> bool:
	for x: int in range(-1, 2):
		for z: int in range(-1, 2):
			if not _deck(at + along * x + out * z):
				return false
	return true


func _deck(at: Vector2i) -> bool:
	if not _sim.region.in_bounds(at.x, at.y):
		return false
	var cell := _cell(at)
	var kind: int = _sim.roads.kinds.get(cell, RoadSystem.Kind.NONE)
	return RoadSystem.is_high(kind) and _sim.roads.decks[cell] == _sim.roads.level_of(kind) and _sim.buildings.occupancy[cell] == 0


func _cell(at: Vector2i) -> int:
	return _sim.region.index(at.x, at.y)


@warning_ignore("integer_division")
func _pos(cell: int) -> Vector2i:
	return Vector2i(cell % _sim.region.size, cell / _sim.region.size)


# --- each tick ----------------------------------------------------------------------------------------------

func step() -> void:
	if _sim.letter_defs.is_empty():
		return
	var harbour := _sim.harbour
	if not harbour.moored():
		if _sim.tick % 60 == 0 and not quay.is_empty() and harbour.ship == null:
			if harbour.berth() == null:
				_sim.stockpile.add_all(quay)  # the harbour is gone
				quay.clear()
			elif harbour.next_tick <= _sim.tick + (_sim.balance.ship_gap_days - 1 - REST_DAYS) * GameCalendar.MINUTES_PER_DAY and _some_ready():
				harbour.hurry()  # the flag is up: cargo is waiting
		return
	if _sim.tick < harbour.ship.moor_tick + HarbourSystem.PLANK_TICKS:
		return
	if _visit != harbour.visits:
		_visit = harbour.visits
		_hand_over()
	if not loading.is_empty():
		if _sim.tick < loading["at"]:
			return
		_aboard()
	if harbour.ship.unloading.is_empty() and harbour.ship.families == 0 or not harbour.welcome:
		_next_lot()


## The ship should not leave yet.
func busy() -> bool:
	return not loading.is_empty()


## A whole letter could be loaded.
func _some_ready() -> bool:
	for l: Letter in orders():
		var all := true
		for good: StringName in l.wants:
			all = all and waiting(l, good) >= l.missing(good)
		if all:
			return true
	return false


func _next_lot() -> void:
	if not _sim.harbour.ship.unloading.is_empty() or _sim.tick > _sim.harbour.ship.leave_tick + PATIENCE:
		return
	for l: Letter in orders():
		for good: StringName in l.wants:
			var n := mini(mini(LOT, quay.get(good, 0)), l.missing(good))
			if n > 0:
				take(good, n)
				loading = {"good": good, "n": n, "at": _sim.tick + LOAD_TICKS, "letter": l.id}
				return


## Goods leave the quay.
func take(good: StringName, n: int) -> void:
	quay[good] = quay.get(good, 0) - n
	if quay[good] <= 0:
		quay.erase(good)


func put(good: StringName, n: int) -> void:
	if n > 0:
		quay[good] = quay.get(good, 0) + n


func _aboard() -> void:
	var l := find(loading["letter"])
	var good: StringName = loading["good"]
	if l == null or l.state != Letter.State.ACCEPTED:
		put(good, loading["n"])  # put aside meanwhile: back to the quay
		loading = {}
		return
	# another page of the book may have been chosen meanwhile
	var n := clampi(l.missing(good), 0, loading["n"])
	put(good, loading["n"] - n)
	if n:
		l.sent[good] = l.sent.get(good, 0) + n
	loading = {}
	if l.complete():
		if l.id == Privileges.ORDER_ID:
			_sim.privileges.grant(l.def_id)
		else:
			_reward(l)


func _reward(l: Letter) -> void:
	for good: StringName in l.reward:
		_sim.harbour._unload(good, l.reward[good])
	guests += l.families
	thanked = l.def_id
	_past(l)
	_sim.chronicle.add(&"letter_done", [(_sim.letter_defs[l.def_id] as LetterDef).writer])
	_sim.events.harbour_changed.emit()


# --- new letters --------------------------------------------------------------------------------------------

func _hand_over() -> void:
	bring(_sim.harbour.ship.name, NEW_ONES, false)


## A ship hands over up to so many letters. told: its captain has said what we have. Returns how many there were.
func bring(ship_name: String, most: int, told := true) -> int:
	var n := 0
	while n < most and list.size() < MOST:
		var def := _choose(told)
		if def == null:
			break
		_write(def)
		n += 1
	if n:
		_sim.chronicle.add(&"letters_came" if n > 1 else &"letter_came", [ship_name])
		_sim.events.harbour_changed.emit()
	return n


## There is a wish the settlement could fulfil.
func somebody_writes() -> bool:
	var writers := _writers()
	for id: StringName in _sim.letter_defs:
		var def: LetterDef = _sim.letter_defs[id]
		if not def.first and def.writer not in writers and _possible(def):
			return true
	return past.is_empty() and list.is_empty()


func _writers() -> Array[StringName]:
	var writers: Array[StringName] = []
	for l: Letter in list:
		writers.append((_sim.letter_defs[l.def_id] as LetterDef).writer)
	return writers


func _choose(told := false) -> LetterDef:
	var fresh: Array[LetterDef] = []
	var old: Array[LetterDef] = []
	var writers := _writers()
	for id: StringName in _sim.letter_defs:
		var def: LetterDef = _sim.letter_defs[id]
		if def.first:
			if past.is_empty() and list.is_empty():
				return def
			continue
		if def.writer in writers or not _possible(def):
			continue
		if id in past:
			old.append(def)
		else:
			fresh.append(def)
	if told and fresh.any(_plenty_for):
		fresh.assign(fresh.filter(_plenty_for))
	if not fresh.is_empty():
		return fresh[_sim.rng.randi_range(0, fresh.size() - 1)]
	# all known: the one that was here longest ago
	old.sort_custom(func(a: LetterDef, b: LetterDef) -> bool: return past.find(a.id) < past.find(b.id))
	return null if old.is_empty() else old[0]


## At least half of it lies in the stores already.
func _plenty_for(def: LetterDef) -> bool:
	for good: StringName in def.wants:
		if spare(good) < def.wants[good] * _share() * 0.5:
			return false
	return true


## The wishes grow with the settlement.
func _share() -> float:
	return clampf(_sim.population.count() / PEOPLE, 0.5, 3.0)


## Nobody asks for what the settlement does not have yet.
func _possible(def: LetterDef) -> bool:
	for good: StringName in def.wants:
		if _sim.stockpile.amount(good) > 0:
			continue
		var made := false
		for id: int in _sim.buildings.buildings:
			var b: Building = _sim.buildings.buildings[id]
			var kind: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and kind and kind.works() and ProductionSystem.made(b, kind).has(good):
				made = true
				break
		if not made:
			return false
	return true


func _write(def: LetterDef) -> void:
	var l := Letter.new()
	l.id = _next_id
	_next_id += 1
	l.def_id = def.id
	l.families = def.families
	var k := _share()
	for good: StringName in def.wants:
		l.wants[good] = rounded(def.wants[good] * k)
	for good: StringName in def.reward:
		l.reward[good] = maxi(1, roundi(def.reward[good] * k)) if good == GOLD else rounded(def.reward[good] * k)
	list.append(l)


## Round numbers look like somebody's wish.
static func rounded(n: float) -> int:
	return roundi(n / 5.0) * 5 if n >= 12.0 else maxi(1, roundi(n))


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	var letters: Array = []
	for l: Letter in list:
		letters.append(l.to_dict())
	return {"list": letters, "quay": quay.duplicate(), "loading": loading.duplicate(), "guests": guests,
		"past": past.duplicate(), "thanked": thanked, "next": _next_id, "visit": _visit}


func from_dict(d: Dictionary) -> void:
	list.clear()
	quay.clear()
	past.clear()
	for e: Dictionary in d.get("list", []):
		if _sim.letter_defs.has(StringName(e["def"])):
			list.append(Letter.from_dict(e))
	for good: Variant in d.get("quay", {}):
		quay[StringName(good)] = int(d["quay"][good])
	var l: Dictionary = d.get("loading", {})
	loading = {} if l.is_empty() else {"good": StringName(l["good"]), "n": int(l["n"]), "at": int(l["at"]), "letter": int(l["letter"])}
	thanked = StringName(d.get("thanked", ""))
	guests = int(d.get("guests", 0))
	for id: Variant in d.get("past", []):
		past.append(StringName(id))
	_next_id = int(d.get("next", 1))
	_visit = int(d.get("visit", 0))
