extends "res://tests/test_base.gd"
## What a captain can do besides turning the wheel: a dash, a turn on the anchor, running into somebody, and a broadside over the stern.


func run() -> void:
	_dash()
	_anchor()
	_ram()
	_give_way()
	_rake()
	check(ShipPaint.chip(ShipPaint.NAVY, ShipPaint.RAVEN).b < 0.2 and ShipPaint.chip(ShipPaint.GOLD, &"") == ShipPaint.GOLD, "splinters have the paint of their ship")
	await _in_battle()


func _helm(half: float) -> Helm:
	var h := Helm.new()
	h.water = func(_p: Vector2) -> bool: return true
	h.half_long = half
	h.start(Vector3.ZERO)
	h.speed = 6.0
	h.sail = 1.0
	return h


func _dash() -> void:
	var h := _helm(10.0)
	var m := Manoeuvres.new()
	check(m.can_dash() and m.dash_rest() == 0.0, "a fresh crew")
	m.dash()
	var most := 0.0
	for i: int in 400:
		m.step(0.05, h)
		h.step(0.0, 1.0, 0.05)
		most = maxf(most, h.speed)
		if i == 200:
			check(not m.can_dash() and m.dash_rest() > 0.3, "it has to rest")
	check(most > Helm.TOP * 1.45 and absf(h.speed - Helm.TOP) < 0.01, "a dash, and then as ever (%.1f m/s)" % most)
	for i: int in 30:
		m.step(0.05, h)
	check(m.can_dash(), "and again")


func _anchor() -> void:
	for half: float in [6.0, 10.0, 16.4]:
		var turned := 0.0
		var usual := 0.0
		var h := _helm(half)
		var other := _helm(half)
		var m := Manoeuvres.new()
		m.anchor(h, -1)
		var expects := m.whole()
		for i: int in 60:
			m.step(0.05, h)
			h.step(0.0, 1.0, 0.05)
			turned += h.turning * 0.05
			other.step(1.0, 1.0, 0.05)
			usual += other.turning * 0.05
		check(turned < -1.3 and turned > -2.8 and turned < usual * 1.5, "%.0f m: %.0f° round the anchor, %.0f° by the wheel" % [half * 2, rad_to_deg(turned), rad_to_deg(usual)])
		check(absf(turned - expects) < 0.5, "about what was promised")
		check(h.at.length() < other.at.length(), "nearly on the spot")
	var slow := _helm(10.0)
	slow.speed = 0.5
	check(not Manoeuvres.new().can_anchor(slow), "who stands still is not turned by an anchor")
	var cut := Manoeuvres.new()
	var h2 := _helm(10.0)
	cut.anchor(h2, 1)
	cut.let_go()
	cut.step(0.05, h2)
	check(h2.swing == 0.0 and not cut.can_anchor(h2), "let go")


func _battle(mine := &"brig") -> SeaBattle:
	var p := BattlePlan.new()
	p.ours.assign([mine])
	p.theirs.assign([&"brig", &"brig"])
	p.ravens = BattlePlan.Ravens.TARGETS
	var b := SeaBattle.trial(5, p, p.boats(_defs()), Vector3.ZERO)
	return b


func _defs() -> Dictionary[StringName, ShipDef]:
	var defs: Dictionary[StringName, ShipDef] = {}
	for file: String in DirAccess.get_files_at("res://data/ships"):
		var def := load("res://data/ships/" + file.trim_suffix(".remap")) as ShipDef
		defs[def.id] = def
	return defs


## Straight ahead into the side of a raven, as fast as that.
func _run_into(b: SeaBattle, speed: float, off := 0.0) -> void:
	var me := b.flagship()
	var them := b.ships[1]
	b.ships[2].at = Vector2(900, 900)
	me.yaw = 0.0
	them.at = me.at + Vector2(off, me.hull.half_long + 12.0)
	them.yaw = PI * 0.5
	me.speed = speed
	for i: int in 200:
		if me.bounced:
			break
		b.steer(me.at + me.ahead() * speed * SeaBattle.STEP_SECONDS, 0.0, speed, 0.0, 1.0)
		b.step()


func _ram() -> void:
	var lost: Array[int] = []
	for speed: float in [2.0, 6.5, 9.5]:
		var b := _battle()
		var me := b.flagship()
		var them := b.ships[1]
		_run_into(b, speed)
		lost.append(them.hull.strength - them.strength)
		check(b.rammed == (1 if speed > SeaBattle.RAM_FROM else 0), "%.1f m/s: %d" % [speed, b.rammed])
		if b.rammed:
			var bow := WarHull.within(Vector3(me.at.x, 0, me.at.y + me.hull.half_long), them.at, them.yaw)
			check(absf(bow.x) < them.hull.half_width + 0.5, "the bow really is there (%.1f)" % bow.x)
			check(them.shoved.y > 1.0 and me.speed < 0.0, "one is thrown aside, the other one back")
			check((them.holes[0] as Array).size() + (them.holes[1] as Array).size() >= 2, "holes")
			check(me.strength < me.hull.strength and me.hull.strength - me.strength < lost[-1], "it costs oneself less")
			check(b.events.any(func(e: Array) -> bool: return e[0] == &"ram" and e[2] == them.id), "to be seen")
			var before := them.at
			for i: int in 60:
				b.step()
			check(them.at.y > before.y + 1.0 and them.shoved.length() < 0.6, "it drifts away (%.1f m)" % (them.at.y - before.y))
	check(lost[0] == 0 and lost[1] >= 18 and lost[2] > lost[1] + 10, "the faster the harder %s" % [lost])
	var small := _battle(&"schooner")
	_run_into(small, 6.5)
	var big := _battle(&"liner")
	_run_into(big, 6.5)
	check(big.ships[1].strength < small.ships[1].strength - 15, "a big ship is a big argument (%d, %d)" % [big.ships[1].strength, small.ships[1].strength])
	var brave := _battle()
	brave.flagship().strength = 2
	_run_into(brave, 9.5)
	check(brave.rammed == 1 and not brave.flagship().struck, "nobody loses by their own daring")
	var beaten := _battle()
	beaten._weaken(beaten.ships[1], 9999)
	_run_into(beaten, 9.5)
	check(beaten.rammed == 0, "who has given up is left alone")


