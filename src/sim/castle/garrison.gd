class_name Garrison
extends RefCounted
## The people who live in the castle. Whoever joins stays a settler with a name, a home and a family: they sleep at home, and
## when the player lets them go they return to their old work. There is no limit; only the clothes and the arms have to be
## made first (GearSystem). What there is to do is offered by the castle itself: walls, towers, gates, the courtyard and the
## keep; people choose by the time of the day, what they wear, and what they did last. Nothing bad happens without them.
## Settlers who have the evening off may sit down at the campfire or in the chapel too, and get what is left of the thick soup.

enum Does { ENLIST, GUARD, TOP, PATROL, GATE, TERRACE, DUMMY, BOW, SPAR, PUSHUPS, SHARPEN, POLISH, WELL, SOUP, CARDS, FIRE, NAP, MAP, DRUM, DINNER, BUNK, BOOTS, WASH, PEW, BELL, TORCH, RELIEF, FLETCH, TEND, TEACH, ROYAL, POST, GRIND, DENTS, MIRROR, SHAFT, BALLS, HANG, UNPEG, DRILL }

const KEEP := &"castle_keep"
const WELL := &"castle_well"
const TABLE := &"long_table"
const YARD := &"training_yard"
const FIRE := &"campfire"
const BARRACKS := &"castle_barracks"
const KITCHEN := &"castle_kitchen"
const CHAPEL := &"castle_chapel"
const ARMOURY := &"castle_armoury"
## Made in the kitchen, and only eaten there.
const THICK := &"soup"
## What each building offers: [what, for how many].
const OFFERS: Dictionary[StringName, Array] = {
	KEEP: [[Does.DRUM, 1], [Does.TERRACE, 2], [Does.MAP, 2], [Does.POLISH, 1], [Does.NAP, 1], [Does.ROYAL, 1]],
	WELL: [[Does.WELL, 1]],
	TABLE: [[Does.SOUP, 8], [Does.CARDS, 4]],
	YARD: [[Does.DUMMY, 2], [Does.BOW, 2], [Does.SPAR, 2], [Does.PUSHUPS, 1], [Does.SHARPEN, 1], [Does.FLETCH, 1], [Does.TEACH, 1]],
	FIRE: [[Does.FIRE, 5]],
	BARRACKS: [[Does.BUNK, 8], [Does.BOOTS, 2], [Does.WASH, 1]],
	KITCHEN: [[Does.DINNER, 8]],
	CHAPEL: [[Does.PEW, 12], [Does.BELL, 1]],
	ARMOURY: [[Does.GRIND, 1], [Does.DENTS, 1], [Does.MIRROR, 2], [Does.SHAFT, 1], [Does.BALLS, 1]]}
## Ticks somebody stays at it, and how many more at most.
const LASTS: Dictionary[int, Vector2i] = {Does.ENLIST: Vector2i(14, 1), Does.GUARD: Vector2i(75, 50), Does.TOP: Vector2i(60, 40), Does.PATROL: Vector2i(12, 8), Does.GATE: Vector2i(80, 40), Does.TERRACE: Vector2i(60, 40),
	Does.DUMMY: Vector2i(36, 24), Does.BOW: Vector2i(40, 24), Does.SPAR: Vector2i(40, 16), Does.PUSHUPS: Vector2i(20, 10), Does.SHARPEN: Vector2i(30, 15), Does.POLISH: Vector2i(30, 20),
	Does.WELL: Vector2i(18, 6), Does.SOUP: Vector2i(34, 12), Does.CARDS: Vector2i(50, 30), Does.FIRE: Vector2i(50, 60), Does.NAP: Vector2i(40, 30), Does.MAP: Vector2i(40, 30), Does.DRUM: Vector2i(60, 30),
	Does.DINNER: Vector2i(30, 12), Does.BUNK: Vector2i(60, 30), Does.BOOTS: Vector2i(35, 20), Does.WASH: Vector2i(40, 15), Does.PEW: Vector2i(45, 40), Does.BELL: Vector2i(22, 6), Does.TORCH: Vector2i(2, 1), Does.RELIEF: Vector2i(60, 1),
	Does.FLETCH: Vector2i(44, 24), Does.TEND: Vector2i(40, 20), Does.TEACH: Vector2i(90, 50), Does.ROYAL: Vector2i(60, 30), Does.POST: Vector2i(110, 50),
	Does.GRIND: Vector2i(40, 20), Does.DENTS: Vector2i(36, 18), Does.MIRROR: Vector2i(50, 24), Does.SHAFT: Vector2i(40, 20), Does.BALLS: Vector2i(40, 20), Does.HANG: Vector2i(60, 1), Does.UNPEG: Vector2i(60, 1), Does.DRILL: Vector2i(60, 1)}
## Ticks from the door of a building to the place, where it is more than a step.
const WAY_IN: Dictionary[int, int] = {Does.TERRACE: 72, Does.MAP: 34, Does.SOUP: 28, Does.CARDS: 28, Does.DRUM: 16, Does.DUMMY: 26, Does.BOW: 22, Does.SPAR: 20, Does.PUSHUPS: 18, Does.SHARPEN: 22, Does.WELL: 9, Does.POLISH: 12,
	Does.DINNER: 34, Does.BUNK: 30, Does.BOOTS: 24, Does.WASH: 20, Does.PEW: 26, Does.BELL: 12, Does.FLETCH: 24, Does.TEACH: 18, Does.ROYAL: 76,
	Does.GRIND: 16, Does.DENTS: 22, Does.MIRROR: 14, Does.SHAFT: 28, Does.BALLS: 20}
const STEP_IN := 16
## How gladly each is done: by day with arms, by day without them, at night.
const LIKES: Dictionary[int, Vector3] = {Does.GUARD: Vector3(5, 0.7, 5), Does.TOP: Vector3(3, 0.4, 3), Does.PATROL: Vector3(3.5, 0.5, 6), Does.GATE: Vector3(5, 0.4, 5), Does.TERRACE: Vector3(2.5, 0.3, 3),
	Does.DUMMY: Vector3(2, 5, 0), Does.BOW: Vector3(2, 2, 0), Does.SPAR: Vector3(2.5, 3, 0), Does.PUSHUPS: Vector3(0.8, 3, 0), Does.SHARPEN: Vector3(1.5, 0.7, 0), Does.POLISH: Vector3(1.3, 1, 0),
	Does.WELL: Vector3(1, 2, 0), Does.CARDS: Vector3(1, 1, 0), Does.NAP: Vector3(0.6, 0.6, 0.3), Does.FIRE: Vector3(0, 0, 2), Does.MAP: Vector3(0.5, 0, 0.3),
	Does.BOOTS: Vector3(1, 1.5, 0.5), Does.WASH: Vector3(0.9, 1.3, 0), Does.FLETCH: Vector3(1, 0, 0), Does.TEND: Vector3(1.6, 0, 0),
	Does.GRIND: Vector3(1.7, 0.6, 0), Does.DENTS: Vector3(1.6, 0.6, 0), Does.MIRROR: Vector3(2, 1.2, 0), Does.SHAFT: Vector3(1.2, 1.2, 0), Does.BALLS: Vector3(1, 1, 0)}
