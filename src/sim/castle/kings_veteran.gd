class_name KingsVeteran
extends RefCounted
## An old soldier the king sends for gold and a padded coat, once: they come with the next ship, live in the castle and stay.
## They belong to no family and take no house; they eat with the garrison and sleep in the king's bed (the king need not know).
## They are no soldier of the garrison, only the one who teaches it: whoever practises while they look on learns twice as fast.

const COSTS: Dictionary[StringName, int] = {&"gold": 20, GearSystem.GAMBESON: 1}
const TIMES := 2
## The hours of teaching, before and after the meal, and those of sleep.
const LESSONS: Array[Vector2i] = [Vector2i(8 * 60, 11 * 60 + 15), Vector2i(13 * 60 + 30, 16 * 60 + 40)]
const UP := 6 * 60 + 20
const TO_BED := 21 * 60 + 40
const OLDER_DAYS := 4

## Paid for, and not here yet; since when.
var coming := false
var asked := -1
## The person (0 = none).
var id := 0
## Knows the way to the castle by now.
var settled := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func here() -> Citizen:
	return _sim.population.citizens.get(id) if id else null


func is_one(c: Citizen) -> bool:
	return id != 0 and c.id == id


## Why the king sends nobody ("" = he would).
func why_not() -> String:
	if id:
		return "Jeden weteran wystarczy. Dwóch kłóciłoby się, czyja bitwa była większa"
	if coming:
		return "Weteran już pakuje kufer. Przypłynie najbliższym statkiem króla"
	if _sim.garrison.keeps().is_empty():
		return "Najpierw zbuduj donżon: weteran musi gdzieś postawić kufer"
	if _sim.harbour.ship == null and _sim.harbour.berth() == null:
		return "Weteran przypływa statkiem króla. Potrzebny jest pomost z głęboką wodą"
	for good: StringName in COSTS:
		if not _sim.setup.free_building and _sim.stockpile.amount(good) < COSTS[good]:
			return "Król prosi o %d złota i jedną przeszywanicę od naszego krawca" % COSTS[&"gold"]
	return ""


func invite() -> bool:
	var why := why_not()
	if why != "":
		_sim.events.command_failed.emit(why)
		return false
	if not _sim.setup.free_building:
		_sim.stockpile.take_all(COSTS)
	coming = true
	asked = _sim.tick
	_sim.harbour.hurry()
	return true


## A ship of the king has put out its plank. One that lay here already when the letter was written brings nobody.
func lands(cell: int, moored: int) -> void:
	if not coming or moored < asked:
		return
	coming = false
	settled = false
	var c := _sim.population.add_guest(OLDER_DAYS, cell)
	id = c.id
	_sim.chronicle.add(&"veteran_landed_f" if c.female else &"veteran_landed_m", [c.given_name])
	_sim.workforce.mark_changed()


func home_cell() -> int:
	var keeps := _sim.garrison.keeps()
	return _sim.routine.door_cell(keeps[0]) if not keeps.is_empty() else _sim.routine.campfire


## What they do next. False = nothing, they go for a walk.
func next(c: Citizen, minute: int) -> bool:
	if not settled:
		settled = true
		_sim.chronicle.add(&"veteran_home_f" if c.female else &"veteran_home_m", [c.given_name])
	var g := _sim.garrison
	var busy := g._busy()
	if minute >= TO_BED or minute < UP:
		return g._take(c, Garrison.Does.ROYAL, busy, posmod(UP - minute, GameCalendar.MINUTES_PER_DAY))
	for l: Vector2i in LESSONS:
		if minute >= l.x and minute < l.y and not g.soldiers.is_empty() and g._take(c, Garrison.Does.TEACH, busy, l.y - minute):
			return true
	if minute >= Garrison.NOON.x and minute < Garrison.NOON.y and not g.fed_today(c.id) and g._take(c, Garrison.Does.DINNER, busy, Garrison.NOON.y + 60 - minute):
		return true
	if minute >= Garrison.EVENING.x:
		return g.by_the_fire(c, minute)
	var dice := absi(hash(Vector2i(c.id, _sim.tick)))
	var order: Array[int] = [Garrison.Does.MAP, Garrison.Does.TERRACE, Garrison.Does.NAP]
	if minute >= Garrison.NOON.x and minute < Garrison.NOON.y:
		order = [Garrison.Does.SOUP]
	for i: int in order.size():
		if g._take(c, order[(i + dice) % order.size()], busy, 90):
			return true
	return false


## They stand there and look on.
func teaches(yard: int) -> bool:
	var p: Garrison.Post = _sim.garrison.posts.get(id) if id else null
	if p == null or p.does != Garrison.Does.TEACH or p.came < 0:
		return false
	var s: Garrison.Spot = _sim.garrison.spots().get(p.key)
	return s != null and s.building == yard and _sim.tick >= p.came + _sim.garrison.travel(s)


static func title(female: bool) -> String:
	return "weteranka króla" if female else "weteran króla"


func to_array() -> Array:
	return [1 if coming else 0, id, 1 if settled else 0, asked]


func from_array(a: Array) -> void:
	coming = a.size() > 2 and int(a[0]) == 1
	id = int(a[1]) if a.size() > 2 else 0
	settled = a.size() > 2 and int(a[2]) == 1
	asked = int(a[3]) if a.size() > 3 else -1
