class_name Gunnery
extends RefCounted
## Guns on our own ships (assets/concepts/military/warships_v01.jpg). A brig, a galleon or a schooner that lies at a pier can be made
## a warship in the yard that builds such ships, and an ordinary ship again: it sails to the slipway, is hauled up by the capstan, gets its
## gun ports and its guns, stage by stage, and is launched like a new one. It takes less on board then. Its sailors fetch powder
## (PowderStowing). With powder alone it answers a battery that greets it; the governor may fire from the helm, also
## with balls into the free water (Cannonade). A gunboat has a single gun, too big for it, from the day it is launched.
## No harm comes from it to anybody. Nothing obliges anyone to have such a ship.

const GUN := Battery.GUN
const POWDER := Battery.POWDER
## Of the hold, what the guns and their crews leave free; what merchants pay more to a ship nobody dares to rob.
const ROOM := 0.7
const RENOWN := 1.1
## Stages of making a warship, and an ordinary ship again.
const STAGES := 4
const UNARMED_STAGES := 2
const STAGE_TEXT: Array[String] = ["maszty w dół, furty wycięte", "klapy i kolejne działa", "działa z dźwigu", "maszty, liny i malowanie"]
const UNARMED_TEXT: Array[String] = ["działa wracają na brzeg", "furty zabite deskami"]
const UNARMED_COST: Dictionary[StringName, int] = {&"planks": 6}
## A broadside, in ticks: the lids go up and the guns run out, then one bang after another on each side.
const FIRST := 3
const EACH := 1
## More guns than that on a side stand on two decks, one row above the other, and fire two by two.
const TIER := 8
const SMOKES := 26
## Hauled up the slipway: metres per tick.
const HAUL := 0.32
## Making the rope fast before that; and how many shipwrights it takes at the least.
const TIE := 12.0
const HAULERS := 2
const LAST_HOUR := 17
## The crew is called so often until all are back.
const CALL_EVERY := 5
## Ships are greeted earlier than others when they are going to answer, so that they do it before they are at the wall (ticks).
const EARLIER := 44
## A battery answers a salute in the bay from so far (m), once a day.
const HEARD := 220.0

## Broadsides fired so far, and battles on the open sea that were won or not.
var count := 0
var won := 0
var lost := 0
var _echo_day := -1
var _sim: Simulation


## The ship of the Brotherhood that we may keep.
var prize: RavenPrize
## Barrels to shoot at, while the governor is at the helm.
var practice: Practice


func _init(sim: Simulation) -> void:
	_sim = sim
	practice = Practice.new(sim)
	prize = RavenPrize.new(sim)


static func armed(boat: Boat) -> bool:
	return boat != null and boat.guns > 0


func guns_of(boat: Boat) -> int:
	return _sim.fleet.def_of(boat.kind).guns


func magazine(boat: Boat) -> int:
	return _sim.fleet.def_of(boat.kind).powder if armed(boat) else 0


func allowed() -> bool:
	return _sim.privileges.def(&"black_powder") == null or &"black_powder" in _sim.privileges.granted


# --- made a warship -----------------------------------------------------------------------------------------

## Our ships for which there are guns, when they have nothing else to do.
func suits(boat: Boat) -> bool:
	return boat != null and guns_of(boat) > 0 and not _sim.fleet.def_of(boat.kind).bow_gun and not _sim.fleet.def_of(boat.kind).prize and _sim.governor.helm.suits(boat)


## yard: only those it can haul up (null = all).
func candidates(yard: BuildingDef = null) -> Array[Boat]:
	var out: Array[Boat] = []
	for boat: Boat in _sim.fleet.boats.values():
		if suits(boat) and (yard == null or ShoreFace.builds(yard, _sim.fleet.def_of(boat.kind))):
			out.append(boat)
	return out


