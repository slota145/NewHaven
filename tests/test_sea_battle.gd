extends "res://tests/test_base.gd"
## A battle on the open sea: a captain of the Raven Brotherhood that sails and fires, balls that knock holes into sides but
## never too many, how it ends both ways, and that the same battle always goes the same way.


func run() -> void:
	_outline()
	_holes()
	_passive()
	_duel()
	_same()


func _boat(kind := &"brig") -> Boat:
	var b := Boat.new()
	b.kind = kind
	b.name = "Gruba Wanda"
	b.guns = WarHull.of(kind).guns * 2
	return b


func _outline() -> void:
	for kind: StringName in [&"schooner", &"brig", &"galleon", &"corvette", &"frigate", &"fluyt", &"carrack", &"liner"]:
		var h := WarHull.of(kind)
		check(h.guns * 2 == (defs.ships[kind] as ShipDef).guns, "%s: as many guns as in the bay" % kind)
		check(h.width(0.0) == h.half_width and h.width(h.half_long) == 0.0 and h.width(h.half_long * 0.9) < h.half_width, "narrow at its ends")
		var p := Vector3(1.5, 2.0, 7.0)
		check(WarHull.out_of(WarHull.within(p, Vector2(30, 40), 0.7), Vector2(30, 40), 0.7).is_equal_approx(p), "there and back")
	var side := WarHull.within(Vector3(5, 0, 0), Vector2.ZERO, 0.0)
	check(side.x > 0.0, "+x is +x when it looks towards +z")


func _holes() -> void:
	var s := BattleShip.new(1, _boat())
	for i: int in 400:
		s.pierce(1 if i % 3 else -1, RegionGenerator.hash01(1, i, 0) * 24.0 - 12.0, RegionGenerator.hash01(2, i, 0) * 4.0, RegionGenerator.hash01(3, i, 0))
	for side: int in [-1, 1]:
		var list: Array[Vector3] = s.holes[1 if side > 0 else 0]
		check(list.size() <= BattleShip.HOLES and s.gone(side) <= 0.2, "at most a fifth of a side is gone (%d holes, %.2f)" % [list.size(), s.gone(side)])
		check(list.all(func(h: Vector3) -> bool: return h.y > 0.3 and h.y < s.hull.top(h.x) and absf(h.x) < s.hull.half_long - 2.0), "never in the keel, the rail or the ends")


## A ship that does nothing at all.
func _passive() -> void:
	var took: Array[float] = []
	for n: int in 6:
		var b := SeaBattle.meeting(n * 31 + 5, _boat(), Vector3(100, 100, 0.4))
		var near := INF
		var far := 0.0
		while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 900:
			b.step()
			var d := b.ships[0].at.distance_to(b.ships[1].at)
			near = minf(near, d)
			far = maxf(far, d)
		took.append(b.steps * SeaBattle.STEP_SECONDS)
		check(b.state == SeaBattle.State.LOST, "who only stands there loses, after %d s, the captain %d..%d m away" % [roundi(took.back()), roundi(near), roundi(far)])
		check(b.ships[0].mast_down and b.ships[0].gone(1) <= 0.2 and b.ships[0].gone(-1) <= 0.2, "with holes and without a mast top, but afloat")
		check(near > 8.0 and far < 170.0, "it neither rams nor runs away")
	check(took.min() > 75.0, "nobody loses at once")


## Two captains against each other: a player who aims well.
func _duel() -> void:
	var wins := 0
	var took := 0.0
	for n: int in 8:
		var b := SeaBattle.meeting(n * 17 + 3, _boat(), Vector3(100, 100, 0.4))
		var me := b.flagship()
		me.captain = Captain.new()
		me.captain.errs = 4.0
		me.captain.loads = SeaBattle.LOADS + 6
		var hit := 0
		while b.state == SeaBattle.State.FIGHT and b.steps < 20 * 900:
			b.step()
			for e: Array in b.events:
				hit += 1 if e[0] == &"hit" else 0
			b.events.clear()
		wins += 1 if b.state == SeaBattle.State.WON else 0
		took += b.steps * SeaBattle.STEP_SECONDS / 8.0
		check(b.state != SeaBattle.State.FIGHT and b.fired > 3, "it comes to an end (%d s, %d of ours hit, %d hits, %s)" % [roundi(b.steps * SeaBattle.STEP_SECONDS), b.hits, hit, "won" if b.state == SeaBattle.State.WON else "lost"])
	check(wins >= 6, "who aims well mostly wins (%d of 8)" % wins)
	check(took > 45.0 and took < 300.0, "a battle takes some minutes at most (%d s)" % roundi(took))


func _same() -> void:
	var ends: Array[int] = []
	for i: int in 2:
		var b := SeaBattle.meeting(99, _boat(&"galleon"), Vector3(10, 20, 1.0))
		b.flagship().captain = Captain.new()
		for k: int in 20 * 60:
			b.step()
		ends.append(hash([b.ships[0].at, b.ships[1].at, b.ships[1].strength, b.ships[1].holes, b.hits]))
	check(ends[0] == ends[1], "the same battle goes the same way")
	var b := SeaBattle.meeting(7, _boat(), Vector3.ZERO)
	var them := b.ships[1]
	them.at = Vector2(45, 0)
	them.yaw = 0.0
	them.captain = null
	b.step()
	var shot := b.helped(1, PI * 0.5 + 0.1, 52.0)
	check(b.would_hit(b.flagship(), 1, shot) >= 3, "the gunners help a little (%d)" % b.would_hit(b.flagship(), 1, shot))
	check(b.would_hit(b.flagship(), 1, b.helped(1, PI * 0.5 + 0.1, 75.0)) == 0, "but not with everything")
	check(b.fire(b.flagship(), 1, shot) and not b.fire(b.flagship(), 1, shot) and b.waits(b.flagship(), 1) and not b.waits(b.flagship(), -1), "one side, then it loads")
	for k: int in 90:
		b.step()
	check(b.hits >= 2 and them.holes[0].size() + them.holes[1].size() >= 1 and them.strength < 90, "it hits (%d)" % b.hits)
	check((them.holes[1] as Array).is_empty(), "on the side it came from")
