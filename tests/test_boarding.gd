extends "res://tests/test_base.gd"
## Ropes with hooks and a duel with ladles: when it can be tried, how it is won and lost, and ravens that run into us.

var _defs: Dictionary[StringName, ShipDef] = {}


func run() -> void:
	for file: String in DirAccess.get_files_at("res://data/ships"):
		var def := load("res://data/ships/" + file.trim_suffix(".remap")) as ShipDef
		_defs[def.id] = def
	_may()
	_idle()
	_perfect()
	_hasty()
	_feints()
	_cut()
	_charged()
	for kind: StringName in [&"schooner", &"liner"]:
		await _in_battle(kind)


func _battle(ours: Array[StringName], theirs: Array[StringName], ravens := BattlePlan.Ravens.TARGETS, number := 5) -> SeaBattle:
	var p := BattlePlan.new()
	p.ours = ours
	p.theirs = theirs
	p.ravens = ravens
	return SeaBattle.trial(number, p, p.boats(_defs), Vector3.ZERO)


## The raven beside us, so far away and so much aslant.
func _beside(b: SeaBattle, gap := 4.0, aslant := 0.1, along := 1.0, side := 1.0) -> BattleShip:
	var me := b.flagship()
	var o: BattleShip = b.ships.back()
	o.at = me.at + Vector2(side * (me.hull.half_width + o.hull.half_width + gap), along)
	o.yaw = aslant
	o.speed = 0.0
	b.steer(me.at, 0.0, 0.0, 0.0, 0.0)
	return o


func _may() -> void:
	var b := _battle([&"brig"], [&"brig"])
	var o := _beside(b)
	check(b.to_board() == o, "side by side")
	_beside(b, 30.0)
	check(b.to_board() == null and not b.board(), "too far for a rope")
	_beside(b, 1.0, PI * 0.5)
	check(b.to_board() == null, "not across")
	_beside(b, 4.0, PI - 0.1)
	check(b.to_board() == o, "the other way round is fine")
	_beside(b)
	b.steer(b.flagship().at, 0.0, 9.0, 0.0, 1.0)
	check(b.to_board() == null, "too fast")
	_beside(b)
	o.struck = true
	check(b.to_board() == null, "they have given up already")
	for small: StringName in [&"gunboat", &"yacht"]:
		b = _battle([&"brig"], [small])
		_beside(b)
		check(b.to_board() == null, "no deck for it on a %s" % small)
	b = _battle([&"yacht"], [&"brig"])
	check(b.to_board() == null and _beside(b) == b.to_board(), "but from a yacht one can go")


## With someone at the ladle: as good as `hand` says. Returns how it ended.
func _fight(b: SeaBattle, hand: Callable) -> Boarding.Phase:
	check(b.board() and b.boarding != null and not b.board(), "hooks away")
	var d := b.boarding
	for i: int in 20 * 240:
		b.step()
		if b.boarding == null:
			break
		if d.phase == Boarding.Phase.DUEL:
			hand.call(d)
	check(b.boarding == null, "it ends")
	return d.phase


func _idle() -> void:
	for side: float in [1.0, -1.0]:
		for turned: float in [0.15, PI - 0.15]:
			var b := _battle([&"frigate"], [&"brig"])
			var o := _beside(b, 5.0, turned, 2.0, side)
			var me := b.flagship()
			var strong := me.strength
			var aside := [99.0]
			var end := _fight(b, func(_d: Boarding) -> void:
				var l := WarHull.within(Vector3(o.at.x, 0, o.at.y), me.at, me.yaw)
				aside[0] = absf(absf(l.x) - me.hull.half_width - o.hull.half_width) + absf(sin(o.yaw - me.yaw)))
			check(end == Boarding.Phase.LOST and me.strength == strong and not me.struck and b.cabins == 0, "three bumps and home again, nothing broken")
			check(aside[0] < 0.8, "rail to rail (%.2f)" % aside[0])
			check(b.to_board() == null, "not again at once")
			for i: int in 20 * 6:
				b.step()
			check(SeaBattle.between(me.at, me.yaw, me.hull.half_long, o.at, o.yaw, o.hull.half_long).length() > me.hull.half_width + o.hull.half_width + 1.0, "they drift apart")


func _well(b: SeaBattle) -> Callable:
	return func(d: Boarding) -> void:
		if d.move == Boarding.Move.SWING and d.age >= d.length() - 5 and d.guard != d.from:
			d.parry(d.from)
		elif d.move == Boarding.Move.OPEN and d.age > 5:
			d.strike(b.events)