## The player wants a ship with guns, or without them.
func order(yard_id: int, boat_id: int, arm: bool) -> bool:
	var b: Building = _sim.buildings.buildings.get(yard_id)
	var boat: Boat = _sim.fleet.boats.get(boat_id)
	if b == null or not b.done or not (_sim.building_defs[b.def_id] as BuildingDef).slip or b.order:
		_sim.events.command_failed.emit("Pochylnia jest teraz zajęta")
		return false
	if not suits(boat) or armed(boat) == arm:
		_sim.events.command_failed.emit("Ten statek nie może teraz wejść na pochylnię")
		return false
	var def := _sim.fleet.def_of(boat.kind)
	if arm and not allowed():
		_sim.events.command_failed.emit("Najpierw przywilej „%s” z Księgi Przywilejów" % _sim.privileges.def(&"black_powder").title)
		return false
	if not ShoreFace.builds(_sim.building_defs[b.def_id], def) or ShoreFace.float_place(_sim, b.rect(), b.rotation, def.half_long) == 0:
		_sim.events.command_failed.emit("Przed tą stocznią jest za mało miejsca na głębokiej wodzie na tak długi statek")
		return false
	var o := ShipOrder.new()
	o.kind = boat.kind
	o.name = boat.name
	o.ship = boat.id
	o.arm = arm
	o.waits = true
	o.cost = (def.arms_cost if arm else UNARMED_COST).duplicate()
	b.order = o
	b.cycle_active = false
	b.work = 0
	_sim.chronicle.add(&"ship_arms" if arm else &"ship_disarms", [o.name])
	_sim.fleet._wake(b)
	_sim.fleet.refresh()
	return true


## Guns the yards still want.
func short() -> int:
	var n := 0
	for b: Building in _sim.fleet.yards():
		if b.order and b.order.last_cost.has(GUN) and not b.order.called_off:
			n += 0 if b.order.stage + (1 if b.cycle_active else 0) >= b.order.stages() else maxi(b.order.last_cost[GUN] - b.input.get(GUN, 0), 0)
		if b.order and b.order.cost.has(GUN):
			n += maxi(b.order.cost[GUN] * (b.order.stages() - b.order.stage - (1 if b.cycle_active else 0)) - b.input.get(GUN, 0), 0)
	return n


func step() -> void:
	practice.step()
	prize.step()
	for b: Building in _sim.fleet.yards():
		if b.order and b.order.refits() and b.order.waits:
			_fetch(b)
	for boat: Boat in _sim.fleet.boats.values():
		if boat.phase in [Boat.Phase.TO_YARD, Boat.Phase.HAUL] and not awaited(boat.id):
			_let_go(boat)


## A yard waits for this ship.
func awaited(boat_id: int) -> bool:
	for b: Building in _sim.fleet.yards():
		if b.order and b.order.waits and b.order.ship == boat_id:
			return true
	return false


## The yard is gone or the player has changed their mind: it goes back to a pier.
func _let_go(boat: Boat) -> void:
	if boat.phase == Boat.Phase.TO_YARD and _sim.tick < boat.end_tick():
		return
	if boat.phase == Boat.Phase.HAUL:
		# down again to where it floats
		var from := Vector3(boat.track[1], boat.track[2], boat.track[3]) / 100.0
		var here := boat.pose(_sim.tick)
		boat.track.clear()
		boat.add_key(_sim.tick, Vector2(here.x, here.y), from.z)
		boat.add_key(_sim.tick + Vector2(here.x, here.y).distance_to(Vector2(from.x, from.y)) / HAUL / 2.0 + 1.0, Vector2(from.x, from.y), from.z)
		boat.phase = Boat.Phase.SLIDE
	else:
		boat.phase = Boat.Phase.REST
	boat.out = Vector2i.ZERO
	_sim.events.fleet_changed.emit()


func _fetch(b: Building) -> void:
	var boat: Boat = _sim.fleet.boats.get(b.order.ship)
	if boat == null:
		b.order = null
		_sim.fleet.refresh()
		return
	match boat.phase:
		Boat.Phase.MOORED:
			if _sim.tick % CALL_EVERY == 0 and _hauliers(b) and _sim.fleet.voyage.may_sail() and _all_aboard(boat.id):
				_sail(b, boat)
		Boat.Phase.TO_YARD:
			if _sim.tick >= boat.end_tick() and _hauliers(b):
				_haul(b, boat)
		Boat.Phase.HAUL:
			if _sim.tick >= boat.end_tick():
				_take_in(b, boat)


