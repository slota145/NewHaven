extends "res://tests/test_base.gd"
## The weather and the rocks of a battle: where they are, what they stop, and that a battle among them still ends.

const LONG := 20 * 60 * 9


func run() -> void:
	_plan()
	_rocks()
	_hide()
	_fog()
	_battles()


func _battle(number: int, sky: int, rocks: bool, ours: Array[StringName], theirs: Array[StringName]) -> SeaBattle:
	var plan := BattlePlan.new()
	plan.ours = ours
	plan.theirs = theirs
	plan.sky = sky
	plan.rocks = rocks
	return SeaBattle.trial(number, plan, plan.boats(defs.ships), Vector3(0, 0, 0))


func _plan() -> void:
	var p := BattlePlan.new()
	p.ours = [&"brig"]
	p.theirs = [&"brig"]
	p.sky = SeaSky.Kind.STORM
	p.rocks = true
	var q := BattlePlan.from_dict(p.to_dict(), defs.ships)
	check(q.sky == SeaSky.Kind.STORM and q.rocks, "the weather of a plan is kept")
	check(BattlePlan.from_dict({"ours": ["brig"], "theirs": ["brig"]}, defs.ships).sky == SeaSky.Kind.DAY, "an old plan means fine weather")
	var seen: Dictionary[int, bool] = {}
	for i: int in 40:
		seen[_battle(i, BattlePlan.ANY, false, [&"brig"], [&"brig"]).sky] = true
	check(seen.size() == SeaSky.Kind.size(), "any weather: all kinds come up")


func _rocks() -> void:
	for n: int in 12:
		var b := _battle(n, 0, true, [&"brig", &"galleon", &"liner"], [&"brig", &"liner", &"galleon"])
		check(b.rocks.size() >= 6, "enough rocks (%d)" % b.rocks.size())
		var free := true
		for r: Vector3 in b.rocks:
			for s: BattleShip in b.ships:
				free = free and s.at.distance_to(Vector2(r.x, r.y)) > r.z + s.hull.half_long
			for o: Vector3 in b.rocks:
				free = free and (o == r or Vector2(o.x, o.y).distance_to(Vector2(r.x, r.y)) > o.z + r.z + 30.0)
		check(free, "no ship begins on a rock, and ships fit between them")
	check(_battle(3, 0, true, [&"brig"], [&"brig"]).rocks == _battle(3, 0, true, [&"brig"], [&"brig"]).rocks, "the same number, the same rocks")
	check(_battle(3, 0, false, [&"brig"], [&"brig"]).rocks.is_empty(), "without rocks there are none")


## Behind a rock one is safe.
func _hide() -> void:
	var b := _battle(5, 0, false, [&"brig"], [&"brig"])
	var me := b.flagship()
	var them := b.ships[1]
	me.at = Vector2.ZERO
	me.yaw = 0.0
	them.yaw = 0.0
	them.at = Vector2(60, 0)
	check(not b.rock_between(me.at, them.at), "the way is free")
	b.rocks.assign([Vector3(30, 0, 8)])
	check(b.rock_between(me.at, them.at) and b.rock_between(them.at, me.at), "a rock between us")
	check(not b.rock_between(me.at, Vector2(-60, 0)), "not on the other side")
	var shot: Array[float] = []
	var side := 1
	for s: int in [1, -1]:
		b.rocks.clear()
		var found := b.lead(me, s, them)
		if found:
			shot = found
			side = s
			check(b.would_hit(me, s, found) > 0, "without the rock it would hit")
	b.rocks.assign([Vector3(30, 0, 8)])
	check(b.would_hit(me, side, shot) == 0, "with it there is no point in firing")
	check(b.fire(me, side, shot), "we fire all the same")
	var hits := 0
	var stones := 0
	for i: int in 120:
		b.step()
		for e: Array in b.events:
			hits += int(e[0] == &"hit")
			stones += int(e[0] == &"rock")
		b.events.clear()
	check(hits <= 1, "next to nothing gets through (%d)" % hits)
	check(stones > 0, "but the stone is hit (%d)" % stones)


func _fog() -> void:
	for sky: int in [SeaSky.Kind.DAY, SeaSky.Kind.FOG]:
		var far := 0.0
		for n: int in 4:
			var b := _battle(n + 20, sky, false, [&"brig", &"brig"], [&"brig", &"brig"])
			b.flagship().captain = Captain.new()
			for i: int in 20 * 60 * 3:
				var before := b.balls.size()
				b.step()
				if b.balls.size() > before:
					var ball: SeaBattle.Ball = b.balls[-1]
					var near := INF
					var by := b.ship(ball.from_ship)
					for s: BattleShip in b.ships:
						if s.team != by.team and not s.struck:
							near = minf(near, s.at.distance_to(by.at))
					if near < INF:
						far = maxf(far, near)
				if b.state != SeaBattle.State.FIGHT:
					break
		if sky == SeaSky.Kind.DAY:
			check(far > SeaSky.SEES[SeaSky.Kind.FOG] + 12.0, "on a fine day they fire from afar (%.0f m)" % far)
		else:
			check(far > 10.0 and far < SeaSky.SEES[SeaSky.Kind.FOG] + 12.0, "in fog only from near (%.0f m)" % far)


## In every weather, with rocks: nobody gets stuck on one, and it ends.
func _battles() -> void:
	for sky: int in SeaSky.Kind.values():
		for n: int in 2:
			var b := _battle(n * 7 + sky, sky, true, [&"brig", &"frigate"], [&"galleon", &"schooner"])
			b.flagship().captain = Captain.new()
			var deepest := 0.0
			var stuck := 0
			var worst := 0
			for i: int in LONG:
				b.step()
				b.events.clear()
				var touching := false
				for s: BattleShip in b.ships:
					for r: Vector3 in b.rocks:
						var on := Geometry2D.get_closest_point_to_segment(Vector2(r.x, r.y), s.at - s.ahead() * s.hull.half_long, s.at + s.ahead() * s.hull.half_long)
						var into := s.hull.half_width + r.z - on.distance_to(Vector2(r.x, r.y))
						deepest = maxf(deepest, into)
						touching = touching or (into > -0.6 and not s.struck)
				stuck = stuck + 1 if touching else 0
				worst = maxi(worst, stuck)
				if b.state != SeaBattle.State.FIGHT:
					break
			check(b.state != SeaBattle.State.FIGHT, "%s %d: it ends" % [SeaSky.NAMES[sky], n])
			check(deepest < 1.6, "%s %d: no hull in the stone (%.1f m)" % [SeaSky.NAMES[sky], n, deepest])
			check(worst < 20 * 15, "%s %d: nobody hangs on a rock (%.0f s)" % [SeaSky.NAMES[sky], n, worst / 20.0])
