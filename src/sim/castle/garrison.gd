class_name Garrison
extends RefCounted
## The people who live in the castle. Whoever joins stays a settler with a name, a home and a family: they sleep at home, and
## when the player lets them go they return to their old work. There is no limit; only the clothes and the arms have to be
## made first (GearSystem). What there is to do is offered by the castle itself: walls, towers, gates, the courtyard and the
## keep; people choose by the time of the day, what they wear, and what they did last. Nothing bad happens without them.
## Settlers who have the evening off may sit down at the campfire too.

enum Does { ENLIST, GUARD, TOP, PATROL, GATE, TERRACE, DUMMY, BOW, SPAR, PUSHUPS, SHARPEN, POLISH, WELL, SOUP, CARDS, FIRE, NAP, MAP, DRUM }

const KEEP := &"castle_keep"
const WELL := &"castle_well"
const TABLE := &"long_table"
const YARD := &"training_yard"
const FIRE := &"campfire"
## What each building offers: [what, for how many].
const OFFERS: Dictionary[StringName, Array] = {
	KEEP: [[Does.DRUM, 1], [Does.TERRACE, 2], [Does.MAP, 2], [Does.POLISH, 1], [Does.NAP, 1]],
	WELL: [[Does.WELL, 1]],
	TABLE: [[Does.SOUP, 8], [Does.CARDS, 4]],
	YARD: [[Does.DUMMY, 2], [Does.BOW, 2], [Does.SPAR, 2], [Does.PUSHUPS, 1], [Does.SHARPEN, 1]],
	FIRE: [[Does.FIRE, 5]]}
## Ticks somebody stays at it, and how many more at most.
const LASTS: Dictionary[int, Vector2i] = {Does.ENLIST: Vector2i(14, 1), Does.GUARD: Vector2i(75, 50), Does.TOP: Vector2i(60, 40), Does.PATROL: Vector2i(12, 8), Does.GATE: Vector2i(80, 40), Does.TERRACE: Vector2i(60, 40),
	Does.DUMMY: Vector2i(36, 24), Does.BOW: Vector2i(40, 24), Does.SPAR: Vector2i(40, 16), Does.PUSHUPS: Vector2i(20, 10), Does.SHARPEN: Vector2i(30, 15), Does.POLISH: Vector2i(30, 20),
	Does.WELL: Vector2i(18, 6), Does.SOUP: Vector2i(34, 12), Does.CARDS: Vector2i(50, 30), Does.FIRE: Vector2i(50, 60), Does.NAP: Vector2i(40, 30), Does.MAP: Vector2i(40, 30), Does.DRUM: Vector2i(60, 30)}
## Ticks from the door of a building to the place, where it is more than a step.
const WAY_IN: Dictionary[int, int] = {Does.TERRACE: 72, Does.MAP: 34, Does.SOUP: 28, Does.CARDS: 28, Does.DRUM: 16, Does.DUMMY: 26, Does.BOW: 22, Does.SPAR: 20, Does.PUSHUPS: 18, Does.SHARPEN: 22, Does.WELL: 9, Does.POLISH: 12}
const STEP_IN := 16
## How gladly each is done: by day with arms, by day without them, at night.
const LIKES: Dictionary[int, Vector3] = {Does.GUARD: Vector3(5, 0.7, 5), Does.TOP: Vector3(3, 0.4, 3), Does.PATROL: Vector3(3.5, 0.5, 6), Does.GATE: Vector3(5, 0.4, 5), Does.TERRACE: Vector3(2.5, 0.3, 3),
	Does.DUMMY: Vector3(2, 5, 0), Does.BOW: Vector3(2, 2, 0), Does.SPAR: Vector3(2.5, 3, 0), Does.PUSHUPS: Vector3(0.8, 3, 0), Does.SHARPEN: Vector3(1.5, 0.7, 0), Does.POLISH: Vector3(1.3, 1, 0),
	Does.WELL: Vector3(1, 2, 0), Does.CARDS: Vector3(1, 1, 0), Does.NAP: Vector3(0.6, 0.6, 0.3), Does.FIRE: Vector3(0, 0, 2), Does.MAP: Vector3(0.5, 0, 0.3)}