func _perfect() -> void:
	for ravens: BattlePlan.Ravens in [BattlePlan.Ravens.TARGETS, BattlePlan.Ravens.HARD]:
		var b := _battle([&"brig"], [&"brig", &"frigate"], ravens)
		var o := _beside(b)
		b.ships[1].at = Vector2(900, 900)
		b.ships[1].captain = null
		var before := b.steps
		var end := _fight(b, _well(b))
		check(end == Boarding.Phase.WON and o.struck and b.cabins == 1 and b.state == SeaBattle.State.FIGHT, "their ship is ours (%d s)" % ((b.steps - before) / 20))
		check((b.steps - before) < 20 * 75, "before the soup is cold")
	var last := _battle([&"brig"], [&"brig"])
	_beside(last)
	_fight(last, _well(last))
	check(last.state == SeaBattle.State.WON, "the last one: that was it")


## Who only hammers at the button gets nowhere.
func _hasty() -> void:
	var b := _battle([&"brig"], [&"brig"])
	_beside(b)
	var end := _fight(b, func(d: Boarding) -> void: d.strike(b.events))
	check(end == Boarding.Phase.LOST, "no luck for the hasty")
	b = _battle([&"brig"], [&"brig"])
	_beside(b)
	end = _fight(b, func(d: Boarding) -> void: d.parry(d.clock % 3))
	check(end != Boarding.Phase.WON, "nor for who waves about")


func _feints() -> void:
	var seen := 0
	for number: int in 12:
		var b := _battle([&"brig"], [&"brig"], BattlePlan.Ravens.HARD, number * 31 + 1)
		_beside(b)
		b.board()
		var d := b.boarding
		d.tricks = 1.0
		while b.boarding and d.phase <= Boarding.Phase.DUEL and d.clock < 200:
			b.step()
			if d.turned and d.move == Boarding.Move.SWING and d.age == 1 + roundi(d.swing * 0.5):
				seen += 1
				check(d.from == d.feint and d.length() - d.age >= 12, "time enough to see it")
	check(seen >= 12, "they change their minds (%d)" % seen)


func _cut() -> void:
	var b := _battle([&"brig"], [&"brig"])
	var o := _beside(b)
	b.board()
	for i: int in 50:
		b.step()
	b.cut_loose()
	for i: int in 80:
		b.step()
	check(b.boarding == null and not o.struck and b.cabins == 0, "ropes off, nothing has happened")
	_beside(b)
	check(b.to_board() == null, "a while to sort the ropes")
	b.steps += Boarding.AGAIN_CUT
	check(b.to_board() == o, "then again")


func _charged() -> void:
	var hits := 0
	var ran := 0
	for number: int in 30:
		var b := _battle([&"frigate"], [&"brig"], BattlePlan.Ravens.EASY, number * 13 + 2)
		var me := b.flagship()
		var o: BattleShip = b.ships.back()
		o.at = me.at + Vector2(40, 0)
		o.yaw = -PI * 0.5
		o.speed = 4.0
		o.strength = roundi(o.hull.strength * lerpf(SeaBattle.CHARGES.x, SeaBattle.CHARGES.y, 0.5))
		b.steer(me.at, 0.0, 0.0, 0.0, 0.0)
		var strong := me.strength
		for i: int in 20 * 20:
			b.events.clear()
			b.step()
			for e: Array in b.events:
				ran += 1 if e[0] == &"charge" else 0
				if e[0] == &"rammed_us":
					hits += 1
					check(o.mast_down and not o.struck and strong - me.strength <= me.hull.strength * 0.35, "it hurts them more than us (%d of %d)" % [strong - me.strength, strong])
			if o.struck or me.struck:
				break
	check(ran >= 8 and ran <= 28 and hits >= 4, "some dare it (%d), some even arrive (%d)" % [ran, hits])