## Everybody who is ashore or at work on it comes back first (all are asked).
func _all_aboard(id: int) -> bool:
	var busy := false
	for one: bool in [_sim.tavern.recall(id), _sim.market.recall(id), _sim.mending.recall(id), _sim.tarring.recall(id), _sim.fitting.recall(id), _sim.dressing.recall(id), _sim.stowing.recall(id), _sim.chores.recall(id)]:
		busy = busy or one
	return not busy and not _sim.logistics.expected(SeaTrade.place_id(id))


## Enough shipwrights are there, and will be for a while.
func _hauliers(b: Building) -> bool:
	if _sim.calendar.minute_of_day(_sim.tick) > LAST_HOUR * 60:
		return false
	var there := 0
	for c: Citizen in _sim.workforce.workers_of(b.id):
		there += 1 if c.act == Citizen.Act.WORK and c.walk == null else 0
	return there >= HAULERS


func _sail(b: Building, boat: Boat) -> void:
	var fleet := _sim.fleet
	var here := boat.pose(_sim.tick)
	var from := Vector2(here.x, here.y)
	var rest := ShoreFace.at(b, 0.0, fleet.afloat(b))
	for other: Boat in fleet.boats.values():
		var at := other.pose(_sim.tick)
		if other != boat and Vector2(at.x, at.y).distance_to(rest) < 20.0:
			return  # somebody is there
	var way := fleet.chart_for(boat).way(fleet.clear_of(boat, from, boat.out), rest, fleet.others(boat))
	if way.size() < 2:
		return
	var path := SeaChart.rounded(way)
	var time := fleet.follow(boat, fleet.leave(boat, from, path), path)
	boat.furl_tick = maxi(roundi(time) - 26, boat.set_tick + 12)
	FleetSystem._turn(boat, time, path[path.size() - 1], boat.track[-1] / 100.0, b.rotation * 90.0 + 180.0)
	boat.phase = Boat.Phase.TO_YARD
	boat.out = Vector2i.ZERO
	boat.has_place = false
	fleet.refresh()


## Up the slipway, its bow first, slowly at both ends.
func _haul(b: Building, boat: Boat) -> void:
	var from := float(_sim.fleet.afloat(b))
	var to := ShoreFace.stocks(b, _sim.fleet.def_of(boat.kind))
	var angle := b.rotation * 90.0 + 180.0
	var here := boat.pose(_sim.tick)
	boat.track.clear()
	boat.add_key(_sim.tick, Vector2(here.x, here.y), angle)
	var time := _sim.tick + TIE
	boat.add_key(time, ShoreFace.at(b, 0.0, from), angle)
	var z := from
	while z - to > 0.05:
		time += 1.0
		z = maxf(z - minf(HAUL, 0.06 + minf(from - z, z - to) * 0.08), to)
		boat.add_key(time, ShoreFace.at(b, 0.0, z), angle)
	boat.phase = Boat.Phase.HAUL
	boat.yard = b.id
	_sim.events.fleet_changed.emit()


func _take_in(b: Building, boat: Boat) -> void:
	b.order.boat = boat.to_dict()
	b.order.waits = false
	_sim.fleet.boats.erase(boat.id)
	_sim.fleet._wake(b)
	_sim.fleet.refresh()


## The ship that goes down the slipway again.
func released(o: ShipOrder) -> Boat:
	var boat := Boat.from_dict(o.boat)
	boat.track.clear()
	if o.called_off:
		return boat
	if o.arm:
		boat.guns = guns_of(boat)
		_sim.chronicle.add(&"ship_armed", [boat.name, str(boat.guns)])
	else:
		_sim.stockpile.add(GUN, boat.guns)
		_sim.stockpile.add(POWDER, boat.powder + boat.kegs)
		boat.guns = 0
		boat.powder = 0
		boat.kegs = 0
		boat.open_keg = false
	return boat


## The player does not want it any more. A ship that is still afloat stays there, one on the stocks is launched as it was.
## Half of the timber is lost, no gun is.
func call_off(b: Building) -> void:
	var o := b.order
	if o.called_off or o.launch_tick >= 0 or o.ready():
		return
	give_back(b)
	if o.waits:
		b.order = null
	else:
		o.called_off = true
	b.cycle_active = false
	b.work = 0