const TRAINS: Array[int] = [Does.DUMMY, Does.BOW, Does.SPAR, Does.PUSHUPS, Does.DRILL]
## Looking after what they carry: who has done it today or yesterday learns a quarter faster.
const CARES: Array[int] = [Does.GRIND, Does.DENTS, Does.MIRROR, Does.SHAFT, Does.BALLS]
## Not in the rain.
const DRY: Array[int] = [Does.BOW, Does.SPAR, Does.PUSHUPS, Does.SOUP, Does.CARDS, Does.FIRE, Does.NAP, Does.SHARPEN, Does.POLISH, Does.WASH, Does.DINNER, Does.FLETCH, Does.TEND, Does.TEACH, Does.GRIND, Does.MIRROR, Does.HANG, Does.DRILL]
## The keys of the places the player has chosen: this minus the id of each. Nobody chooses a place by themselves closer to one.
const PLACES := -140000000
const ASIDE := 4.0
## Metres between two guards on a wall, of a round along it, and how many posts there are at most.
const APART := 14.0
const ROUND := 44
const MOST_POSTS := 24
## Soup is ready between these minutes of the day; the campfire burns for everybody from then on.
const NOON := Vector2i(11 * 60 + 20, 13 * 60 + 40)
const EVENING := Vector2i(18 * 60, 22 * 60 + 30)
## From then on neighbours get soup too, until the kettle is washed.
const LEFTOVERS := Vector2i(12 * 60 + 40, 19 * 60)
## The bell rings when it is noon and when the evening begins, if somebody comes to ring it within so many minutes.
const BELLS: Array[int] = [12 * 60, 18 * 60]
const RINGS_WITHIN := 50
## Those who watch at night come from then on.
const DUSK := 16 * 60
## Whoever is out with the pole at the end of their work finishes the round.
const OVERTIME := 180
## The candles in the chapel burn down at that time.
const CANDLES := 21 * 60 + 30
## Ticks between two people who come forward, and the hours they do.
const EACH := 14
const CALLS := Vector2i(7 * 60, 18 * 60)
const MOST := 200
## With so many who carry arms the most practised one leads.
const SERGEANT_FROM := 4
## Ticks of practice after which somebody is no beginner any more.
const SKILLED := 400


class Soldier:
	extends RefCounted
	var gambeson := false
	var arms := false
	var practice := 0
	## Where they worked before.
	var before := 0
	var since := 0
	## The day of the last soup.
	var ate := -1
	var last := -1
	## What they lean to (SoldierCrafts.Craft, -1 = nobody has asked yet), what they have become, and their ticks at each.
	var bent := -1
	var craft := 0
	var bow := 0
	var gun := 0
	## The day of the last SoldierCrafts.chore.
	var chore := -1
	## The day they last looked after their things in the armoury.
	var cared := -2

	func ready() -> bool:
		return gambeson and arms


## A place where something can be done.
class Spot:
	extends RefCounted
	var key := 0
	var does := Does.GUARD
	## The building, and the number of the place there (0 = on the walls or at a gate).
	var building := 0
	var index := 0
	## The engine there.
	var engine := 0
	var foot := -1
	## On the walls and at gates: where, how high (m), and where one looks.
	var at := Vector2.ZERO
	var height := 0.0
	var out := Vector2.ZERO
	var way: CastleWay
	var looked := false
	## A round along torches: [metre of the way, number of the torch], in this order.
	var marks: Array[Vector2] = []
	## The nearest way down from the last of them.
	var home: CastleWay


## Somebody on the way to a spot, there, or on the way back.
class Post:
	extends RefCounted
	var key := 0
	var does := Does.GUARD
	var lasts := 0
	## Ticks they came to the beginning of the way, and will be back there (-1 = not yet).
	var came := -1
	var ends := -1


## How many the player would like to have.
var wanted := 0
var soldiers: Dictionary[int, Soldier] = {}
## Those who have been here before: clothes, arms and practice wait at home in the chest.
var rested: Dictionary[int, Soldier] = {}
## On their way to the keep to join.
var volunteers: Dictionary[int, int] = {}
var posts: Dictionary[int, Post] = {}
var _spots: Dictionary[int, Spot] = {}
var _spots_key := 0
var torches: CastleTorches
var relief: GuardRelief
var drill: GuardDrill
var laundry: CastleLaundry
var veteran: KingsVeteran
var places: GuardPlaces
var _rounds_day := -1
var _next_call := 0
var _sergeant := 0
## The tick of everybody's last bowl of thick soup, and the last ringing (day * 2, one more for the evening).
var fed: Dictionary[int, int] = {}
var rung := -1
## One of our ships has come back from far away: the bell tells everybody.
var greets := false
var _out := 0
var _keeps: Array[Building] = []
var _keeps_version := -1
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	torches = CastleTorches.new(sim)
	relief = GuardRelief.new(sim)
	drill = GuardDrill.new(sim)
	laundry = CastleLaundry.new(sim)
	veteran = KingsVeteran.new(sim)
	places = GuardPlaces.new(sim)


## Belongs to the castle: a soldier, or the veteran of the king.
func has(c: Citizen) -> bool:
	return soldiers.has(c.id) or veteran.is_one(c)


func keeps() -> Array[Building]:
	if _keeps_version != _sim.buildings.version:
		_keeps_version = _sim.buildings.version
		_keeps = []
		for b: Building in _sim.buildings.buildings.values():
			if b.done and b.def_id == KEEP:
				_keeps.append(b)
	return _keeps


## They have looked after their things lately.
func cares(s: Soldier) -> bool:
	return s.cared >= _sim.calendar.day(_sim.tick) - 1


## There is a shed for arms: more of them are kept ready.
func has_armoury() -> bool:
	return _sim.buildings.buildings.values().any(func(b: Building) -> bool: return b.done and b.def_id == ARMOURY)


## Somebody is doing this there now, or is just coming in.
func has_at(building: int, does: int) -> bool:
	for p: Post in posts.values():
		if p.does == does and p.came >= 0 and spots().has(p.key) and spots()[p.key].building == building:
			return true
	return false


## Spears and helmets that are in the racks now: the spare ones, and those of everybody who is off duty.
func in_racks() -> int:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var n := _sim.stockpile.amount(GearSystem.ARMS)
	for id: int in soldiers:
		var c: Citizen = _sim.population.citizens.get(id)
		n += 1 if c and soldiers[id].arms and not on_duty(c, minute) else 0
	return n


## With clothes and arms.
func armed() -> int:
	var n := 0
	for s: Soldier in soldiers.values():
		n += 1 if s.ready() else 0
	return n


## 0 = a beginner, 1 = with a helmet only, 2 = with a padded coat only, 3 = a soldier, 4 = the one who leads,
## 5 = an archer, 6 = a gunner, 7 = the veteran of the king.
func rank_of(c: Citizen) -> int:
	var s: Soldier = soldiers.get(c.id)
	if s == null:
		return 7 if veteran.is_one(c) else -1
	return (4 if is_sergeant(c) else 4 + s.craft if s.craft else 3) if s.ready() else 2 if s.gambeson else 1 if s.arms else 0


## What they are called, by rank_of().
static func title(rank: int, female: bool) -> String:
	if rank == 4:
		return "sierżantka zamku" if female else "sierżant zamku"
	if rank == 7:
		return KingsVeteran.title(female)
	if rank == 6:
		return "kanonierka zamku" if female else "kanonier zamku"
	if rank == 5:
		return "łuczniczka" if female else "łucznik"
	if rank == 3:
		return "żołnierka" if female else "żołnierz"
	return "rekrutka" if female else "rekrut"


func is_sergeant(c: Citizen) -> bool:
	return c.id == _sergeant


## Who has the time to see to an engine now.
func at_hand() -> int:
	var n := 0
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for id: int in soldiers:
		var c: Citizen = _sim.population.citizens.get(id)
		if c and not posts.has(id) and on_duty(c, minute):
			n += 1
	return n


# --- joining and leaving ------------------------------------------------------------------------------------

func call_for(n: int) -> void:
	wanted = clampi(n, 0, MOST)
	_let_go()


func _let_go() -> void:
	for id: int in volunteers.keys():
		if soldiers.size() + volunteers.size() > wanted:
			volunteers.erase(id)
	var all := soldiers.keys()
	while soldiers.size() > wanted:
		dismiss(all.pop_back())


## Back to the old work; the clothes stay with them.
func dismiss(id: int) -> void:
	var s: Soldier = soldiers.get(id)
	if s == null:
		return
	soldiers.erase(id)
	rested[id] = s
	_recall(id)
	var c: Citizen = _sim.population.citizens.get(id)
	if c:
		if _sim.buildings.buildings.has(s.before):
			c.workplace_id = s.before
		_sim.routine.replan(c)
	_sim.workforce.mark_changed()
	_find_sergeant()


