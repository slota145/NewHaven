class_name HarbourOffice
extends RefCounted
## The harbour master's office with its board: every ship there is, where it is and when it comes or leaves. Nothing of it
## is hidden from a settlement without an office; with somebody at work there one also hears some days before who the next
## merchant from far away will be, so that there is time to put aside what they like. The harbour master also walks out to
## every big ship that has just moored, writes it into the book and then onto the board.

## The next merchant is known so long before they come.
const KNOWN := 3 * GameCalendar.MINUTES_PER_DAY
## How long a welcome at the gangway takes, how far the harbour master walks for it (m), and how long the board takes.
const WELCOME := 9
const FAR := 170
const WRITING := 12
## Ships wait so long to be written down; then it is too late for a welcome.
const PATIENCE := 14 * 60

enum What { KING, GUEST, OURS }
enum Where { COMING, HERE, AWAY }


## A line on the board. tick: when it comes, leaves or returns (-1 = not known).
class Line:
	extends RefCounted
	var what := What.OURS
	var where := Where.HERE
	var boat_id := 0
	var tick := -1


## Ships at the piers that nobody has welcomed yet (0 = the king's) and since when.
var waiting: Dictionary[int, int] = {}
## Written into the book so far.
var welcomed := 0
## Something on the board is new, but nobody has written it down; and until when somebody is busy with it.
var news := false
var writes_until := 0
var _there: Dictionary[int, bool] = {}
var _houses: Array[Building] = []
var _version := -1
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func houses() -> Array[Building]:
	if _version != _sim.buildings.version:
		_version = _sim.buildings.version
		_houses = []
		for b: Building in _sim.buildings.buildings.values():
			var def: BuildingDef = _sim.building_defs.get(b.def_id)
			if b.done and def and def.office:
				_houses.append(b)
	return _houses


func exists() -> bool:
	return not houses().is_empty()


## An office with somebody in it now.
func attended() -> bool:
	for b: Building in houses():
		if not b.paused and _sim.tavern.attended(b):
			return true
	return false


func status(b: Building) -> ProductionSystem.Status:
	b.cycle_active = false
	return ProductionSystem.Status.WORKING if _sim.logistics.working_hours() else ProductionSystem.Status.OFF_HOURS


func step() -> void:
	if _sim.tick % 5 == 2:
		_look()
	if news and _sim.tick % 5 == 3 and attended():
		news = false
		writes_until = _sim.tick + WRITING
	if _sim.tick % 30 == 7 and _sim.logistics.working_hours():
		_listen()


## Which big ships are new at the piers.
func _look() -> void:
	var now: Dictionary[int, bool] = {}
	if _sim.harbour.moored():
		now[0] = true
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		if boat.phase == Boat.Phase.MOORED and (id == _sim.fleet.guests.boat_id or _sim.fleet.trade.trades(boat) or _sim.fleet.mail.carries(boat)):
			now[id] = true
	for id: int in now:
		if not _there.has(id):
			news = true
			if exists():
				waiting[id] = _sim.tick
	for id: int in _there:
		if not now.has(id):
			news = true
			waiting.erase(id)
	for id: int in waiting.keys():
		if _sim.tick > waiting[id] + PATIENCE:
			waiting.erase(id)
	_there = now


## Skippers who pass by tell who is on the way.
func _listen() -> void:
	var guests := _sim.fleet.guests
	if guests.merchant != &"" or guests.expected != &"" or guests.next_tick == 0 or _sim.tick < guests.next_tick - KNOWN or not attended():
		return
	if guests.expect():
		news = true
		var def: MerchantDef = _sim.merchant_defs[guests.expected]
		_sim.chronicle.add(&"guest_expected", [def.display_name, def.ship_name])
		_sim.events.fleet_changed.emit()


# --- the harbour master -------------------------------------------------------------------------------------

## The next thing for the harbour master outside of the office; false = nothing.
func next(c: Citizen, work: Building, left: int) -> bool:
	if c.act == Citizen.Act.WELCOME and c.walk == null:
		for id: int in waiting.keys():
			if _sim.tavern.gangway(id) == c.cell:
				waiting.erase(id)
				welcomed += 1
				news = true
				if welcomed == 1:
					_sim.chronicle.add(&"first_welcome", [ship_name(id)])
				break
	if left < 60:
		return false
	for id: int in waiting:
		var foot := _sim.tavern.gangway(id)
		if foot < 0 or _taken(id, foot, c):
			continue
		var way := _sim.paths.route(c.cell, foot)
		if way.is_empty() or way.size() > FAR:
			continue
		_sim.routine.stay(c, Citizen.Act.WELCOME, foot, WELCOME, work.id)
		return true
	return false