func give_back(b: Building) -> void:
	var o := b.order
	if o.called_off:
		return
	var begun := o.stage + (1 if b.cycle_active else 0)
	for good: StringName in o.cost:
		var used := o.cost[good] * begun
		@warning_ignore("integer_division")
		_sim.stockpile.add(good, (used if good == GUN else 0 if _sim.setup.free_building else used / 2) + b.input.get(good, 0))
		b.input.erase(good)


## The yard is torn down with a ship on it.
func on_yard_removed(b: Building) -> void:
	give_back(b)
	if b.order.waits or b.order.boat.is_empty():
		return
	var boat := Boat.from_dict(b.order.boat)
	boat.track.clear()
	boat.add_key(_sim.tick, ShoreFace.at(b, 0.0, _sim.fleet.afloat(b)), b.rotation * 90.0 + 180.0)
	boat.phase = Boat.Phase.REST
	_sim.fleet.boats[boat.id] = boat


# --- broadsides ---------------------------------------------------------------------------------------------

## Guns that fire together to one side.
static func sides(boat: Boat) -> int:
	@warning_ignore("integer_division")
	return maxi(boat.guns / 2, mini(boat.guns, 1))


## It has just one gun, and that looks ahead.
static func bow_gun(boat: Boat) -> bool:
	return boat != null and boat.guns == 1


## Where its guns fire: to both sides, or ahead.
static func ways(boat: Boat) -> Array[int]:
	return [Cannonade.AHEAD] if bow_gun(boat) else [-1, 1]


static func length(boat: Boat) -> int:
	return FIRST + EACH * row(sides(boat)) + SMOKES


## Ticks since the last broadside of a side (1 or -1; 0 = the later of both) began (-1 = long ago).
func since(boat: Boat, side := 0) -> int:
	if side == 0:
		var a := since(boat, -1)
		var b := since(boat, 1)
		return maxi(a, b) if a < 0 or b < 0 else mini(a, b)
	var tick := boat.fired[at(side)]
	return -1 if tick < 0 or _sim.tick - tick >= length(boat) else _sim.tick - tick


## The place of a side (1 or -1) in Boat.fired and Boat.shots.
static func at(side: int) -> int:
	return 1 if side > 0 else 0


## The tick of the bang of a gun, counted from the beginning; gun: from the stern to the bow, so that the smoke, which stays behind, makes one long bank.
static func bang(gun: int) -> int:
	return FIRST + EACH * (gun % TIER)


## Guns beside each other, of so many on a side.
static func row(guns: int) -> int:
	return mini(guns, TIER)


## The guns of that side are loaded (0 = of both), and there is powder. A barrel is enough for both sides once.
func ready(boat: Boat, side := 0) -> bool:
	return armed(boat) and has_powder(boat, side) and since(boat, side) < 0


func has_powder(boat: Boat, side := 0) -> bool:
	return boat.powder > 0 or side != 0 and boat.open_keg


## side: 1 = the ship's +x, -1 = the other, 0 = both; shot: with balls, where to (Cannonade.aim).
func fire(boat: Boat, side: int, shot: Array[float] = []) -> bool:
	if not ready(boat, side) or side and side not in ways(boat):
		return false
	if side == 0:
		boat.powder -= 1
	else:
		boat.powder -= 0 if boat.open_keg else 1
		boat.open_keg = not boat.open_keg
	for s: int in ways(boat):
		if side in [0, s]:
			boat.fired[at(s)] = _sim.tick
			boat.shots[at(s)] = shot.duplicate()
			practice.shot_at(boat, s)
	count += 1
	if count == 1:
		_sim.chronicle.add(&"first_bang" if bow_gun(boat) else &"first_broadside", [boat.name])
	return true


## The governor at the helm would like to hear it: both sides, or one, and with balls if nobody is in the way.
func fire_at_helm(side := 0, bearing := 0.0, distance := 0.0) -> void:
	var boat := _sim.governor.helm.boat()
	if boat == null or not _sim.governor.helm.afloat():
		return
	var pose := boat.pose(_sim.tick)
	var shot: Array[float] = []
	if side and distance > 0.0:
		shot = Cannonade.aim(Vector2(pose.x, pose.y), pose.z, side, bearing, distance)
		if not Cannonade.clear(_sim, shot, sides(boat), side, boat.id):
			shot = []
	if not fire(boat, side, shot) or not shot.is_empty():
		return
	var day := _sim.calendar.day(_sim.tick)
	if day != _echo_day and _sim.battery.echo(Vector2(pose.x, pose.y), HEARD):
		_echo_day = day