## Comes down as soon as possible.
func _recall(id: int) -> void:
	var p: Post = posts.get(id)
	if p and p.came < 0:
		posts.erase(id)
	elif p:
		var spot: Spot = spots().get(p.key)
		var back := mini(_sim.tick - p.came, travel(spot) if spot else 0)
		if p.does == Does.TORCH and spot:
			back = mini(ceili(on_round(spot, _sim.tick - p.came).x / CastleTorches.BRISK), back)
		p.ends = mini(p.ends, _sim.tick + back)


## Another one comes forward by themselves: first those who have been here, then whoever has no work.
func _call() -> void:
	if soldiers.size() + volunteers.size() >= wanted or keeps().is_empty() or _sim.tick < _next_call:
		return
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute < CALLS.x or minute >= CALLS.y:
		return
	_next_call = _sim.tick + EACH
	var best: Citizen = null
	var best_score := INF
	for c: Citizen in _sim.population.citizens.values():
		if c.stage != Citizen.Stage.ADULT or soldiers.has(c.id) or volunteers.has(c.id) or posts.has(c.id) or c.walk or not _sim.explorers._idle(c) or _sim.explorers.party_of(c):
			continue
		if _sim.engines.jobs.has(c.id) or _sim.moats.jobs.has(c.id) or _sim.forestry.jobs.has(c.id) or _sim.watch.house_of(c):
			continue
		var score := (0.0 if rested.has(c.id) else 10.0) + (0.0 if c.workplace_id == 0 else 100.0) + absi(hash(Vector2i(c.id, wanted))) % 100 * 0.05
		if score < best_score:
			best = c
			best_score = score
	if best:
		volunteers[best.id] = _sim.tick
		_sim.routine.replan(best)


func _enlist(c: Citizen) -> void:
	volunteers.erase(c.id)
	if soldiers.size() >= wanted:
		return
	var s: Soldier = rested.get(c.id, Soldier.new())
	rested.erase(c.id)
	s.before = c.workplace_id
	s.since = _sim.tick
	if s.bent < 0:
		s.bent = SoldierCrafts.bent_for(soldiers)
	soldiers[c.id] = s
	c.workplace_id = 0
	_sim.workforce.mark_changed()
	_once(StringName("first_recruit" + ("_f" if c.female else "_m")), [c.given_name])
	if soldiers.size() == 12:
		_once(&"garrison_grown")


## Somebody has put on what they came for.
func dressed(c: Citizen, good: StringName) -> void:
	var s := soldiers[c.id]
	s.gambeson = s.gambeson or good == GearSystem.GAMBESON
	s.arms = s.arms or good == GearSystem.ARMS
	if s.ready():
		_once(StringName("first_soldier" + ("_f" if c.female else "_m")), [c.given_name])
		_find_sergeant()


func _find_sergeant() -> void:
	_sergeant = 0
	if armed() < SERGEANT_FROM:
		return
	var best := -1
	for id: int in soldiers:
		if soldiers[id].ready() and soldiers[id].practice > best:
			best = soldiers[id].practice
			_sergeant = id
	var c: Citizen = _sim.population.citizens.get(_sergeant)
	if c and best > 0:
		_once(&"first_sergeant_f" if c.female else &"first_sergeant_m", [c.given_name])


# --- when ---------------------------------------------------------------------------------------------------

func _rank(c: Citizen) -> int:
	return soldiers.keys().find(c.id)


## One in three keeps watch at night, in turns, when there are three at all.
static func has_night(rank: int, n: int, day: int) -> bool:
	return n > 2 and posmod(rank + day, 3) == 0


func _shift(rank: int, n: int, day: int) -> Vector2i:
	if has_night(rank, n, day):
		return Vector2i(DUSK, NightWatch.DAWN)
	return Vector2i(NightWatch.LATE if has_night(rank, n, day - 1) else _sim.balance.work_start_minute, _sim.balance.work_end_minute + 20)


## The shift of now or the next one of today, as NightWatch.duty.
func duty(c: Citizen, minute: int) -> Vector2i:
	var rank := _rank(c)
	var day := _sim.calendar.day(_sim.tick)
	var before := _shift(rank, soldiers.size(), day - 1) - Vector2i.ONE * GameCalendar.MINUTES_PER_DAY
	return before if minute < before.y else _shift(rank, soldiers.size(), day)


func on_duty(c: Citizen, minute: int) -> bool:
	var d := duty(c, minute)
	return minute >= d.x and minute < d.y


## No evening out for who has the night before them.
func at_night(c: Citizen) -> bool:
	if not soldiers.has(c.id):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var d := duty(c, minute)
	return d.y > 24 * 60 and minute >= d.x - 60 or d.x < 0


func sleeps_in(c: Citizen) -> bool:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	return minute < NightWatch.UP and has_night(_rank(c), soldiers.size(), _sim.calendar.day(_sim.tick) - 1)


# --- what there is to do ------------------------------------------------------------------------------------

func spots() -> Dictionary[int, Spot]:
	var key := hash([_sim.walls.version, _sim.engines.version, _sim.roads.version, _sim.buildings.version, _sim.moats.version, relief.version, places.version])
	if key != _spots_key:
		_spots_key = key
		_look_around()
		# who is up there already keeps their way
		for p: Post in posts.values():
			if _spots.has(p.key):
				_reached(_spots[p.key])
	return _spots


func _look_around() -> void:
	_spots.clear()
	_rounds_day = -1
	for b: Building in _sim.buildings.buildings.values():
		if not b.done or not OFFERS.has(b.def_id):
			continue
		for offer: Array in OFFERS[b.def_id]:
			for i: int in int(offer[1]):
				var s := Spot.new()
				s.does = offer[0]
				s.building = b.id
				s.index = i
				s.foot = _sim.routine.door_cell(b)
				s.looked = true
				_add(s, b.id * 1000 + int(offer[0]) * 20 + i)
	var closed := _sim.walls.ring_mark() != 0
	var outwards := func(cell: int) -> Vector2i: return _outwards(cell, closed)
	if keeps().is_empty():
		torches.look_around([], outwards)
		laundry.lines.clear()
		return
	for p: GuardPlaces.Place in places.list.values():
		var s := places.spot(p)
		if s:
			_add(s, PLACES - p.id)
	var taken: Array[Vector2] = []
	var gates: Dictionary[int, bool] = {}
	for t: CastleTower in _sim.walls.towers.list.values():
		if t.is_gate():
			if not gates.has(t.group if t.group else -t.id):
				gates[t.group if t.group else -t.id] = true
				_at_gate(t)
		elif not t.solid() and t.top == CastleTower.Top.BATTLEMENTS:
			_on_top(t, taken)
	for cell: int in _sim.walls.cells:
		if taken.size() >= MOST_POSTS:
			break
		if not _sim.walls.cells[cell] in [WallSystem.Kind.LOW, WallSystem.Kind.HIGH] or not _sim.walls.has_walkway(cell):
			continue
		var out := _outwards(cell, closed)
		if out == Vector2i.ZERO:
			continue
		var at := Walk.centre(cell, _sim.region.size)
		if taken.any(func(o: Vector2) -> bool: return o.distance_to(at) < APART) or _sim.engines.near(at, 1.8) or places.near(at, ASIDE):
			continue
		taken.append(at)
		for what: int in [Does.GUARD, Does.PATROL]:
			if what == Does.PATROL and taken.size() % 2 == 0:
				continue
			var s := Spot.new()
			s.does = what as Does
			s.at = at
			s.height = _sim.walls.tops[cell] / 100.0
			s.out = out
			if what == Does.PATROL:
				# behind the back of whoever stands on guard there
				var inner := _sim.walls._next(cell, -out)
				if inner < 0 or not _sim.walls.has_walkway(inner) or absi(_sim.walls.tops[inner] - _sim.walls.tops[cell]) > 30:
					continue
				s.at = Walk.centre(inner, _sim.region.size)
			_add(s, -(cell * 4 + 1 + (1 if what == Does.PATROL else 0)))
	for p: GuardPlaces.Place in places.list.values():
		taken.append(p.at)
	torches.look_around(taken, outwards)
	_on_parade()
	laundry.look_around()
	laundry.add_spots(_add)
	_at_engines()
	if posts.values().any(func(p: Post) -> bool: return p.does == Does.TORCH):
		_plan_rounds()