## Who comes alongside, or slowly, is kept at a distance as before.
func _give_way() -> void:
	var b := _battle()
	var me := b.flagship()
	var them := b.ships[1]
	me.yaw = 0.0
	me.speed = 6.0
	them.yaw = 0.0
	them.at = me.at + Vector2(8.0, 0.0)
	check(not b.rams(them), "side by side is no ram")
	them.at = me.at + Vector2(0, -20)
	check(not b.rams(them), "nor is somebody behind")
	them.at = me.at + Vector2(0, 20)
	check(b.rams(them), "but ahead")
	them.speed = 6.0
	check(not b.rams(them), "unless it is as quick")


func _rake() -> void:
	var hurt: Dictionary[String, float] = {}
	for from: String in ["side", "stern", "bow"]:
		var b := _battle()
		var me := b.flagship()
		var them := b.ships[1]
		b.ships[2].at = Vector2(900, 900)
		me.yaw = 0.0
		them.at = me.at + Vector2(35, 0)
		them.yaw = {"side": 0.0, "stern": PI * 0.5, "bow": -PI * 0.5}[from]
		var shot := b.lead(me, 1, them)
		check(b.would_rake(me, 1, shot) == (from == "stern"), "the gunners see it: %s" % from)
		b.fire(me, 1, shot)
		for i: int in 200:
			b.step()
		check(b.hits > 0, "%s: %d hits" % [from, b.hits])
		check((b.raked == b.hits) == (from == "stern") and (b.raked > 0) == (from == "stern"), "%s: %d through the stern" % [from, b.raked])
		hurt[from] = float(them.hull.strength - them.strength) / maxi(b.hits, 1)
	check(hurt["stern"] > hurt["side"] * 2.0 and hurt["stern"] > hurt["bow"] * 2.0, "over the stern it hurts most %s" % [hurt])


func _in_battle() -> void:
	var p := BattlePlan.new()
	p.ours.assign([&"frigate"])
	p.theirs.assign([&"brig", &"brig"])
	p.ravens = BattlePlan.Ravens.TARGETS
	var launch := load("res://src/game/game_launch.gd") as GDScript
	launch.set("trial", p)
	var game: Node = load("res://scenes/game.tscn").instantiate()
	root.add_child(game)
	await wait_frames(6)
	var mode: Node = game.get("stroll")
	mode.set_process(false)
	var sea: BattleMode = mode.ship.sea
	var controls: StrollControls = mode.controls
	var helm: Helm = mode.ship.helm
	var go := func(seconds: float) -> void:
		for i: int in roundi(seconds / 0.04):
			mode.step(0.04)
	go.call(4.0)
	check(sea.there() and controls.manoeuvres(), "two more knobs")
	controls.sails = 0.5
	controls.dashed.emit()
	go.call(3.0)
	check(controls.sails == 1.0 and helm.speed > Helm.TOP * helm.quick * 1.2, "all sails, and off (%.1f)" % helm.speed)
	go.call(3.0)
	var yaw := helm.yaw
	controls.anchored.emit()
	check(sea.moves.swinging > 0.0 and sea.view._anchor != Vector2.INF, "the anchor is out")
	go.call(1.0)
	check(sea.view._rope.visible, "on its rope")
	go.call(2.4)
	check(absf(wrapf(helm.yaw - yaw, -PI, PI)) > 1.0 and sea.view._anchor == Vector2.INF and not sea.view._rope.visible, "round, and it is up again")
	controls.anchored.emit()
	check(sea.moves.swinging == 0.0, "not twice at once")
	var b := sea.battle
	var me := b.flagship()
	var them: BattleShip = b.ships[1]
	go.call(3.0)
	them.at = helm.at + me.ahead() * 32.0
	them.yaw = helm.yaw + PI * 0.5
	them.speed = 0.0
	helm.speed = 6.0
	for i: int in 200:
		(game.get("fleet_view") as FleetView)._process(0.04)
		mode.step(0.04)
		if b.rammed:
			break
	check(b.rammed == 1 and helm.speed < 0.0 and sea.slow > 0.5 and controls.sails == 1.0, "bow first, and it goes by slowly (%d, %.1f, %.1f)" % [b.rammed, helm.speed, sea.slow])
	var near := 0
	for piece: Splinters.Piece in sea.view._splinters.pieces:
		near += 1 if Vector2(piece.at.x, piece.at.z).distance_to(them.at) < them.hull.half_long + 6.0 else 0
	check(near > 30, "where the two have met (%d)" % near)
	check(sea.view._splinters.pieces.size() > 30, "planks fly (%d)" % sea.view._splinters.pieces.size())
	go.call(6.0)
	check(SeaBattle.between(helm.at, helm.yaw, me.hull.half_long, them.at, them.yaw, them.hull.half_long).length() > me.hull.half_width, "they come apart again")
	controls.sail(false)
	check(not controls.manoeuvres(), "only at sea")
	launch.set("trial", null)
	game.free()