# --- the open sea -------------------------------------------------------------------------------------------

## Out there, where a sail of the Raven Brotherhood has been seen (SeaBattle). It takes a barrel; the king lends the rest.
func may_go_out(boat: Boat) -> bool:
	return armed(boat) and boat.id == _sim.governor.helm.aboard and _sim.governor.helm.afloat() and boat.powder > 0 and not _sim.weather.rough()


## Warships that could sail along with the governor's, those in the best state first.
func mates() -> Array[Boat]:
	var out: Array[Boat] = []
	for b: Boat in _sim.fleet.boats.values():
		if armed(b) and not b.visitor and not b.corsair and b.id != _sim.governor.helm.aboard and b.phase == Boat.Phase.MOORED and b.powder > 0 and not awaited(b.id):
			out.append(b)
	out.sort_custom(func(a: Boat, b: Boat) -> bool:
		var x := HullMending.holes(a) + (6 if a.mast_down else 0)
		var y := HullMending.holes(b) + (6 if b.mast_down else 0)
		return x < y if x != y else a.id < b.id)
	return out


## The ship is in the bay again, with all its holes (HullMending). The king's gold is in its hold, if there is any.
## hurt: [holes of the -x side, of the +x side, balls through the sails, whether the mast has lost its top].
## with: the same of the ships that sailed along (their number -> hurt); these lie at their piers again.
func back_from_sea(ended: SeaBattle.State, commission := &"", hurt: Array = [], with: Dictionary[int, Array] = {}, cabins := 0) -> void:
	var boat := _sim.governor.helm.boat()
	if not armed(boat):
		return
	_was_there(boat, hurt)
	for id: int in with:
		var other: Boat = _sim.fleet.boats.get(id)
		if armed(other):
			_was_there(other, with[id])
	var one := _sim.commissions.def(commission)
	if one and ended != SeaBattle.State.FIGHT:
		_sim.commissions.finish(commission, ended == SeaBattle.State.WON)
	if ended == SeaBattle.State.WON:
		won += 1
		if one and one.level == Commissions.LEVELS and prize.boat_id == 0 and not prize.name:
			prize.name = one.ships[0]
			_sim.chronicle.add(&"prize_won", [prize.name])
		if one:
			_sim.governor.helm.bring(Letters.GOLD, Commissions.gold_of(one, with.size()) + clampi(cabins, 0, Commissions.ships_of(one, with.size()).size()) * Commissions.CABIN)
		_sim.chronicle.add(&"first_raven" if won == 1 else &"raven_beaten", [boat.name])
	elif ended == SeaBattle.State.LOST:
		lost += 1
		_sim.chronicle.add(&"king_thanks", [boat.name])
	_sim.events.fleet_changed.emit()


func _was_there(boat: Boat, hurt: Array) -> void:
	_sim.mending.recall(boat.id)
	boat.powder = maxi(boat.powder - 1, 0)
	if hurt.is_empty():
		return
	boat.holes = [hurt[0].duplicate(), hurt[1].duplicate()]
	boat.torn = hurt[2]
	boat.mast_down = hurt[3]


## The side of the ship that looks at a place.
func side_to(boat: Boat, at: Vector2) -> int:
	if bow_gun(boat):
		return Cannonade.AHEAD
	var pose := boat.pose(_sim.tick)
	return 1 if Vector2(cos(pose.z), -sin(pose.z)).dot(at - Vector2(pose.x, pose.y)) > 0.0 else -1


func to_dict() -> Dictionary:
	return {"n": count, "echo": _echo_day, "practice": practice.to_dict(), "sea": [won, lost], "prize": prize.to_dict()}


func from_dict(d: Dictionary) -> void:
	count = int(d.get("n", 0))
	_echo_day = int(d.get("echo", -1))
	practice.from_dict(d.get("practice", {}))
	prize.from_dict(d.get("prize", {}))
	var sea: Array = d.get("sea", [0, 0])
	won = int(sea[0])
	lost = int(sea[1])