## Beside every gun and engine that is ready: somebody cleans and greases it.
func _at_engines() -> void:
	for e: CastleEngine in _sim.engines.list.values():
		if e.phase != CastleEngine.Phase.READY:
			continue
		var s := Spot.new()
		s.does = Does.TEND
		s.engine = e.id
		s.at = e.at()
		s.height = e.height()
		s.out = e.way()
		_add(s, -130000000 - e.id)


## It waits for somebody with a rag: nobody works there, and nobody has been there today.
func _untended(s: Spot) -> bool:
	var e: CastleEngine = _sim.engines.list.get(s.engine)
	return e != null and e.work == null and _sim.engines.manned != e.id and e.tended != _sim.calendar.day(_sim.tick)


## Somebody is there with the rag just now.
func tends(engine: int) -> bool:
	for p: Post in posts.values():
		var s: Spot = spots().get(p.key) if p.does == Does.TEND else null
		if s and s.engine == engine:
			return true
	return false


## The player wants the engine now: whoever cleans it makes room.
func clears(engine: int) -> void:
	for id: int in posts.keys():
		var s: Spot = spots().get(posts[id].key) if posts[id].does == Does.TEND else null
		if s and s.engine == engine:
			_recall(id)


## Those who have been at a drill up there have learnt something.
func drilled(crew: Array[int]) -> void:
	var shown := with_gunner(crew)
	for id: int in crew:
		var s: Soldier = soldiers.get(id)
		if s == null:
			continue
		s.practice += SoldierCrafts.DRILL
		if SoldierCrafts.learns(s, SoldierCrafts.Craft.GUNNER, SoldierCrafts.DRILL * (SoldierCrafts.SHOWN if shown and s.craft != SoldierCrafts.Craft.GUNNER else 1)):
			_master(id, &"first_gunner")


func with_gunner(crew: Array[int]) -> bool:
	return crew.any(func(id: int) -> bool: return soldiers.has(id) and soldiers[id].craft == SoldierCrafts.Craft.GUNNER)


func _master(id: int, kind: StringName) -> void:
	var c: Citizen = _sim.population.citizens.get(id)
	if c:
		_once(StringName(String(kind) + ("_f" if c.female else "_m")), [c.given_name])


## Leaves the last place in the crew to somebody who leans to guns, as long as the drill has only just been called.
func yields(c: Citizen, w: CastleEngine.Work, need: int) -> bool:
	if _leans(c.id) or w.crew.size() < need - 1 or _sim.tick - w.since >= SoldierCrafts.FIRST or w.crew.any(_leans):
		return false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for id: int in soldiers:
		var o: Citizen = _sim.population.citizens.get(id)
		if o and _leans(id) and not _sim.engines.jobs.has(id) and on_duty(o, minute):
			return true
	return false


func _leans(id: int) -> bool:
	return soldiers.has(id) and soldiers[id].bent == SoldierCrafts.Craft.GUNNER


## A drill begins: those who lean to guns leave what they are at (not the kettle and not the drum) and go up.
func calls_gunners(need: int) -> void:
	for id: int in soldiers:
		if need > 0 and _leans(id) and not _sim.engines.jobs.has(id):
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or not on_duty(c, _sim.calendar.minute_of_day(_sim.tick)):
				continue
			if posts.has(id) and not posts[id].does in [Does.DINNER, Does.SOUP, Does.BELL, Does.DRUM, Does.ENLIST]:
				_recall(id)
			need -= 1


func count_of(craft: int) -> int:
	return soldiers.values().filter(func(s: Soldier) -> bool: return s.craft == craft).size()


## The places of the changing of the guard.
func _on_parade() -> void:
	if relief.ground.x < 0:
		return
	for part: int in GuardRelief.DRUMMER + 1:
		var s := Spot.new()
		s.does = Does.RELIEF
		s.index = part
		s.at = relief.place(GuardRelief.stands(part))
		s.foot = relief.cell(GuardRelief.stands(part))
		s.height = _sim.castle_ways.ground(s.foot)
		s.looked = true
		_add(s, -120000000 - part)
	for part: int in GuardDrill.LEADER + 1:
		var s := Spot.new()
		s.does = Does.DRILL
		s.index = part
		s.at = relief.place(GuardDrill.stands(part))
		s.foot = relief.cell(GuardDrill.stands(part))
		s.height = _sim.castle_ways.ground(s.foot)
		s.looked = true
		_add(s, -125000000 - part)


## Walks along the battlements and through the gates that pass every torch somebody can get to; planned once a day.
func _plan_rounds() -> void:
	var day := _sim.calendar.day(_sim.tick)
	if _rounds_day == day:
		return
	_rounds_day = day
	var used := _busy()
	for key: int in _spots.keys():
		if _spots[key].does == Does.TORCH and not used.has(key):
			_spots.erase(key)
	for t: CastleTower in _sim.walls.towers.list.values():
		if t.is_gate():
			_through_gate(t)
	var closed := _sim.walls.ring_mark() != 0
	var seen: Dictionary[int, bool] = {}
	var past: Dictionary[int, bool] = {}
	for n: int in torches.list.size():
		var t := torches.list[n]
		if t.gate or seen.has(n):
			continue
		seen[n] = true
		var at := Vector2(t.at.x, t.at.z)
		var start := _sim.region.index(floori(at.x), floori(at.y))
		var points := _sim.castle_ways.along(start, CastleTorches.ROUND, func(cell: int) -> Vector2i: return _outwards(cell, closed), past)
		if points.is_empty():
			continue
		var way := _sim.castle_ways.find(Vector2(points[0].x, points[0].z), points[0].y, CastleTorches.STAIRS)
		if way == null:
			continue
		var up := way.long
		for p: Vector3 in points.slice(1):
			way.add(p)
		var s := Spot.new()
		s.does = Does.TORCH
		s.at = at
		s.height = points[0].y
		s.way = way
		s.foot = way.foot
		s.looked = true
		for m: Vector2 in torches.beside(way, maxf(up - 0.5, 0.0)):
			if not seen.has(int(m.y)) or int(m.y) == n:
				seen[int(m.y)] = true
				s.marks.append(m)
				_pass(torches.list[int(m.y)], past)
		if s.marks.is_empty():
			continue
		var last: Vector3 = way.at(s.marks[-1].x)[0]
		s.home = _sim.castle_ways.find(Vector2(last.x, last.z), last.y, CastleTorches.STAIRS)
		if s.home and s.home.long > s.marks[-1].x - 3.0:
			s.home = null
		if travel(s) <= CastleTorches.FARTHEST:
			_add(s, -100000000 - start)


## The next round begins beyond this torch.
func _pass(t: CastleTorches.Torch, past: Dictionary[int, bool]) -> void:
	for z: int in range(-2, 3):
		for x: int in range(-2, 3):
			var at := Vector2i(floori(t.at.x) + x, floori(t.at.z) + z)
			if _sim.region.in_bounds(at.x, at.y):
				past[_sim.region.index(at.x, at.y)] = true


