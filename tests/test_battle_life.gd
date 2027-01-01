extends "res://tests/test_base.gd"
## The people in a sea battle: crews that know their way on every deck, small fires they always put out, the powder of the
## ravens that goes off once and hurts nobody, and captains who never run out of words.


func run() -> void:
	_fires()
	_powder()
	_shouts()
	_decks()


func _fight(ours: Array[StringName], theirs: Array[StringName], number := 11) -> SeaBattle:
	var plan := BattlePlan.new()
	plan.ours = ours
	plan.theirs = theirs
	plan.ravens = BattlePlan.Ravens.TARGETS
	return SeaBattle.trial(number, plan, plan.boats(defs.ships), Vector3(0, 0, 0))


func _fires() -> void:
	var b := _fight([&"brig"], [&"brig"])
	var me := b.flagship()
	me.strength = 3
	me.fires.append(ShipFire.new(Vector2(1, 0), b.steps, 1))
	var most := 0.0
	var out := false
	for i: int in roundi(ShipFire.OUT / SeaBattle.STEP_SECONDS) + 2:
		if not me.fires.is_empty():
			most = maxf(most, me.fires[0].size(b.steps))
		b.step()
		for e: Array in b.events:
			out = out or e[0] == &"fire_out"
		b.events.clear()
	check(most > 0.9 and out and me.fires.is_empty(), "a fire grows, and is always put out")
	check(me.strength >= 1 and not me.struck and me.strength < 3, "it singes, but takes nobody out of the battle (%d)" % me.strength)
	# how often a ball sets something on fire
	var burned := 0
	var s: BattleShip = b.ships[1]
	for i: int in 400:
		var ball := SeaBattle.Ball.new()
		ball.id = i
		s.strength = 100
		b._kindle(ball, s, Vector3(2.0, 1.5, 0.0))
		burned += s.fires.size()
		s.fires.clear()
	check(burned > 25 and burned < 110, "now and then, not always (%d of 400)" % burned)


func _powder() -> void:
	var b := _fight([&"brig"], [&"brig"])
	var s: BattleShip = b.ships[1]
	s.strength = roundi(s.hull.strength * 0.45)
	for i: int in 60:
		var ball := SeaBattle.Ball.new()
		ball.id = i
		b._kindle(ball, s, Vector3(2.0, 1.5, 0.0))
	check(s.fuse > b.steps and s.keg_gone, "somebody has left a candle beside the powder")
	b.events.clear()
	s.fires.clear()
	var before := s.strength
	var bangs := 0
	for i: int in 400:
		b.step()
		for e: Array in b.events:
			bangs += 1 if e[0] == &"keg" else 0
		b.events.clear()
		var ball := SeaBattle.Ball.new()
		ball.id = 100 + i
		b._kindle(ball, s, Vector3(2.0, 1.5, 0.0))
		s.fires.clear()
	check(bangs == 1, "it goes off once")
	check(s.strength == before - roundi(s.hull.strength * SeaBattle.KEG_HURTS), "and costs what it costs (%d -> %d)" % [before, s.strength])
	check((s.holes[0] as Array).size() == 1 and (s.holes[1] as Array).size() == 1, "a hole on each side")
	var me := b.flagship()
	me.strength = 20
	for i: int in 60:
		var ball := SeaBattle.Ball.new()
		ball.id = i
		b._kindle(ball, me, Vector3(2.0, 1.5, 0.0))
	check(not me.keg_gone, "ours know where powder belongs")


func _shouts() -> void:
	var font: Font = load("res://assets/fonts/AlegreyaSans_700Bold.ttf")
	for ours: bool in [true, false]:
		var all: Dictionary[StringName, Array] = ShoutLines.OURS if ours else ShoutLines.THEIRS
		for what: StringName in all:
			var used: Dictionary[String, int] = {}
			for i: int in all[what].size():
				var one := ShoutLines.pick(what, ours, used, 5 + i * 3)
				check(one.size() == 2 and used[one[0]] == 1, "%s: everything once before something comes again" % what)
				for line: String in one:
					check(line.length() > 2 and line.length() < 48, "short enough to shout: %s" % line)
					var known := true
					for c: int in line.length():
						known = known and font.has_char(line.unicode_at(c))
					check(known, "the font knows all of it")
	check(ShoutLines.pick(&"nothing", true, {} as Dictionary[String, int], 0).is_empty(), "nothing to say about nothing")


## Everybody runs about on every deck for a while and never stands where something else is.
func _decks() -> void:
	var fleets: Array = BattlePlan.kinds(defs.ships, true)
	for kind: StringName in fleets:
		var hull := WarHull.of(kind)
		if hull.guns < 3:
			continue
		for raven: bool in [false, true]:
			if raven and defs.ships[kind].prize:
				continue
			var boat := Boat.new()
			boat.kind = kind
			boat.corsair = raven
			boat.guns = hull.guns * 2
			boat.name = String(kind)
			var ship := BattleShip.new(1, boat, BattleShip.Team.RAVENS if raven else BattleShip.Team.OURS)
			var node: FleetView.Ship3D = FleetView.Ship3D.new()
			node.look = ShipLook.look_of(boat)
			node.crew.mesh = BoxMesh.new()
			var crew := BattleCrew.new()
			crew.setup(ship, node, null, null)
			check(crew.hands.size() >= 4, "%s %s: enough hands (%d)" % [kind, "raven" if raven else "", crew.hands.size()])
			if crew.hands.is_empty():
				continue
			var off := 0
			var loads := 0
			var wet := 0
			var close := 0
			ship.fires.append(ShipFire.new(Vector2(1.0, 1.0), 400, 3))
			for i: int in 1200:
				var enemy := -1 if i > 700 else 1
				crew.step(0.05, i, -1.0, 1, i > 100, enemy, 10.0 if i % 200 < 150 else 90.0)
				wet += crew.throws.size()
				if i == 400 + roundi(ShipFire.OUT / 0.05):
					ship.fires.clear()
				for h: BattleCrew.Hand in crew.hands:
					loads += 1 if h.load != BattleCrew.Load.NONE else 0
					if not h.moves and not crew.plan.is_free(h.at):
						off += 1
					if not h.moves:
						for o: BattleCrew.Hand in crew.hands:
							close += 1 if o != h and not o.moves and o.at.distance_to(h.at) < 0.28 else 0
			check(off == 0, "%s: nobody stands in a mast or a boat (%d)" % [kind, off])
			check(loads > 100, "%s: powder and balls come (%d)" % [kind, loads])
			check(wet >= 3, "%s: pails are emptied over the fire (%d)" % [kind, wet])
			check(close < 1200 * crew.hands.size() * 0.08, "%s: nobody stands in somebody else (%d)" % [kind, close])
			check(crew.hands.all(func(h: BattleCrew.Hand) -> bool: return h.fire == null or h.fire.age(1200) > 0.0), "%s: they are done with it" % kind)
			check(crew.leave(5).size() <= 5 and crew.hands.size() >= 2, "%s: somebody always stays" % kind)
			crew.free()
			node.free()