func is_master(c: Citizen) -> bool:
	var work: Building = _sim.buildings.buildings.get(c.workplace_id) if c.workplace_id else null
	return work != null and work.done and _sim.building_defs[work.def_id].office


## Another harbour master is on the way there.
func _taken(_id: int, foot: int, c: Citizen) -> bool:
	for b: Building in houses():
		for o: Citizen in _sim.workforce.workers_of(b.id):
			if o != c and o.act == Citizen.Act.WELCOME and (o.cell == foot or o.walk and o.walk.cells[-1] == foot):
				return true
	return false


## Which ship somebody is welcoming now (-1 = none).
func welcomes(c: Citizen) -> int:
	if c.act == Citizen.Act.WELCOME and c.walk == null:
		for id: int in waiting:
			if _sim.tavern.gangway(id) == c.cell:
				return id
	return -1


func ship_name(id: int) -> String:
	if id == 0:
		return _sim.harbour.ship.name if _sim.harbour.ship else ""
	var boat: Boat = _sim.fleet.boats.get(id)
	return boat.name if boat else ""


# --- the board ----------------------------------------------------------------------------------------------

## All ships: first who comes, then who is here, then who is away; in each the soonest first.
func lines() -> Array[Line]:
	var out: Array[Line] = []
	var king := _sim.harbour.ship
	if king:
		match king.phase:
			Ship.Phase.ARRIVING:
				out.append(_line(What.KING, Where.COMING, 0, king.end_tick()))
			Ship.Phase.MOORED:
				out.append(_line(What.KING, Where.HERE, 0, king.leave_tick))
			_:
				out.append(_line(What.KING, Where.AWAY, 0, -1))
	elif _sim.harbour.berth():
		out.append(_line(What.KING, Where.COMING, 0, maxi(_sim.harbour.next_tick, _sim.tick)))
	var guests := _sim.fleet.guests
	if guests.boat() == null and guests.next_tick > 0:
		out.append(_line(What.GUEST, Where.COMING, 0, guests.soonest()))
	for id: int in _sim.fleet.boats:
		var boat: Boat = _sim.fleet.boats[id]
		var what := What.GUEST if id == guests.boat_id else What.OURS
		match boat.phase:
			Boat.Phase.SAIL:
				out.append(_line(what, Where.COMING, id, boat.end_tick()))
			Boat.Phase.OUT, Boat.Phase.VOYAGE, Boat.Phase.HELM, Boat.Phase.TO_YARD, Boat.Phase.HAUL:
				out.append(_line(what, Where.AWAY, id, -1))
			Boat.Phase.AWAY:
				out.append(_line(what, Where.AWAY, id, maxi(boat.back_tick, _sim.tick)))
			_:
				out.append(_line(what, Where.HERE, id, guests.leave_tick if what == What.GUEST else -1))
	out.sort_custom(func(a: Line, b: Line) -> bool:
		if a.where != b.where:
			return a.where < b.where
		if a.what != b.what and a.where != Where.COMING:
			return a.what < b.what
		if a.tick != b.tick:
			return a.tick >= 0 and (b.tick < 0 or a.tick < b.tick)
		return a.what < b.what if a.what != b.what else a.boat_id < b.boat_id)
	return out


static func _line(what: What, where: Where, boat_id: int, tick: int) -> Line:
	var l := Line.new()
	l.what = what
	l.where = where
	l.boat_id = boat_id
	l.tick = tick
	return l


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	return {"waiting": waiting.duplicate(), "welcomed": welcomed, "news": news, "writes": writes_until, "there": _there.keys()}


func from_dict(d: Dictionary) -> void:
	waiting = TavernLife._numbers(d.get("waiting", {}))
	welcomed = int(d.get("welcomed", 0))
	news = bool(d.get("news", false))
	writes_until = int(d.get("writes", 0))
	_there.clear()
	for id: Variant in d.get("there", []):
		_there[int(id)] = true
	_version = -1