## From behind a gate through it and back: two torches there, two before it.
func _through_gate(t: CastleTower) -> void:
	var deep := t.deep_m() + 1.25
	var s := Spot.new()
	s.does = Does.TORCH
	s.way = CastleWay.new()
	s.looked = true
	for p: Vector2 in [Vector2(1.2, -deep), Vector2(-1.2, -deep), Vector2(-1.1, deep), Vector2(1.2, deep)]:
		var at := t.place(p)
		var cell := _sim.region.index(floori(at.x), floori(at.y))
		if p.y > 0.0 and t.shut or not _sim.castle_ways.open(cell) and not _sim.roads.has(cell):
			break
		if s.foot < 0:
			s.foot = cell
			s.at = at
			s.height = _sim.castle_ways.ground(cell)
		s.way.add(Vector3(at.x, _sim.castle_ways.ground(cell), at.y))
		for n: int in torches.list.size():
			var o := torches.list[n]
			if o.gate == t.id and o.outside == (p.y > 0.0) and Vector2(o.at.x, o.at.z).distance_to(at) < 1.9:
				s.marks.append(Vector2(s.way.long, n))
	s.way.foot = s.foot
	if s.foot >= 0 and s.way.points.size() > 1:
		_add(s, -110000000 - t.id)


## The metre of a round somebody has come to after so many ticks (x), the number of its torch they are at (y, -1 = they
## walk), and how far they are with it (z).
func on_round(s: Spot, since: float) -> Vector3:
	for i: int in s.marks.size():
		var there := s.marks[i].x / CastleTorches.BRISK + i * CastleTorches.LIGHTING
		if since < there:
			return Vector3(maxf(since - i * CastleTorches.LIGHTING, 0.0) * CastleTorches.BRISK, -1, 0)
		if since < there + CastleTorches.LIGHTING:
			return Vector3(s.marks[i].x, i, (since - there) / CastleTorches.LIGHTING)
	return Vector3(s.marks[-1].x, -1, 0)


## Somebody is at a torch just now: it catches fire.
func _light(p: Post) -> void:
	var s: Spot = spots().get(p.key)
	if p.came < 0 or s == null or s.marks.is_empty():
		return
	var now := on_round(s, _sim.tick - p.came)
	if now.y >= 0.0 and now.z >= CastleTorches.CATCHES and torches.light(torches.list[int(s.marks[int(now.y)].y)]):
		_once(&"first_torch")


func _add(s: Spot, key: int) -> void:
	s.key = key
	_spots[key] = s


## The side of a wall where the country is, not the courtyard.
func _outwards(cell: int, closed: bool) -> Vector2i:
	for d: Vector2i in PathGrid.NEIGHBOURS:
		var next := _sim.walls._next(cell, d)
		if next >= 0 and not _sim.walls.has(next) and not (closed and _sim.walls.inside(next)):
			return d
	return Vector2i.ZERO


func _on_top(t: CastleTower, taken: Array[Vector2]) -> void:
	var at := t.middle()
	while t.depth(at + t.front() * 0.1) > 0.85:
		at += t.front() * 0.1
	if _sim.engines.near(at, 1.7) or places.near(at, ASIDE):
		return
	taken.append(at)
	var s := Spot.new()
	s.does = Does.TOP
	s.at = at
	s.height = t.top_cm() / 100.0
	s.out = t.front()
	_add(s, -(t.id * 4 + 3) - 40000000)


## Beside the way, before the gate or behind it, wherever one can stand.
func _at_gate(t: CastleTower) -> void:
	for side: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		var at := t.place(Vector2(side.x * (CastleTower.WAY + 0.75), side.y * (t.deep_m() + 1.1)))
		var x := floori(at.x)
		var z := floori(at.y)
		if not _sim.region.in_bounds(x, z) or not _sim.castle_ways.open(_sim.region.index(x, z)) or _sim.roads.has(_sim.region.index(x, z)):
			continue
		var s := Spot.new()
		s.does = Does.GATE
		s.at = at
		s.foot = _sim.region.index(x, z)
		s.height = _sim.castle_ways.ground(s.foot)
		s.out = t.front()
		s.looked = true
		s.index = 0 if side.x > 0.0 else 1
		_add(s, -(t.id * 4 + s.index) - 80000000)
		if side.x < 0.0:
			return


## The way up, looked for when somebody needs it. False = nobody gets there.
func _reached(s: Spot) -> bool:
	if not s.looked:
		s.looked = true
		s.way = _sim.castle_ways.find(s.at, s.height)
		if s.way and s.does == Does.PATROL:
			var closed := _sim.walls.ring_mark() != 0
			var points := _sim.castle_ways.along(_sim.region.index(floori(s.at.x), floori(s.at.y)), ROUND, func(cell: int) -> Vector2i: return _outwards(cell, closed))
			while points.size() > 10 and _guarded(points[-1]):
				points.pop_back()
			if points.size() < 10:
				s.way = null
			else:
				for p: Vector3 in points.slice(1):
					s.way.add(p)
		if s.way:
			s.foot = s.way.foot
	return s.foot >= 0


func _guarded(p: Vector3) -> bool:
	for o: Spot in _spots.values():
		if o.does == Does.GUARD and o.at.distance_to(Vector2(p.x, p.z)) < 0.8:
			return true
	return false


## Ticks from the beginning of the way to the spot.
func travel(s: Spot) -> int:
	if s.building:
		return WAY_IN.get(s.does, STEP_IN)
	if s.does == Does.TORCH:
		return ceili(s.marks[-1].x / CastleTorches.BRISK)
	return s.way.ticks() if s.way else 0


## And from there back to the ground.
func back(s: Spot) -> int:
	return ceili(s.home.long / CastleTorches.BRISK) if s.home else travel(s)


## Somebody is at each of these, or going there.
func _busy() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for p: Post in posts.values():
		out[p.key] = true
	return out


## Something to do for somebody on duty for so many minutes. False = nothing.
func next(c: Citizen, left: int) -> bool:
	var s := soldiers[c.id]
	var night := _sim.watch.is_night() or duty(c, _sim.calendar.minute_of_day(_sim.tick)).y > 24 * 60
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var busy := _busy()
	if relief.parts.has(c.id) and relief.is_on() and minute < GuardRelief.PARADE.y - 20:
		if relief.sets_out(c) and _take(c, Does.RELIEF, busy, GuardRelief.PARADE.y - minute):
			return true
		left = mini(left, maxi(GuardRelief.GATHER - minute, 0))
	if drill.parts.has(c.id) and drill.is_on() and minute < GuardDrill.DRILL.y - 20:
		if relief.sets_out(c, GuardDrill.DRILL.x, GuardDrill.EARLY) and _take(c, Does.DRILL, busy, GuardDrill.DRILL.y - minute):
			return true
		if not _sim.weather.raining():
			left = mini(left, maxi(GuardDrill.GATHER - minute, 0))
	if laundry.any(Does.UNPEG) and _take(c, Does.UNPEG, busy, left + OVERTIME):
		return true
	if torches.wait():
		_plan_rounds()
		if _lighters() < 1 + floori(soldiers.size() / 2.0) and _take(c, Does.TORCH, busy, left + OVERTIME):
			return true
	if not night and bell_waits(c) and _take(c, Does.BELL, busy, left):
		return true
	if not night and minute >= NOON.x and minute < NOON.y and s.ate != _sim.calendar.day(_sim.tick) and _take(c, Does.DINNER, busy, left):
		s.ate = _sim.calendar.day(_sim.tick)
		return true
	if not night and minute >= NOON.x and minute < NOON.y and s.ate != _sim.calendar.day(_sim.tick) and _take(c, Does.SOUP, busy, left):
		s.ate = _sim.calendar.day(_sim.tick)
		return true
	if not night and soldiers.size() + volunteers.size() < wanted and minute < CALLS.y and _take(c, Does.DRUM, busy, left):
		return true
	if not night and laundry.any(Does.HANG) and _take(c, Does.HANG, busy, left):
		return true
	if _to_place(c, busy, left):
		return true
	var day := _sim.calendar.day(_sim.tick)
	if s.ready() and s.bent != SoldierCrafts.Craft.NONE and s.chore != day and not night and _take(c, SoldierCrafts.chore(s), busy, left):
		s.chore = day
		return true
	var likes: Dictionary[int, float] = {}
	var all := 0.0
	for spot: Spot in spots().values():
		if likes.has(spot.does) or busy.has(spot.key) or not LIKES.has(spot.does):
			continue
		var l := LIKES[spot.does]
		var like := l.z if night else l.x if s.ready() else l.y
		if spot.does == Does.MAP and is_sergeant(c):
			like = 2.0
		if spot.does == Does.CARDS and minute < NOON.y + 50:
			like = 0.0
		if spot.does == Does.SPAR and spot.index == 1:
			like *= 4.0  # somebody waits for a partner
		like *= SoldierCrafts.likes(s, spot.does)
		if spot.does in TRAINS and veteran.teaches(spot.building):
			like *= 2.0
		if spot.does in CARES:
			like *= 0.6 if s.cared == _sim.calendar.day(_sim.tick) else 2.0
		if spot.does == s.last:
			like *= 0.15
		likes[spot.does] = like
		all += like
	for turn: int in 3:
		var dice := absi(hash(Vector3i(_sim.tick, c.id, turn))) % 10000 / 10000.0 * all
		for does: int in likes:
			dice -= likes[does]
			if dice < 0.0:
				if _take(c, does, busy, left):
					return true
				break
	return false