const TRAINS: Array[int] = [Does.DUMMY, Does.BOW, Does.SPAR, Does.PUSHUPS]
## Not in the rain.
const DRY: Array[int] = [Does.BOW, Does.SPAR, Does.PUSHUPS, Does.SOUP, Does.CARDS, Does.FIRE, Does.NAP, Does.SHARPEN, Does.POLISH]
## Metres between two guards on a wall, of a round along it, and how many posts there are at most.
const APART := 14.0
const ROUND := 44
const MOST_POSTS := 24
## Soup is ready between these minutes of the day; the campfire burns for everybody from then on.
const NOON := Vector2i(11 * 60 + 20, 13 * 60 + 40)
const EVENING := Vector2i(18 * 60, 22 * 60 + 30)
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
	var foot := -1
	## On the walls and at gates: where, how high (m), and where one looks.
	var at := Vector2.ZERO
	var height := 0.0
	var out := Vector2.ZERO
	var way: CastleWay
	var looked := false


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
var _next_call := 0
var _sergeant := 0
var _keeps: Array[Building] = []
var _keeps_version := -1
var _told: Dictionary[StringName, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func has(c: Citizen) -> bool:
	return soldiers.has(c.id)


func keeps() -> Array[Building]:
	if _keeps_version != _sim.buildings.version:
		_keeps_version = _sim.buildings.version
		_keeps = []
		for b: Building in _sim.buildings.buildings.values():
			if b.done and b.def_id == KEEP:
				_keeps.append(b)
	return _keeps


## With clothes and arms.
func armed() -> int:
	var n := 0
	for s: Soldier in soldiers.values():
		n += 1 if s.ready() else 0
	return n


## 0 = a beginner, 1 = with a helmet only, 2 = with a padded coat only, 3 = a soldier, 4 = the one who leads.
func rank_of(c: Citizen) -> int:
	var s: Soldier = soldiers.get(c.id)
	if s == null:
		return -1
	return (4 if is_sergeant(c) else 3) if s.ready() else 2 if s.gambeson else 1 if s.arms else 0


## What they are called, by rank_of().
static func title(rank: int, female: bool) -> String:
	if rank == 4:
		return "sierżantka zamku" if female else "sierżant zamku"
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
		p.ends = mini(p.ends, _sim.tick + mini(_sim.tick - p.came, travel(spot) if spot else 0))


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
		return Vector2i(NightWatch.DUSK, NightWatch.DAWN)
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
	var key := hash([_sim.walls.version, _sim.engines.version, _sim.roads.version, _sim.buildings.version, _sim.moats.version])
	if key != _spots_key:
		_spots_key = key
		_look_around()
	return _spots


func _look_around() -> void:
	_spots.clear()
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
	if keeps().is_empty():
		return
	var taken: Array[Vector2] = []
	var gates: Dictionary[int, bool] = {}
	for t: CastleTower in _sim.walls.towers.list.values():
		if t.is_gate():
			if not gates.has(t.group if t.group else -t.id):
				gates[t.group if t.group else -t.id] = true
				_at_gate(t)
		elif not t.solid() and t.top == CastleTower.Top.BATTLEMENTS:
			_on_top(t, taken)
	var closed := _sim.walls.ring_mark() != 0
	for cell: int in _sim.walls.cells:
		if taken.size() >= MOST_POSTS:
			break
		if not _sim.walls.cells[cell] in [WallSystem.Kind.LOW, WallSystem.Kind.HIGH] or not _sim.walls.has_walkway(cell):
			continue
		var out := _outwards(cell, closed)
		if out == Vector2i.ZERO:
			continue
		var at := Walk.centre(cell, _sim.region.size)
		if taken.any(func(o: Vector2) -> bool: return o.distance_to(at) < APART) or _sim.engines.near(at, 1.8):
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
	if _sim.engines.near(at, 1.7):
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
	return s.way.ticks() if s.way else 0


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
	if not night and minute >= NOON.x and minute < NOON.y and s.ate != _sim.calendar.day(_sim.tick) and _take(c, Does.SOUP, busy, left):
		s.ate = _sim.calendar.day(_sim.tick)
		return true
	if not night and soldiers.size() + volunteers.size() < wanted and minute < CALLS.y and _take(c, Does.DRUM, busy, left):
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


## The first free place of that kind.
func _take(c: Citizen, does: int, busy: Dictionary[int, bool], left: int) -> bool:
	if does in DRY and _sim.weather.raining():
		return false
	for spot: Spot in spots().values():
		if spot.does != does or busy.has(spot.key) or not _reached(spot):
			continue
		if c.cell != spot.foot and not _sim.routine.dry_way(c.cell, spot.foot):
			continue
		var span := LASTS[does]
		var lasts := span.x + absi(hash(Vector2i(c.id, _sim.tick))) % span.y
		if left < travel(spot) * 2 + 10:
			continue
		_begin(c, spot, mini(lasts, left - travel(spot) * 2))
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
		p.came = _sim.tick
		p.ends = _sim.tick + travel(spot) * 2 + p.lasts
	if _sim.tick >= p.ends:
		_done(c, p)
		return false
	_sim.routine.stay(c, Citizen.Act.SOLDIER, c.cell, mini(p.ends - _sim.tick, 6), spot.building)
	return true


func _done(c: Citizen, p: Post) -> void:
	posts.erase(c.id)
	var s: Soldier = soldiers.get(c.id)
	if s and p.does in TRAINS:
		s.practice += p.lasts
		if s.practice >= SKILLED and s.practice - p.lasts < SKILLED:
			_find_sergeant()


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
	return _take(c, Does.FIRE, _busy(), EVENING.y - minute)


# --- every tick ---------------------------------------------------------------------------------------------

func step() -> void:
	if _sim.tick % 7 == 3:
		for id: int in posts.keys():
			var c: Citizen = _sim.population.citizens.get(id)
			if c == null or c.act != Citizen.Act.SOLDIER:
				posts.erase(id)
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


func _once(kind: StringName, args: Array[String] = []) -> void:
	if not _told.has(kind):
		_told[kind] = true
		_sim.chronicle.add(kind, args)


# --- save ---------------------------------------------------------------------------------------------------

func to_dict() -> Dictionary:
	if soldiers.is_empty() and rested.is_empty() and posts.is_empty() and wanted == 0:
		return {}
	var at: Array = []
	for id: int in posts:
		at.append([id, posts[id].key, posts[id].does, posts[id].lasts, posts[id].came, posts[id].ends])
	return {"wanted": wanted, "soldiers": _people(soldiers), "rested": _people(rested), "volunteers": volunteers.keys(), "posts": at, "told": _told.keys()}


static func _people(from: Dictionary[int, Soldier]) -> Array:
	var out: Array = []
	for id: int in from:
		var s := from[id]
		out.append([id, 1 if s.gambeson else 0, 1 if s.arms else 0, s.practice, s.before, s.since, s.ate, s.last])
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
		into[int(a[0])] = s


func from_dict(d: Dictionary) -> void:
	wanted = int(d.get("wanted", 0))
	_read(soldiers, d.get("soldiers", []))
	_read(rested, d.get("rested", []))
	volunteers.clear()
	for id: Variant in d.get("volunteers", []):
		volunteers[int(id)] = _sim.tick
	posts.clear()
	for a: Array in d.get("posts", []):
		var p := Post.new()
		p.key = int(a[1])
		p.does = int(a[2]) as Does
		p.lasts = int(a[3])
		p.came = int(a[4])
		p.ends = int(a[5])
		posts[int(a[0])] = p
	_told.clear()
	for kind: Variant in d.get("told", []):
		_told[StringName(kind)] = true
	_spots_key = 0
	_find_sergeant()