func _in_battle(kind: StringName) -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"brig"])
	p.theirs.assign([kind, &"brig"])
	p.ravens = BattlePlan.Ravens.TARGETS
	var launch := load("res://src/game/game_launch.gd") as GDScript
	launch.set("trial", p)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await wait_frames(6)
	var mode: Node = game.get("stroll")
	mode.set_process(false)
	var fleet := game.get("fleet_view") as FleetView
	var sea: BattleMode = mode.ship.sea
	var controls: StrollControls = mode.controls
	var helm: Helm = mode.ship.helm
	var go := func(seconds: float) -> void:
		for i: int in roundi(seconds / 0.05):
			mode.step(0.05)
			fleet._process(0.05)
	go.call(4.0)
	var b := sea.battle
	var them: BattleShip = b.ships[1]
	controls.boarded.emit()
	check(not sea.boarding(), "nobody near")
	var before := controls.knobs().size()
	var beside := WarHull.out_of(Vector3(b.flagship().hull.half_width + them.hull.half_width + 4.0, 0, 0), helm.at, helm.yaw)
	them.at = Vector2(beside.x, beside.z)
	them.yaw = helm.yaw
	helm.speed = 1.0
	controls.sails = 0.0
	go.call(0.1)
	check(controls.knobs().size() == before + 1, "one more knob")
	var far: float = mode.rig.walk_distance
	controls.boarded.emit()
	check(sea.boarding() and controls.duels() and controls.knobs().size() == 5, "ladles only (%d)" % controls.knobs().size())
	go.call(Boarding.FLY * 0.05 + 0.2)
	check(sea.view.boarding._ropes[0].visible and sea.view.boarding._hooks[3].visible, "four ropes")
	var d := b.boarding
	for i: int in 400:
		go.call(0.05)
		if d.phase == Boarding.Phase.DUEL:
			break
	go.call(0.3)
	var duel := sea.view.boarding
	var hull := fleet.ship_node(them.id).hull.transform.orthonormalized()
	var governor: Vector3 = mode.figure.transform.origin
	check(governor.distance_to(hull * duel.middle) < 1.3 and duel.armed and mode.figure._tool_node.visible, "the governor is over there, ladle in hand (%.2f)" % governor.distance_to(hull * duel.middle))
	check(mode.rig.walk_distance < 6.5, "and the look is near")
	var crew := sea.view.crews[them.id]
	go.call(3.0)
	for i: int in crew.hands.size():
		var at := crew.hands[i].at
		check(at.distance_to(duel._flat()) > 1.2, "nobody stands between them (%.2f)" % at.distance_to(duel._flat()))
	var hats := d.hats
	d.needed = 3
	for i: int in 20 * 90:
		go.call(0.05)
		if d.phase != Boarding.Phase.DUEL:
			break
		if d.move == Boarding.Move.SWING and d.age >= d.length() - 5 and d.guard != d.from:
			controls.parried.emit(d.from)
		elif d.move == Boarding.Move.OPEN and d.age > 4:
			controls.struck.emit()
	check(d.phase == Boarding.Phase.WON and them.struck and b.cabins == 1, "won (%d, %d of %d)" % [d.phase, d.hats, hats])
	go.call(6.0)
	check(not sea.boarding() and not controls.duels() and not duel.on() and controls.knobs().size() == before, "all at home, all knobs back (%d, %d)" % [controls.knobs().size(), before])
	check(mode.figure.transform.origin.distance_to(fleet.ship_node(b.flag).hull.transform.orthonormalized() * fleet.ship_node(b.flag).look.helm) < 1.0, "at the wheel")
	check(absf(mode.rig.walk_distance - far) < 1.0 and crew.duel == Vector2.INF and sea.view.crews[b.flag].away == 0, "as it was before")
	# and once more on the other one, but the ropes are let go
	var other: BattleShip = b.ships[2]
	beside = WarHull.out_of(Vector3(-b.flagship().hull.half_width - other.hull.half_width - 4.0, 0, 0), helm.at, helm.yaw)
	other.at = Vector2(beside.x, beside.z)
	other.yaw = helm.yaw + PI
	helm.speed = 0.0
	controls.sails = 0.0
	go.call(0.1)
	controls.boarded.emit()
	check(sea.boarding(), "again")
	go.call(5.0)
	controls.acted.emit()
	go.call(4.0)
	check(not sea.boarding() and not controls.duels() and not other.struck and sea.there(), "let go")
	# a raven runs into our side: planks fly on our ship, and its own mast goes
	var beam := WarHull.out_of(Vector3(b.flagship().hull.half_width + other.hull.half_long * 0.9, 0, 0), helm.at, helm.yaw)
	other.at = Vector2(beam.x, beam.z)
	other.yaw = helm.yaw - PI * 0.5
	go.call(0.05)
	var strong := b.flagship().strength
	var planks := sea.view._splinters.pieces.size()
	check(b._rammed_by(other) and other.mast_down and b.flagship().strength < strong, "bow into our side")
	go.call(0.3)
	check(sea.view._splinters.pieces.size() > planks + 20, "one sees it (%d)" % sea.view._splinters.pieces.size())
	go.call(4.0)
	sea.go_home()
	launch.set("trial", null)
	game.free()