func _lighters() -> int:
	return posts.values().filter(func(p: Post) -> bool: return p.does == Does.TORCH).size()


## Something on this round is still dark.
func _dark(s: Spot) -> bool:
	return s.marks.any(func(m: Vector2) -> bool: return not torches.lit.has(torches.list[int(m.y)].key))


# --- where the player wants somebody ------------------------------------------------------------------------

## Somebody is at each of these for a while yet, or going there.
func _held() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for p: Post in posts.values():
		if p.does == Does.POST:
			var s: Spot = spots().get(p.key)
			if p.came < 0 or s and _sim.tick < p.ends - back(s) - travel(s) - GuardPlaces.OVERLAP:
				out[p.key] = true
	return out


## So many of those on duty may stand at such places at the same time.
func _most_guards() -> int:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	var here := 0
	for id: int in soldiers:
		var o: Citizen = _sim.population.citizens.get(id)
		here += 1 if o and on_duty(o, minute) else 0
	return ceili(here * GuardPlaces.PART)


## A place is empty and nobody is on the way: somebody who keeps watch by themselves or passes the time goes there.
func _call_guards() -> void:
	if places.list.is_empty():
		return
	var held := _held()
	if held.size() >= _most_guards():
		return
	for p: GuardPlaces.Place in places.list.values():
		if places.wanted(p) and spots().has(PLACES - p.id) and not held.has(PLACES - p.id):
			hurry_to(p, false)
			return


## The place that has been empty the longest. Some of those on duty always stay for everything else.
func _to_place(c: Citizen, busy: Dictionary[int, bool], left: int) -> bool:
	if places.list.is_empty():
		return false
	var held := _held()
	# not twice in a row, unless all places are empty
	if held.size() >= _most_guards() or soldiers[c.id].last == Does.POST and not held.is_empty():
		return false
	var open: Array[GuardPlaces.Place] = []
	for p: GuardPlaces.Place in places.list.values():
		if places.wanted(p) and spots().has(PLACES - p.id) and not held.has(PLACES - p.id):
			open.append(p)
	open.sort_custom(func(a: GuardPlaces.Place, b: GuardPlaces.Place) -> bool: return a.empty < b.empty or a.empty == b.empty and a.id < b.id)
	for p: GuardPlaces.Place in open:
		var s: Spot = spots()[PLACES - p.id]
		if not _reached(s) or c.cell != s.foot and not _sim.routine.dry_way(c.cell, s.foot):
			continue
		var span := LASTS[Does.POST]
		var room := left - travel(s) - back(s)
		if room < 15:
			continue
		_begin(c, s, mini(span.x + absi(hash(Vector2i(c.id, _sim.tick))) % span.y, room))
		p.empty = _sim.tick
		return true
	return false


## A new place: one of those who have the time is asked to hurry. Otherwise only those whose turn it is, and nobody who practises.
func hurry_to(p: GuardPlaces.Place, new := true) -> void:
	if not places.wanted(p):
		return
	_call_to(p.at, new)


## It rains on the washing: somebody who has the time leaves what they are at.
func call_over(at: Vector2) -> void:
	_call_to(at, true)


func _call_to(at: Vector2, new: bool) -> void:
	var best := 0
	var least := INF
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for id: int in soldiers:
		var c: Citizen = _sim.population.citizens.get(id)
		if c == null or not on_duty(c, minute) or _sim.engines.jobs.has(id):
			continue
		var post: Post = posts.get(id)
		if post and post.does in [Does.POST, Does.DINNER, Does.SOUP, Does.BELL, Does.DRUM, Does.RELIEF, Does.TORCH, Does.TEND, Does.ENLIST, Does.HANG, Does.UNPEG, Does.DRILL]:
			continue
		if not new and (post == null or soldiers[id].last == Does.POST or post.does in TRAINS or post.does == Does.FLETCH or _sim.tick >= post.ends - 40):
			continue
		var s: Spot = spots().get(post.key) if post else null
		var takes := (travel(s) if s else 0) + Walk.centre(c.cell, _sim.region.size).distance_to(at)
		if takes < least:
			least = takes
			best = id
	if best:
		if soldiers[best].last == Does.POST:
			soldiers[best].last = -1
		_recall(best)
		_sim.routine.replan(_sim.population.citizens[best])


## Whoever is still at something when they have to set out leaves it.
func _call_to_drill() -> void:
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	if minute >= GuardDrill.DRILL.x or not drill.is_on() or _sim.weather.raining():
		return
	for id: int in drill.parts:
		var p: Post = posts.get(id)
		var c: Citizen = _sim.population.citizens.get(id)
		if p == null or c == null or p.does in [Does.DRILL, Does.HANG, Does.UNPEG, Does.SOUP, Does.DINNER, Does.BELL] or p.ends >= 0 and p.ends < _sim.tick + 5:
			continue
		var s: Spot = spots().get(p.key)
		var down := mini(_sim.tick - p.came, travel(s)) if s and p.came >= 0 else 0
		if relief.sets_out(c, GuardDrill.DRILL.x - down, GuardDrill.EARLY):
			_recall(id)
			if p.came < 0:
				_sim.routine.replan(c)


## Nobody has to stand there any more.
func leaves_place(id: int) -> void:
	for who: int in posts.keys():
		if posts[who].key == PLACES - id:
			_recall(who)


## Who stands there just now (null = nobody yet).
func guard_at(id: int) -> Citizen:
	var s: Spot = spots().get(PLACES - id)
	if s == null:
		return null
	# who has come first, when two are there
	for who: int in posts:
		var p := posts[who]
		if p.key == s.key and p.came >= 0 and _sim.tick >= p.came + travel(s) and _sim.tick <= p.ends - back(s):
			return _sim.population.citizens.get(who)
	return null


## Somebody is on the way there.
func awaited_at(id: int) -> bool:
	return _held().has(PLACES - id)


func first_place() -> void:
	_once(&"first_place")


## The first free place of that kind.
func _take(c: Citizen, does: int, busy: Dictionary[int, bool], left: int) -> bool:
	if does in DRY and _sim.weather.raining():
		return false
	for spot: Spot in spots().values():
		if spot.does != does or busy.has(spot.key) or not _reached(spot):
			continue
		if does in [Does.HANG, Does.UNPEG] and not laundry.waits(spot) or does == Does.DRILL and spot.index != drill.parts.get(c.id, -1):
			continue
		if does == Does.RELIEF and spot.index != relief.parts.get(c.id, -1) or does == Does.TORCH and not _dark(spot) or does == Does.TEND and not _untended(spot):
			continue
		if c.cell != spot.foot and not _sim.routine.dry_way(c.cell, spot.foot):
			continue
		var span := LASTS[does]
		var lasts := span.x + absi(hash(Vector2i(c.id, _sim.tick))) % span.y
		if left < travel(spot) + back(spot) + 10 or does == Does.DINNER and not _soup_for_another(spot.building):
			continue
		if does == Does.BUNK or does == Does.RELIEF or does == Does.DRILL or does == Does.ROYAL:
			lasts = left
		if does == Does.TORCH:
			lasts = spot.marks.size() * CastleTorches.LIGHTING
			if left < travel(spot) + back(spot) + lasts:
				continue
		if does in [Does.HANG, Does.UNPEG]:
			lasts = laundry.lasts(spot)
			if left < travel(spot) + back(spot) + lasts:
				continue
		_begin(c, spot, mini(lasts, left - travel(spot) - back(spot)))
		return true
	return false


func _begin(c: Citizen, spot: Spot, lasts: int) -> void:
	var p := Post.new()
	p.key = spot.key
	p.does = spot.does
	p.lasts = lasts
	posts[c.id] = p
	if soldiers.has(c.id):
		soldiers[c.id].last = spot.does
	go_on(c)


## The next part of what somebody does here. False when they are done.
func go_on(c: Citizen) -> bool:
	if volunteers.has(c.id):
		return _comes(c)
	var p: Post = posts.get(c.id)
	if p == null:
		return false
	var spot: Spot = spots().get(p.key)
	if spot == null or not _reached(spot):
		posts.erase(c.id)
		return false
	if p.came < 0:
		if c.cell != spot.foot:
			_sim.routine.stay(c, Citizen.Act.SOLDIER, spot.foot, 1, spot.building)
			if c.walk:
				return true
		if p.does == Does.DINNER and not _bowl(c, spot.building):
			posts.erase(c.id)
			return false
		if p.does == Does.BELL and not greets and _too_early(spot):
			_sim.routine.stay(c, Citizen.Act.SOLDIER, c.cell, 2, spot.building)
			return true
		p.came = _sim.tick
		p.ends = _sim.tick + travel(spot) + back(spot) + p.lasts
		if p.does == Does.RELIEF or p.does == Does.DRILL:
			var left := (GuardRelief.PARADE.y if p.does == Does.RELIEF else GuardDrill.DRILL.y) - _sim.calendar.minute_of_day(_sim.tick)
			if left < 6 or left > 200:
				posts.erase(c.id)
				return false
			p.ends = _sim.tick + left
			if p.does == Does.DRILL:
				p.lasts = mini(left, GuardDrill.DRILL.y - GuardDrill.DRILL.x)
		if p.does == Does.BELL:
			_rings()
	if _sim.tick >= p.ends:
		_done(c, p)
		return false
	_sim.routine.stay(c, Citizen.Act.SOLDIER, c.cell, mini(p.ends - _sim.tick, 6), spot.building)
	return true


func _done(c: Citizen, p: Post) -> void:
	posts.erase(c.id)
	if p.does == Does.RELIEF and relief.parts.has(c.id) and _sim.calendar.minute_of_day(_sim.tick) >= GuardRelief.PARADE.y:
		# they have changed sides
		c.cell = relief.cell(GuardRelief.stands(relief.parts[c.id], true))
		_once(&"first_relief")
	if p.does == Does.DRILL and _sim.tick >= p.ends and soldiers.has(drill.odd) and drill.has_odd():
		var who: Citizen = _sim.population.citizens.get(drill.odd)
		_once(&"first_drill_f" if who.female else &"first_drill_m", [who.given_name])
	if p.does == Does.TORCH:
		var spot: Spot = spots().get(p.key)
		if spot and spot.home and _sim.tick - p.came >= travel(spot) + p.lasts:
			c.cell = spot.home.foot
	var s: Soldier = soldiers.get(c.id)
	if s and p.does in TRAINS:
		# who has eaten well learns half as fast again
		@warning_ignore("integer_division")
		var more := p.lasts * 3 / 2 if fed_today(c.id) else p.lasts
		if cares(s):
			@warning_ignore("integer_division")
			more = more * 5 / 4
		var yard: Spot = spots().get(p.key)
		if yard and veteran.teaches(yard.building):
			more *= KingsVeteran.TIMES
			_once(&"first_lesson")
		if p.does == Does.BOW and SoldierCrafts.learns(s, SoldierCrafts.Craft.ARCHER, more):
			_master(c.id, &"first_archer")
		s.practice += more
		if s.practice >= SKILLED and s.practice - more < SKILLED:
			_find_sergeant()
	if p.does == Does.TEND and _sim.tick - p.came >= p.lasts:
		var at: Spot = spots().get(p.key)
		if at and _sim.engines.list.has(at.engine):
			_sim.engines.list[at.engine].tended = _sim.calendar.day(_sim.tick)
		if soldiers.has(c.id) and SoldierCrafts.learns(soldiers[c.id], SoldierCrafts.Craft.GUNNER, p.lasts):
			_master(c.id, &"first_gunner")
	if s and p.does in CARES and _sim.tick - p.came >= p.lasts:
		s.cared = _sim.calendar.day(_sim.tick)
		if p.does == Does.MIRROR:
			_once(&"first_mirror")
	if p.does == Does.PEW:
		# a quiet evening lasts until work is over on the next day
		@warning_ignore("integer_division")
		c.rested_until = maxi(c.rested_until, (_sim.tick / GameCalendar.MINUTES_PER_DAY + 1) * GameCalendar.MINUTES_PER_DAY + _sim.balance.work_end_minute)


## Somebody who would like to join goes to the keep.
func _comes(c: Citizen) -> bool:
	if keeps().is_empty() or soldiers.size() >= wanted:
		volunteers.erase(c.id)
		return false
	var door := _sim.routine.door_cell(keeps()[0])
	if c.cell != door:
		if not _sim.routine.dry_way(c.cell, door):
			volunteers.erase(c.id)
			return false
		_sim.routine.stay(c, Citizen.Act.SOLDIER, door, 1, keeps()[0].id)
		if c.walk:
			return true
	_enlist(c)
	return false


## Whoever has time in the evening sits down at the fire, soldiers and neighbours alike.
func by_the_fire(c: Citizen, minute: int) -> bool:
	if minute < EVENING.x or minute >= EVENING.y - 30 or posts.has(c.id):
		return false
	if bell_waits(c) and _take(c, Does.BELL, _busy(), EVENING.y - minute):
		return true
	# not every evening the same
	var day := _sim.calendar.day(_sim.tick)
	if minute < CANDLES - 60 and posmod(hash(Vector2i(c.id, day)), 3) == 0 and _take(c, Does.PEW, _busy(), CANDLES - minute):
		return true
	return _take(c, Does.FIRE, _busy(), EVENING.y - minute)


## A neighbour with time on their hands gets some of the soup when the soldiers have had theirs, and rings the bell when nobody else does.
func drops_in(c: Citizen, minute: int) -> bool:
	if posts.has(c.id) or c.stage == Citizen.Stage.CHILD:
		return false
	if bell_waits(c) and _take(c, Does.BELL, _busy(), 120):
		return true
	return minute >= LEFTOVERS.x and minute < LEFTOVERS.y and not fed_today(c.id) and posmod(hash(Vector2i(c.id, _sim.calendar.day(_sim.tick) + 7)), 2) == 0 \
		and _take(c, Does.DINNER, _busy(), LEFTOVERS.y + 60 - minute)


## The night in the barracks, for so many minutes: for those without a house, who live alone, or who come from the night
## watch and would only wake the children. Everybody else sleeps at home.
func to_bunk(c: Citizen, left: int) -> bool:
	if not soldiers.has(c.id) or left < 90:
		return false
	var h: Household = _sim.population.households.get(c.household_id)
	if _sim.population.home_of(c) and h and h.members().size() > 1 and not sleeps_in(c):
		return false
	return _take(c, Does.BUNK, _busy(), left)


func fed_today(id: int) -> bool:
	return fed.has(id) and _sim.calendar.day(fed[id]) == _sim.calendar.day(_sim.tick)


## A bowl is left that nobody is on the way to.
func _soup_for_another(id: int) -> bool:
	var b: Building = _sim.buildings.buildings.get(id)
	if b == null:
		return false
	var n: int = b.output.get(THICK, 0)
	for p: Post in posts.values():
		var s: Spot = spots().get(p.key)
		if p.does == Does.DINNER and p.came < 0 and s and s.building == id:
			n -= 1
	return n > 0


func _bowl(c: Citizen, id: int) -> bool:
	var b: Building = _sim.buildings.buildings.get(id)
	if b == null or b.output.get(THICK, 0) <= 0:
		return false
	b.output[THICK] -= 1
	fed[c.id] = _sim.tick
	_once(&"first_soup", [c.given_name])
	return true


## The bell should ring when somebody who sets out now is there, and nobody else is going.
func bell_waits(c: Citizen) -> bool:
	if greets and not _sim.watch.is_night():
		return true
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for s: Spot in spots().values():
		if s.does == Does.BELL:
			var size := _sim.region.size
			@warning_ignore("integer_division")
			var away := Vector2(c.cell % size - s.foot % size, c.cell / size - s.foot / size).length()
			minute += roundi(away * 1.2 / _sim.balance.walk_speed) + travel(s)
			break
	for i: int in BELLS.size():
		if minute >= BELLS[i] and minute < BELLS[i] + RINGS_WITHIN:
			return rung < _sim.calendar.day(_sim.tick) * 2 + i
	return false


## Whoever comes to the chapel too early waits in front of it.
func _too_early(spot: Spot) -> bool:
	var there := _sim.calendar.minute_of_day(_sim.tick) + travel(spot)
	return BELLS.any(func(at: int) -> bool: return there >= at - 2 * RINGS_WITHIN and there < at)


func _rings() -> void:
	greets = false
	var minute := _sim.calendar.minute_of_day(_sim.tick)
	for i: int in BELLS.size():
		if minute >= BELLS[i] - 20:
			rung = _sim.calendar.day(_sim.tick) * 2 + i
	_once(&"first_bell")


## Our own ships that are out of sight: a candle burns in the chapel for each of them.
func far_away() -> int:
	var n := 0
	for boat: Boat in _sim.fleet.boats.values():
		n += 1 if boat.phase in [Boat.Phase.VOYAGE, Boat.Phase.AWAY] and not boat.visitor else 0
	return n


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	torches.step()
	torches.awaited.clear()
	for p: Post in posts.values():
		if p.does != Does.TORCH:
			continue
		var s: Spot = spots().get(p.key)
		if s == null:
			continue
		if p.came < 0 or _sim.tick - p.came <= travel(s) + p.lasts:
			for m: Vector2 in s.marks:
				torches.awaited[torches.list[int(m.y)].key] = true
		_light(p)
	if _sim.calendar.minute_of_day(_sim.tick) == GuardRelief.PICKED and not soldiers.is_empty():
		relief.choose()
	if _sim.calendar.minute_of_day(_sim.tick) == GuardDrill.PICKED and not soldiers.is_empty():
		drill.choose()
	laundry.step()
	if _sim.tick % 7 == 3:
		_call_to_drill()
		places.clear_up()
		for p: GuardPlaces.Place in places.list.values():
			if not p.gone and not places.wanted(p):
				leaves_place(p.id)  # the hours are over
		_call_guards()
		var out := far_away()
		greets = (greets or out < _out) and _has(CHAPEL)
		_out = out
		for id: int in posts.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act != Citizen.Act.SOLDIER:
				posts.erase(id)
		for id: int in fed.keys():
			if not fed_today(id):
				fed.erase(id)
		for id: int in volunteers.keys():
			if not _sim.population.citizens.has(id) or _sim.tick - volunteers[id] > 600:
				volunteers.erase(id)
		for id: int in soldiers.keys():
			if not _sim.population.citizens.has(id):
				soldiers.erase(id)
				_find_sergeant()
		_call()
	if _sim.tick % 1440 == 300:
		_find_sergeant()


func _has(id: StringName) -> bool:
	for s: Spot in spots().values():
		if s.building and s.does == OFFERS[id][0][0]:
			return true
	return false


func _once(kind: StringName, args: Array[String] = []) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, args)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	if soldiers.is_empty() and rested.is_empty() and posts.is_empty() and wanted == 0 and fed.is_empty() and rung < 0 and not veteran.coming and veteran.id == 0 and places.list.is_empty():
		return {}
	var at: Array = []
	for id: int in posts:
		at.append([id, posts[id].key, posts[id].does, posts[id].lasts, posts[id].came, posts[id].ends])
	return {"wanted": wanted, "soldiers": _people(soldiers), "rested": _people(rested), "volunteers": volunteers.keys(), "since": volunteers.values(), "posts": at, "told": _told.keys(),
		"fed": fed.keys().filter(fed_today), "rung": rung, "greets": greets, "out": _out, "sergeant": _sergeant, "next": _next_call, "lit": torches.to_array(), "relief": relief.to_array(), "drill": drill.to_array(), "laundry": laundry.to_array(), "veteran": veteran.to_array(), "places": places.to_array()}


static func _people(from: Dictionary[int, Soldier]) -> Array:
	var out: Array = []
	for id: int in from:
		var s := from[id]
		out.append([id, 1 if s.gambeson else 0, 1 if s.arms else 0, s.practice, s.before, s.since, s.ate, s.last, s.bent, s.craft, s.bow, s.gun, s.chore, s.cared])
	return out


static func _read(into: Dictionary[int, Soldier], list: Array) -> void:
	into.clear()
	for a: Array in list:
		var s := Soldier.new()
		s.gambeson = int(a[1]) == 1
		s.arms = int(a[2]) == 1
		s.practice = int(a[3])
		s.before = int(a[4])
		s.since = int(a[5])
		s.ate = int(a[6])
		s.last = int(a[7])
		if a.size() > 12:
			s.bent = int(a[8])
			s.craft = int(a[9])
			s.bow = int(a[10])
			s.gun = int(a[11])
			s.chore = int(a[12])
		if a.size() > 13:
			s.cared = int(a[13])
		into[int(a[0])] = s


func from_dict(d: Dictionary) -> void:
	wanted = int(d.get("wanted", 0))
	_read(soldiers, d.get("soldiers", []))
	_read(rested, d.get("rested", []))
	volunteers.clear()
	var since: Array = d.get("since", [])
	for id: Variant in d.get("volunteers", []):
		volunteers[int(id)] = int(since[volunteers.size()]) if volunteers.size() < since.size() else _sim.tick
	posts.clear()
	for a: Array in d.get("posts", []):
		var p := Post.new()
		p.key = int(a[1])
		p.does = int(a[2]) as Does
		p.lasts = int(a[3])
		p.came = int(a[4])
		p.ends = int(a[5])
		posts[int(a[0])] = p
	fed.clear()
	for id: Variant in d.get("fed", []):
		fed[int(id)] = _sim.tick
	rung = int(d.get("rung", -1))
	greets = bool(d.get("greets", false))
	_out = int(d.get("out", 0))
	_next_call = int(d.get("next", 0))
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
	torches.from_array(d.get("lit", []))
	relief.from_array(d.get("relief", []))
	drill.from_array(d.get("drill", []))
	laundry.from_array(d.get("laundry", []))
	veteran.from_array(d.get("veteran", []))
	places.from_array(d.get("places", []))
	# settlements from before there were archers and gunners
	for s: Soldier in soldiers.values():
		if s.bent < 0:
			s.bent = SoldierCrafts.bent_for(soldiers)
	_spots_key = 0
	_sergeant = int(d.get("sergeant", 0))
	if not soldiers.has(_sergeant):
		_find_sergeant()
